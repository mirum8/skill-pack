#!/usr/bin/env bash
#
# build_product.test.sh — the suite for build_product.py, and the only one it gets.
#
# The build decides what the person is shown. A page built over a broken graph, a page that
# silently dropped a screen, a page that needs the network, a page whose embedded data was
# corrupted by its own template — each one still opens, so the page is not evidence and this
# suite is.
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SCRIPT="$ROOT/scripts/build_product.py"
source "$ROOT/tests/fixture.sh"
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
pass=0; fail=0; n=0
ok()  { printf '  ok   %s\n' "$1"; pass=$((pass+1)); }
bad() { printf '  FAIL %s\n       %s\n' "$1" "$2"; fail=$((fail+1)); }

fresh() { n=$((n+1)); D="$TMP/p$n"; make_fixture "$D"; }
run() { OUT=$(python3 "$SCRIPT" "$@" 2>&1); RC=$?; }

embedded() {
  python3 - "$1" "$2" <<'PY'
import json, re, sys
html = open(sys.argv[1]).read()
m = re.search(r'<script type="application/json" id="%s">(.*?)</script>' % re.escape(sys.argv[2]), html, re.S)
print(json.dumps(json.loads(m.group(1))) if m else "MISSING")
PY
}

echo "build_product.py"

fresh; run "$D"
if [[ $RC -eq 0 && -f "$D/index.html" ]] && grep -qE "^BUILT .*index.html level=L1 scope=app roles=2 screens=4 transitions=4 flows=2 .*styled=no theme=no$" <<<"$OUT"; then
  ok "a valid prototype builds"
else
  bad "a valid prototype builds" "rc=$RC $OUT"
fi

P=$(embedded "$D/index.html" pp-product)
if python3 -c 'import json,sys; p=json.loads(sys.argv[1]); assert [s["id"] for s in p["screens"]]==["dashboard","new-invoice","my-invoices","pay"]; assert len(p["transitions"])==4; assert [r["id"] for r in p["roles"]]==["admin","client"]' "$P" 2>/dev/null; then
  ok "every screen, transition and role reaches the page"
else
  bad "every screen, transition and role reaches the page" "$P"
fi

FR=$(embedded "$D/index.html" pp-fragments)
if python3 -c 'import json,sys; f=json.loads(sys.argv[1]); assert sorted(f)==["dashboard","my-invoices","new-invoice","pay"]; assert "data-go=\"new-invoice\"" in f["dashboard"]' "$FR" 2>/dev/null; then
  ok "every fragment is embedded verbatim"
else
  bad "every fragment is embedded verbatim" "$FR"
fi

if grep -qiE '(src|href)=["'"'"']?https?:|@import|url\(https?:' "$D/index.html"; then
  bad "the page loads nothing from the network" "$(grep -oiE '(src|href)=["'"'"']?https?:[^ ]*|@import[^;]*|url\(https?:[^)]*' "$D/index.html" | head -3)"
else
  ok "the page loads nothing from the network"
fi

if grep -qE '__(TITLE|PRODUCT|FRAGMENTS|LEVEL)__|/\*__(TOKENS|THEME)__\*/' "$D/index.html"; then
  bad "no template slot is left unfilled" "$(grep -oE '__[A-Z]+__' "$D/index.html" | sort -u)"
else
  ok "no template slot is left unfilled"
fi

if command -v node >/dev/null 2>&1; then
  python3 - "$D/index.html" "$TMP/runtime.js" <<'PY'
import re, sys
html = open(sys.argv[1]).read()
scripts = re.findall(r"<script>(.*?)</script>", html, re.S)
open(sys.argv[2], "w").write("\n".join(scripts))
PY
  if node --check "$TMP/runtime.js" 2>"$TMP/node.err"; then ok "the page script parses"; else bad "the page script parses" "$(cat "$TMP/node.err")"; fi
else
  echo "  skip the page script parses (node not on PATH)"
fi

if grep -q 'window.ppWalk = function' "$D/index.html"; then ok "the page carries the walk probe"; else bad "the page carries the walk probe" "no window.ppWalk"; fi

