#!/usr/bin/env python3
"""check_product.py — the judgement over a prototype's product.json, and the only place it lives.

  check_product.py <prototype-dir> [--level L0|L1]

The prototype is a graph — roles, screens, transitions, flows — and a broken graph still renders.
A transition to a screen that does not exist draws as a button that does nothing; a screen no role
can reach sits on the map looking finished; a flow whose steps have no transition between them
plays back as though the product supported it. Every one of those is a confident wrong answer
about the product, read by a person deciding whether it is right, so the build refuses them.

Output is one line per finding, then a summary line:

  ERROR <code>: <message>   structural — the build refuses, exit 1
  GAP <code>: <message>     a hole in the product, shown to the user as an open question
  CHECK OK level=<L> ...    or  CHECK FAILED errors=<n> ...

Exit codes:
  0   no errors (GAP lines may still be present)
  1   at least one ERROR
  2   usage, or product.json missing / not JSON / not an object
"""
import json
import re
import sys
from html.parser import HTMLParser
from pathlib import Path

ID_RE = re.compile(r"^[a-z0-9]+(-[a-z0-9]+)*$")
PRIORITIES = {"core", "later", "maybe"}
SOURCES = {"answered", "assumed", "repo"}
SCOPES = {"app", "feature"}
SCREEN_STATUSES = {"existing", "changed", "new"}
STATUSES = {"draft", "frozen"}
LEVELS = {"L0", "L1"}
REMOTE_RE = re.compile(r"^\s*(?:[a-z][a-z0-9+.-]*:)?//", re.I)
URL_ATTRS = {"src", "href", "poster", "action", "formaction", "data", "background", "xlink:href"}
CSS_COMMENT_RE = re.compile(r"/\*.*?\*/", re.S)
CSS_URL_RE = re.compile(r"""url\(\s*(?:"([^"]*)"|'([^']*)'|([^)\s]*))""", re.I)
IMAGE_SET_RE = re.compile(r"image-set\(([^)]*)\)", re.I)
QUOTED_RE = re.compile(r"""["']([^"']*)["']""")
VAR_NO_FALLBACK_RE = re.compile(r"var\(\s*--[\w-]+\s*\)")


def remote(url):
    return bool(REMOTE_RE.match(url or ""))


def css_remote(css):
    css = CSS_COMMENT_RE.sub("", css)
    if re.search(r"@import\b", css, re.I):
        return True
    for m in CSS_URL_RE.finditer(css):
        if remote(next(g for g in m.groups() if g is not None)):
            return True
    return any(remote(u) for m in IMAGE_SET_RE.finditer(css) for u in QUOTED_RE.findall(m.group(1)))


def srcset_remote(value):
    return any(remote(part.strip().split()[0]) for part in (value or "").split(",") if part.strip())


def theme_problems(css):
    """Selectors that escape #pp-body, and var() references with no fallback."""
    css = CSS_COMMENT_RE.sub("", css)
    problems, stack, buf = [], [], ""
    for ch in css:
        if ch == "{":
            prelude = buf.strip()
            buf = ""
            inside_keyframes = any(s.startswith("@") and "keyframes" in s.lower() for s in stack)
            if not prelude.startswith("@") and not inside_keyframes and not any(
                    s.startswith("@font-face") for s in stack):
                for sel in (x.strip() for x in prelude.split(",")):
                    if sel and not re.match(r"#pp-body(?![\w-])", sel):
                        problems.append(f"selector {sel!r} is not scoped under #pp-body")
            stack.append(prelude)
        elif ch == "}":
            if stack:
                stack.pop()
            buf = ""
        elif ch == ";" and not stack:
            buf = ""
        else:
            buf += ch
    for m in VAR_NO_FALLBACK_RE.finditer(css):
        problems.append(f"{m.group(0)} has no fallback value, so it vanishes when the build has no tokens")
    return problems

KINDS = ("roles", "features", "entities", "records", "screens", "transitions", "flows",
         "openQuestions")


VOID = {"area", "base", "br", "col", "embed", "hr", "img", "input", "link", "meta", "source",
        "track", "wbr"}


