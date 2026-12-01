#!/usr/bin/env python3
"""build_product.py — product.json + screen fragments -> one self-contained index.html.

  build_product.py <prototype-dir> [--level L0|L1] [--tokens <css-vars-file>]

The page is the only thing the person looks at, so it is never hand-edited: every change goes
into product.json or a fragment and the page is rebuilt. It refuses to build over a graph that
check_product.py rejects, because a page built from a broken graph shows dead buttons and
unreachable screens as though they were the product.

The page loads nothing from the network and works from file://. A prototype that needs a CDN
renders blank offline and on a LAN without internet, which reads exactly like a broken product.

theme.css beside product.json, when present, is the screens' own visual design and is inlined after
the page's neutral base. --tokens inlines a css-vars export of the project's DESIGN.md before both,
so a theme written against those variables follows the project's identity.

Exit codes:
  0   built; the last line is "BUILT <path> ..."
  1   check_product.py found errors (they are printed); nothing written
  2   usage, unreadable product.json, or unreadable --tokens file
"""
import json
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import check_product  # noqa: E402

TEMPLATE = Path(__file__).resolve().parent / "runtime.html"


def embed(value):
    return json.dumps(value, ensure_ascii=False).replace("<", "\\u003c")


def main(argv):
    args = argv[1:]
    usage = "usage: build_product.py <prototype-dir> [--level L0|L1] [--tokens <css-vars-file>]"
    opts = {"--level": "L1", "--tokens": None}
    for flag in list(opts):
        if flag in args:
            i = args.index(flag)
            if i + 1 >= len(args):
                print(usage, file=sys.stderr)
                return 2
            opts[flag] = args[i + 1]
            del args[i:i + 2]
    if len(args) != 1 or opts["--level"] not in check_product.LEVELS:
        print(usage, file=sys.stderr)
        return 2
    proto = Path(args[0])
    level = opts["--level"]

    result, err = check_product.check(proto, level)
    if err:
        print(f"BUILD UNREADABLE: {err}")
        return 2
    if result["errors"]:
        for code, msg in result["errors"]:
            print(f"ERROR {code}: {msg}")
        print(f"BUILD REFUSED errors={len(result['errors'])}: fix product.json or the fragments first")
        return 1

    tokens = ""
    if opts["--tokens"]:
        try:
            tokens = Path(opts["--tokens"]).read_text(encoding="utf-8")
        except OSError as e:
            print(f"BUILD UNREADABLE: --tokens {e}")
            return 2
        if "--" not in tokens:
            print("BUILD UNREADABLE: --tokens file holds no CSS custom properties")
            return 2

    theme_path = proto / "theme.css"
    theme = theme_path.read_text(encoding="utf-8") if theme_path.is_file() else ""
    product = json.loads((proto / "product.json").read_text(encoding="utf-8"))
    fragments = {}
    if level == "L1":
        for s in product["screens"]:
            fragments[s["id"]] = (proto / "screens" / f"{s['id']}.html").read_text(encoding="utf-8")

    title = str(product.get("title") or proto.resolve().parent.name)
    slots = {
        "__TITLE__": title.replace("&", "&amp;").replace("<", "&lt;"),
        "/*__TOKENS__*/": tokens.replace("</", "<\\/"),
        "/*__THEME__*/": theme.replace("</", "<\\/"),
        "__PRODUCT__": embed(product),
        "__FRAGMENTS__": embed(fragments),
        "__LEVEL__": embed(level),
    }
    pattern = re.compile("|".join(re.escape(k) for k in slots))
    page = pattern.sub(lambda m: slots[m.group(0)], TEMPLATE.read_text(encoding="utf-8"))
    out = proto / "index.html"
    out.write_text(page, encoding="utf-8")
    for code, msg in result["gaps"]:
        print(f"GAP {code}: {msg}")
    c = result["counts"]
    print(f"BUILT {out} level={level} scope={result['scope']} roles={c['roles']} screens={c['screens']} "
          f"transitions={c['transitions']} flows={c['flows']} gaps={len(result['gaps'])} "
          f"styled={'yes' if tokens else 'no'} theme={'yes' if theme else 'no'}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