fresh; mutate "$D" 'p["vision"]="uses __FRAGMENTS__ and </script> and __LEVEL__ literally"; p["title"]="A & B <c>"'
run "$D"
P=$(embedded "$D/index.html" pp-product)
if [[ $RC -eq 0 ]] && python3 -c 'import json,sys; p=json.loads(sys.argv[1]); assert p["vision"]=="uses __FRAGMENTS__ and </script> and __LEVEL__ literally"' "$P" 2>/dev/null; then
  ok "data that looks like a template slot or a closing tag survives intact"
else
  bad "data that looks like a template slot or a closing tag survives intact" "rc=$RC $P"
fi
if grep -q '<title>A &amp; B &lt;c> — prototype</title>' "$D/index.html"; then ok "the title is escaped"; else bad "the title is escaped" "$(grep -o '<title>.*</title>' "$D/index.html")"; fi

fresh; mutate "$D" 'p["vision"]="see <!--<script> and </script>"'
run "$D"
P=$(embedded "$D/index.html" pp-product)
if [[ $RC -eq 0 ]] && python3 -c 'import json,sys; assert json.loads(sys.argv[1])["vision"]=="see <!--<script> and </script>"' "$P" 2>/dev/null && ! grep -q '<!--<script>' "$D/index.html"; then
  ok "an HTML comment opener in the data cannot swallow the script block"
else
  bad "an HTML comment opener in the data cannot swallow the script block" "rc=$RC $P"
fi

fresh; mutate "$D" 'p["roles"][0]["entry"]=["dashboard"]'
run "$D"
if [[ $RC -eq 1 && ! -f "$D/index.html" ]] && grep -q '^ERROR shape' <<<"$OUT"; then ok "a wrongly typed value refuses the build, it does not crash it"; else bad "a wrongly typed value refuses the build, it does not crash it" "rc=$RC $OUT"; fi

fresh; printf '<button data-go="pay">Pay</button>\n' >> "$D/screens/dashboard.html"
run "$D"
if [[ $RC -eq 1 && ! -f "$D/index.html" ]] && grep -q '^BUILD REFUSED errors=1' <<<"$OUT" && grep -q '^ERROR dead-link' <<<"$OUT"; then
  ok "a dead link refuses the build and writes nothing"
else
  bad "a dead link refuses the build and writes nothing" "rc=$RC $OUT"
fi

fresh; run "$D"; cp "$D/index.html" "$TMP/before.html"
mutate "$D" 'p["transitions"].append({"from":"pay","to":"gone","label":"x"})'
run "$D"
if [[ $RC -eq 1 ]] && cmp -s "$D/index.html" "$TMP/before.html"; then
  ok "a refused build leaves the last good page untouched"
else
  bad "a refused build leaves the last good page untouched" "rc=$RC"
fi

fresh; rm -r "$D/screens"
run "$D" --level L0
if [[ $RC -eq 0 ]] && [[ "$(embedded "$D/index.html" pp-fragments)" == "{}" ]] && [[ "$(embedded "$D/index.html" pp-level)" == '"L0"' ]]; then
  ok "L0 builds the map with no fragments"
else
  bad "L0 builds the map with no fragments" "rc=$RC $OUT"
fi

fresh; printf ':root {\n  --color-primary: #855300;\n  --color-surface: #f9f9ff;\n}\n' > "$TMP/tokens.css"
run "$D" --tokens "$TMP/tokens.css"
if [[ $RC -eq 0 ]] && grep -q -- '--color-primary: #855300;' "$D/index.html" && grep -q 'styled=yes theme=no$' <<<"$OUT"; then
  ok "--tokens inlines the design tokens"
else
  bad "--tokens inlines the design tokens" "rc=$RC $OUT"
fi