class Fragment(HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.go, self.lists, self.fields, self.states = [], [], [], []
        self.open = []
        self.network = False
        self.in_style = False

    def handle_data(self, data):
        if self.in_style and css_remote(data):
            self.network = True

    def _list(self):
        for _, entity in reversed(self.open):
            if entity is not None:
                return entity
        return None

    def _attrs(self, tag, attrs):
        a = dict(attrs)
        for name, value in attrs:
            name = name.lower()
            if (name in URL_ATTRS and remote(value)) or (name in ("srcset", "imagesrcset") and srcset_remote(value)) \
                    or (name == "style" and css_remote(value or "")):
                self.network = True
        if "data-go" in a:
            self.go.append(a["data-go"] or "")
        if "data-field" in a:
            self.fields.append((a["data-field"] or "", self._list()))
        if "data-state" in a:
            self.states.append(a["data-state"] or "")
        entity = None
        if "data-list" in a:
            entity = a["data-list"] or ""
            self.lists.append(entity)
        return entity

    def handle_starttag(self, tag, attrs):
        if tag == "style":
            self.in_style = True
        entity = self._attrs(tag, attrs)
        if tag not in VOID:
            self.open.append((tag, entity))

    def handle_startendtag(self, tag, attrs):
        self._attrs(tag, attrs)

    def handle_endtag(self, tag):
        if tag == "style":
            self.in_style = False
        for i in range(len(self.open) - 1, -1, -1):
            if self.open[i][0] == tag:
                del self.open[i:]
                return


def cited_file(repo, cited):
    try:
        if Path(cited).is_absolute():
            return False
        target = (repo / cited).resolve()
        return repo in target.parents and target.is_file()
    except (ValueError, OSError):
        return False


def load(path):
    try:
        data = json.loads(Path(path).read_text(encoding="utf-8"))
    except FileNotFoundError:
        return None, f"no product.json at {path}"
    except (OSError, ValueError) as e:
        return None, f"product.json is not readable JSON: {e}"
    if not isinstance(data, dict):
        return None, "product.json is not a JSON object"
    return data, None


def check(proto_dir, level="L1"):
    try:
        return _check(proto_dir, level)
    except (TypeError, AttributeError) as e:
        zero = {k: 0 for k in ("roles", "features", "screens", "transitions", "flows")}
        return {"errors": [("shape", f"a value in product.json has the wrong type ({e})")], "gaps": [],
                "level": level, "scope": "unknown", "counts": zero, "openQuestions": 0}, None


def _check(proto_dir, level):
    proto_dir = Path(proto_dir)
    data, err = load(proto_dir / "product.json")
    if err:
        return None, err
    errors, gaps = [], []

    def error(code, msg):
        errors.append((code, msg))

    def gap(code, msg):
        gaps.append((code, msg))

    pid = data.get("id")
    if not isinstance(pid, str) or not ID_RE.match(pid):
        error("id", f"the product needs a kebab-case id, got {pid!r}; comment exports are matched by it")
    if data.get("status") not in STATUSES:
        error("status", f"status must be one of {sorted(STATUSES)}, got {data.get('status')!r}")
    scope = data.get("scope", "app")
    if scope not in SCOPES:
        error("scope", f"scope must be one of {sorted(SCOPES)}, got {scope!r}")
    if scope == "feature" and not (isinstance(data.get("request"), str) and data["request"].strip()):
        error("request", "a feature prototype needs the request it prototypes, in the person's words")

    items = {}
    for kind in KINDS:
        value = data.get(kind, [])
        if not isinstance(value, list) or not all(isinstance(x, dict) for x in value):
            error("shape", f"{kind} must be a list of objects")
            value = []
        items[kind] = value

    ids = {}
    for kind in ("roles", "features", "entities", "screens", "flows", "openQuestions"):
        seen = set()
        for x in items[kind]:
            i = x.get("id")
            if not isinstance(i, str) or not ID_RE.match(i):
                error("id", f"{kind}: id {i!r} must be lower-case kebab-case")
                continue
            if i in seen:
                error("duplicate", f"{kind}: id {i!r} appears twice")
            seen.add(i)
        ids[kind] = seen

    roles, screens = ids["roles"], ids["screens"]
    screen_by_id = {s.get("id"): s for s in items["screens"]}
    role_by_id = {r.get("id"): r for r in items["roles"]}

    def listed(value, kind, where):
        if not isinstance(value, list):
            error("shape", f"{where}: must be a list")
            return []
        for v in value:
            if v not in ids[kind]:
                error("unknown-" + kind.rstrip("s"), f"{where}: names unknown {kind[:-1]} {v!r}")
        return [v for v in value if v in ids[kind]]

    if not roles:
        error("no-roles", "the product has no roles; every screen is seen by someone")

    for f in items["features"]:
        if f.get("priority") not in PRIORITIES:
            error("priority", f"feature {f.get('id')!r}: priority must be one of {sorted(PRIORITIES)}")
        if f.get("source") not in SOURCES:
            error("source", f"feature {f.get('id')!r}: source must be answered, assumed or repo")
    for kind, noun in (("roles", "role"), ("flows", "flow"), ("entities", "entity")):
        for x in items[kind]:
            if x.get("source") not in SOURCES:
                error("source", f"{noun} {x.get('id')!r}: source must be answered, assumed or repo")

    repo = next((d for d in [proto_dir.resolve(), *proto_dir.resolve().parents] if (d / ".git").exists()), None)
    status_of = {}
    screen_roles = {}
    served = set()
    for s in items["screens"]:
        sid = s.get("id")
        screen_roles[sid] = set(listed(s.get("roles", []), "roles", f"screen {sid!r} roles"))
        if not screen_roles[sid]:
            error("screen-no-role", f"screen {sid!r} lists no role that can see it")
        served.update(listed(s.get("features", []), "features", f"screen {sid!r} features"))
        states = s.get("states", ["default"])
        if not isinstance(states, list) or "default" not in states:
            error("states", f"screen {sid!r}: states must be a list that includes 'default'")
        status = s.get("status", "new" if scope == "app" else None)
        if status not in SCREEN_STATUSES:
            error("screen-status", f"screen {sid!r}: status must be one of {sorted(SCREEN_STATUSES)}, got {status!r}")
        code = s.get("code")
        if code is None and status in ("existing", "changed"):
            error("code", f"screen {sid!r} is {status} but cites no code; name the files it is drawn from")
        elif code is not None:
            if not isinstance(code, list) or not code or not all(isinstance(c, str) and c for c in code):
                error("code", f"screen {sid!r}: code must be a non-empty list of file paths")
            elif repo is None:
                error("code", f"screen {sid!r} cites code, but {proto_dir} is not inside a git repository")
            else:
                for c in code:
                    if not cited_file(repo, c):
                        error("code", f"screen {sid!r}: cited {c!r} is not a file inside the repository, "
                                      "given relative to its root")
        status_of[sid] = status

    for r in items["roles"]:
        entry = r.get("entry")
        if entry not in screens:
            error("entry", f"role {r.get('id')!r}: entry {entry!r} is not a screen")
        elif r.get("id") not in screen_roles.get(entry, set()):
            error("entry", f"role {r.get('id')!r}: entry screen {entry!r} does not list this role")

    edges = []
    for t in items["transitions"]:
        a, b = t.get("from"), t.get("to")
        where = f"transition {a!r} -> {b!r}"
        if a not in screens or b not in screens:
            error("transition", f"{where}: names a screen that does not exist")
            continue
        if not isinstance(t.get("label"), str) or not t["label"].strip():
            error("transition", f"{where}: has no trigger label")
        troles = set(listed(t["roles"], "roles", f"{where} roles")) if "roles" in t else set(screen_roles[a])
        for role in troles:
            if role not in screen_roles[a]:
                error("transition-role", f"{where}: role {role!r} cannot see {a!r}")
            elif role not in screen_roles[b] and "denied" not in screen_by_id[b].get("states", []):
                error("transition-role",
                      f"{where}: role {role!r} cannot see {b!r} and {b!r} has no 'denied' state")
        edges.append((a, b, troles))

    def usable(role):
        return {(a, b) for a, b, rs in edges if role in rs}

    for role in roles:
        entry = role_by_id[role].get("entry")
        if entry not in screens:
            continue
        reach, frontier, pairs = {entry}, [entry], usable(role)
        while frontier:
            cur = frontier.pop()
            for a, b in pairs:
                if a == cur and b not in reach and role in screen_roles[b]:
                    reach.add(b)
                    frontier.append(b)
        for sid, rs in screen_roles.items():
            if role in rs and sid not in reach:
                error("unreachable", f"screen {sid!r}: role {role!r} cannot reach it from {entry!r}")

    touched = {sid for sid, st in status_of.items() if st in ("changed", "new")}
    flow_roles = set()
    for fl in items["flows"]:
        fid, role, steps = fl.get("id"), fl.get("role"), fl.get("steps")
        if role not in roles:
            error("flow", f"flow {fid!r}: role {role!r} is not a role")
            continue
        flow_roles.add(role)
        inline = (scope == "feature" and isinstance(steps, list) and len(steps) == 1
                  and steps[0] in touched)
        if not isinstance(steps, list) or (len(steps) < 2 and not inline):
            error("flow", f"flow {fid!r}: needs at least two steps, or under --feature one changed or new screen")
            continue
        bad = [s for s in steps if s not in screens]
        if bad:
            error("flow", f"flow {fid!r}: steps name missing screens {bad}")
            continue
        pairs = usable(role)
        for s in steps:
            if role not in screen_roles[s]:
                error("flow", f"flow {fid!r}: role {role!r} cannot see step {s!r}")
        for a, b in zip(steps, steps[1:]):
            if (a, b) not in pairs:
                error("flow-gap", f"flow {fid!r}: no transition {a!r} -> {b!r} for role {role!r}")
    for role in sorted(roles - flow_roles):
        if scope == "feature" and not any(role in screen_roles.get(s, set()) for s in touched):
            continue
        error("role-no-flow", f"role {role!r} has no flow; nothing shows what this role does")

    entity_fields = {}
    for e in items["entities"]:
        fields = e.get("fields")
        if not isinstance(fields, list) or not fields or not all(isinstance(x, str) for x in fields):
            error("entity", f"entity {e.get('id')!r}: fields must be a non-empty list of names")
            fields = []
        entity_fields[e.get("id")] = set(fields)
    for n, rec in enumerate(items["records"]):
        ent = rec.get("entity")
        if ent not in entity_fields:
            error("record", f"record #{n}: entity {ent!r} is not an entity")
            continue
        values = rec.get("values")
        if not isinstance(values, dict):
            error("record", f"record #{n}: values must be an object")
            continue
        extra = sorted(set(values) - entity_fields[ent])
        if extra:
            error("record", f"record #{n} ({ent}): fields {extra} are not on the entity")
        if "owner" in rec and rec["owner"] not in roles:
            error("record", f"record #{n} ({ent}): owner {rec['owner']!r} is not a role")

    if scope == "feature":
        if not touched:
            error("no-change", "a feature prototype has no changed or new screen; there is nothing to show")
        for fl in items["flows"]:
            steps = fl.get("steps")
            if isinstance(steps, list) and steps and not touched & set(s for s in steps if isinstance(s, str)):
                error("flow-untouched", f"flow {fl.get('id')!r} passes no changed or new screen; it shows the app, not the feature")
        for f in items["features"]:
            hosts = {s.get("id") for s in items["screens"] if f.get("id") in (s.get("features") or [])}
            if hosts and not hosts & touched:
                gap("feature-already-built", f"feature {f.get('id')!r} is served only by existing screens; is it already built?")

    for f in items["features"]:
        if f.get("id") not in served and f.get("priority") in ("core", "later"):
            gap("feature-unserved",
                f"{f.get('priority')} feature {f.get('id')!r} ({f.get('title', '')}) has no screen")

    theme = proto_dir / "theme.css"
    if theme.is_file():
        try:
            css = theme.read_text(encoding="utf-8")
            if css_remote(css):
                error("network", "theme.css loads something from the network (a web font, an @import); use system fonts")
            for problem in theme_problems(css):
                error("theme", f"theme.css: {problem}")
        except (OSError, UnicodeDecodeError) as e:
            error("theme", f"theme.css is unreadable: {e}")

    for q in items["openQuestions"]:
        if q.get("screen") is not None and q.get("screen") not in screens:
            error("question", f"open question {q.get('id')!r}: screen {q.get('screen')!r} does not exist")

    if level == "L1":
        out_of, controls = {}, {}
        for a, b, _ in edges:
            out_of.setdefault(a, set()).add(b)
        for sid in sorted(screens):
            frag_path = proto_dir / "screens" / f"{sid}.html"
            if not frag_path.is_file():
                error("fragment-missing", f"screen {sid!r}: no screens/{sid}.html")
                continue
            p = Fragment()
            try:
                p.feed(frag_path.read_text(encoding="utf-8"))
                p.close()
            except (OSError, UnicodeDecodeError) as e:
                error("fragment", f"screens/{sid}.html is unreadable: {e}")
                continue
            if p.network:
                error("network", f"screens/{sid}.html loads something from the network; the page must work offline")
            controls[sid] = set(p.go)
            for target in p.go:
                if target not in out_of.get(sid, set()):
                    error("dead-link", f"screens/{sid}.html: data-go={target!r} has no transition from {sid!r}")
            for ent in p.lists:
                if ent not in entity_fields:
                    error("fragment", f"screens/{sid}.html: data-list={ent!r} is not an entity")
            for field, ent in p.fields:
                if ent is None:
                    error("fragment", f"screens/{sid}.html: data-field={field!r} sits outside any data-list")
                elif ent in entity_fields and field not in entity_fields[ent]:
                    error("fragment", f"screens/{sid}.html: data-field={field!r} is not a field of {ent!r}")
            declared = set(screen_by_id[sid].get("states", []))
            for st in p.states:
                if st not in declared:
                    error("fragment", f"screens/{sid}.html: data-state={st!r} is not declared on the screen")
            for st in declared - {"default", "denied"} - set(p.states):
                error("fragment", f"screen {sid!r}: state {st!r} is declared but screens/{sid}.html never draws it")
            if p.lists and "empty" not in declared:
                gap("no-empty-state", f"screen {sid!r} shows a list but has no 'empty' state")
        for fl in items["flows"]:
            steps = fl.get("steps")
            if not isinstance(steps, list):
                continue
            for a, b in zip(steps, steps[1:]):
                if a in controls and b not in controls[a]:
                    error("flow-control",
                          f"flow {fl.get('id')!r}: screens/{a}.html has no data-go={b!r}, so the journey cannot be clicked through")

    return {"errors": errors, "gaps": gaps, "level": level, "scope": scope,
            "counts": {k: len(items[k]) for k in ("roles", "features", "screens", "transitions", "flows")},
            "openQuestions": len(items["openQuestions"])}, None


def main(argv):
    args = argv[1:]
    level = "L1"
    if "--level" in args:
        i = args.index("--level")
        if i + 1 >= len(args) or args[i + 1] not in LEVELS:
            print("usage: check_product.py <prototype-dir> [--level L0|L1]", file=sys.stderr)
            return 2
        level = args[i + 1]
        del args[i:i + 2]
    if len(args) != 1:
        print("usage: check_product.py <prototype-dir> [--level L0|L1]", file=sys.stderr)
        return 2
    result, err = check(args[0], level)
    if err:
        print(f"CHECK UNREADABLE: {err}")
        return 2
    for code, msg in result["errors"]:
        print(f"ERROR {code}: {msg}")
    for code, msg in result["gaps"]:
        print(f"GAP {code}: {msg}")
    c = result["counts"]
    summary = (f"level={level} scope={result['scope']} roles={c['roles']} features={c['features']} screens={c['screens']} "
               f"transitions={c['transitions']} flows={c['flows']} gaps={len(result['gaps'])} "
               f"openQuestions={result['openQuestions']}")
    if result["errors"]:
        print(f"CHECK FAILED errors={len(result['errors'])} {summary}")
        return 1
    print(f"CHECK OK {summary}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