fresh; printf '#pp-body h2 { letter-spacing: -0.02em; }\n' > "$D/theme.css"
run "$D"
if [[ $RC -eq 0 ]] && grep -q 'theme=yes$' <<<"$OUT" && python3 - "$D/index.html" <<'PY2'
import re, sys
html = open(sys.argv[1]).read()
base = html.index("</style>")
theme = html.index("#pp-body h2 { letter-spacing: -0.02em; }")
assert re.search(r'<style id="pp-theme">\s*#pp-body h2', html) and theme > base
PY2
then ok "theme.css is inlined after the base styles, so it can override them"; else bad "theme.css is inlined after the base styles, so it can override them" "rc=$RC $OUT"; fi

fresh; printf 'header { display: none; }\n' > "$D/theme.css"
run "$D"
if [[ $RC -eq 1 && ! -f "$D/index.html" ]] && grep -q '^ERROR theme:' <<<"$OUT"; then ok "a theme that would hide the page's controls refuses the build"; else bad "a theme that would hide the page's controls refuses the build" "rc=$RC $OUT"; fi

fresh; printf '@import url("https://fonts.googleapis.com/css2?family=Inter");\n' > "$D/theme.css"
run "$D"
if [[ $RC -eq 1 && ! -f "$D/index.html" ]] && grep -q '^ERROR network: theme.css' <<<"$OUT"; then ok "a web font in theme.css refuses the build"; else bad "a web font in theme.css refuses the build" "rc=$RC $OUT"; fi

fresh; printf 'body { color: red; }\n' > "$TMP/notokens.css"
run "$D" --tokens "$TMP/notokens.css"
if [[ $RC -eq 2 && ! -f "$D/index.html" ]] && grep -q 'no CSS custom properties' <<<"$OUT"; then
  ok "a --tokens file with no custom properties is refused"
else
  bad "a --tokens file with no custom properties is refused" "rc=$RC $OUT"
fi

fresh; run "$D" --tokens "$TMP/absent.css"
if [[ $RC -eq 2 && ! -f "$D/index.html" ]]; then ok "a missing --tokens file exits 2"; else bad "a missing --tokens file exits 2" "rc=$RC $OUT"; fi

fresh; mutate "$D" 'p["screens"][0]["features"]=[]; p["screens"][1]["features"]=[]'
run "$D"
if [[ $RC -eq 0 ]] && grep -q '^GAP feature-unserved' <<<"$OUT" && grep -q 'gaps=1' <<<"$OUT"; then
  ok "gaps are printed and still build"
else
  bad "gaps are printed and still build" "rc=$RC $OUT"
fi

R="$TMP/feature"; make_feature_fixture "$R"; D="$R/docs/export-csv/prototype"
run "$D"
P=$(embedded "$D/index.html" pp-product)
if [[ $RC -eq 0 ]] && grep -q 'scope=feature' <<<"$OUT" && python3 -c 'import json,sys; p=json.loads(sys.argv[1]); assert [s["status"] for s in p["screens"]]==["existing","changed","new"]; assert p["screens"][0]["code"]==["src/pages/Login.tsx"]' "$P" 2>/dev/null; then
  ok "a feature prototype builds with each screen's status and cited code"
else
  bad "a feature prototype builds with each screen's status and cited code" "rc=$RC $OUT"
fi
mutate "$D" 'p["screens"][0]["code"]=["src/pages/Gone.tsx"]'
cp "$D/index.html" "$TMP/feature-before.html"
run "$D"
if [[ $RC -eq 1 ]] && cmp -s "$D/index.html" "$TMP/feature-before.html" && grep -q '^ERROR code:' <<<"$OUT"; then
  ok "a feature screen citing missing code refuses the build"
else
  bad "a feature screen citing missing code refuses the build" "rc=$RC $OUT"
fi

run "$TMP/nowhere"
if [[ $RC -eq 2 ]] && grep -q '^BUILD UNREADABLE' <<<"$OUT"; then ok "a missing product.json exits 2"; else bad "a missing product.json exits 2" "rc=$RC $OUT"; fi

run
if [[ $RC -eq 2 ]]; then ok "no arguments is usage"; else bad "no arguments is usage" "rc=$RC"; fi

echo
echo "$pass passed, $fail failed"
[[ $fail -eq 0 ]]
