#!/usr/bin/env bash
#
# check_product.test.sh — the suite for check_product.py, and the only one it gets.
#
# The checker decides whether a prototype's graph is the product it claims to be. Every way it
# can be wrong renders fine: a dead button, a screen nobody reaches, a flow that skips a step, a
# list with no empty state. So the page is not evidence and this suite is.
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SCRIPT="$ROOT/scripts/check_product.py"
source "$ROOT/tests/fixture.sh"
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
pass=0; fail=0; n=0
ok()  { printf '  ok   %s\n' "$1"; pass=$((pass+1)); }
bad() { printf '  FAIL %s\n       %s\n' "$1" "$2"; fail=$((fail+1)); }

fresh() { n=$((n+1)); D="$TMP/p$n"; make_fixture "$D"; }
run() { OUT=$(python3 "$SCRIPT" "$@" 2>&1); RC=$?; }

expect() {
  local name="$1" rc="$2" pattern="$3"
  if [[ $RC -ne $rc ]]; then bad "$name" "exit $RC, wanted $rc: $OUT"; return; fi
  if ! grep -qE -- "$pattern" <<<"$OUT"; then bad "$name" "no /$pattern/ in: $OUT"; return; fi
  ok "$name"
}

echo "check_product.py"

fresh; run "$D"
expect "valid prototype passes" 0 '^CHECK OK level=L1 scope=app roles=2 features=3 screens=4 transitions=4 flows=2'
if grep -q '^ERROR' <<<"$OUT"; then bad "valid prototype has no ERROR" "$OUT"; else ok "valid prototype has no ERROR"; fi
expect "open questions are counted" 0 'openQuestions=1'

fresh; mutate "$D" 'p["screens"][0]["features"]=[]; p["screens"][1]["features"]=[]'
run "$D"
expect "a core feature with no screen is a GAP, not an error" 0 '^GAP feature-unserved: core feature .create-invoice.'

fresh; run "$D"
if grep -q "export-csv" <<<"$OUT"; then bad "a maybe feature with no screen is not a gap" "$OUT"; else ok "a maybe feature with no screen is not a gap"; fi

fresh; mutate "$D" 'p["screens"][2]["states"]=["default"]'
sed -i.bak '/data-state="empty"/d' "$D/screens/my-invoices.html"
run "$D"
expect "a list with no empty state is a GAP" 0 '^GAP no-empty-state: screen .my-invoices.'

fresh; mutate "$D" 'p["transitions"].append({"from":"pay","to":"receipt","label":"Receipt"})'
run "$D"
expect "a transition to a missing screen fails" 1 '^ERROR transition: .*does not exist'

fresh; mutate "$D" 'p["transitions"]=[t for t in p["transitions"] if t["from"]!="new-invoice"]'
sed -i.bak '/data-go="dashboard"/d' "$D/screens/new-invoice.html"
run "$D"
expect "a flow step with no transition fails" 1 '^ERROR flow-gap: flow .create.: no transition .new-invoice. -> .dashboard.'

fresh; mutate "$D" 'p["screens"].append({"id":"settings","title":"Settings","roles":["admin"],"states":["default"]})'
printf '<h2>Settings</h2>\n' > "$D/screens/settings.html"
run "$D"
expect "a screen its role cannot reach fails" 1 "^ERROR unreachable: screen .settings.: role .admin."

fresh; mutate "$D" 'p["flows"]=[f for f in p["flows"] if f["role"]!="client"]'
run "$D"
expect "a role with no flow fails" 1 "^ERROR role-no-flow: role .client."

fresh; mutate "$D" 'p["roles"][1]["entry"]="dashboard"'
run "$D"
expect "an entry screen the role cannot see fails" 1 "^ERROR entry: role .client.: entry screen .dashboard. does not list this role"

fresh; mutate "$D" 'p["transitions"].append({"from":"pay","to":"dashboard","label":"Admin view"})'
run "$D"
expect "a transition into a hidden screen with no denied state fails" 1 "^ERROR transition-role: .*cannot see .dashboard. and .dashboard. has no 'denied' state"

fresh; mutate "$D" 'p["transitions"].append({"from":"pay","to":"dashboard","label":"Admin view"}); p["screens"][0]["states"].append("denied")'
run "$D"
expect "the same transition passes once the target draws 'denied'" 0 '^CHECK OK'

fresh; mutate "$D" 'p["transitions"].append({"from":"dashboard","to":"pay","label":"Pay","roles":["client"]})'
run "$D"
expect "a transition role that cannot see its source fails" 1 "^ERROR transition-role: .*role .client. cannot see .dashboard."

fresh; printf '<button data-go="pay">Pay</button>\n' >> "$D/screens/dashboard.html"
run "$D"
expect "a data-go with no transition is a dead link" 1 "^ERROR dead-link: screens/dashboard.html: data-go='pay'"

fresh; rm "$D/screens/pay.html"
run "$D"
expect "a screen with no fragment fails at L1" 1 "^ERROR fragment-missing: screen .pay."
run "$D" --level L0
expect "the same prototype passes at L0, which has no fragments" 0 '^CHECK OK level=L0'

fresh; sed -i.bak '/data-state="error"/d' "$D/screens/new-invoice.html"
run "$D"
expect "a declared state the fragment never draws fails" 1 "^ERROR fragment: screen .new-invoice.: state .error. is declared"

fresh; printf '<img src="https://example.com/logo.png">\n' >> "$D/screens/pay.html"
run "$D"
expect "a fragment loading an image from the network fails" 1 "^ERROR network: screens/pay.html"

fresh; printf '<div style="background:url(//cdn.example.com/a.png)"></div>\n' >> "$D/screens/pay.html"
run "$D"
expect "a protocol-relative url() in a fragment fails" 1 "^ERROR network: screens/pay.html"

fresh; printf '<a href="#top">Top</a><img src="data:image/gif;base64,R0lGODlhAQABAAAAACw=">\n' >> "$D/screens/pay.html"
run "$D"
expect "local anchors and data: images are not network loads" 0 '^CHECK OK'

fresh; printf '<img src="data:image/gif;base64,R0=" srcset="data:image/gif;base64,R0= 1x, https://cdn.example.com/a@2x.png 2x">\n' >> "$D/screens/pay.html"
run "$D"
expect "a remote second srcset candidate fails" 1 "^ERROR network: screens/pay.html"

fresh; printf '<div style="background-image: image-set(\x27a.png\x27 1x, \x27https://cdn.example.com/b.png\x27 2x)"></div>\n' >> "$D/screens/pay.html"
run "$D"
expect "a remote image-set candidate fails" 1 "^ERROR network: screens/pay.html"

fresh; printf '<style>#pp-body h2 { background: url("https://cdn.example.com/x.png"); }</style>\n' >> "$D/screens/pay.html"
run "$D"
expect "a remote url() inside a fragment's <style> fails" 1 "^ERROR network: screens/pay.html"

fresh; printf '<!-- was: <img src="https://cdn.example.com/old.png"> -->\n<p>Paste a CSS @import line here</p>\n' >> "$D/screens/pay.html"
run "$D"
expect "a commented-out remote image and the words @import in text are inert" 0 '^CHECK OK'

fresh; printf '#pp-body { font-family: system-ui; }\n@media (max-width: 600px) { #pp-body h2, #pp-body .x { font-size: 20px; } }\n@keyframes pulse { from { opacity: .4; } to { opacity: 1; } }\n#pp-body p { color: var(--color-on-surface, #222); }\n' > "$D/theme.css"
run "$D" --level L0
expect "a scoped theme with @media, @keyframes and fallback vars passes" 0 '^CHECK OK'

fresh; printf '#pp-body h2 { font-size: 28px; }\nheader { display: none; }\n' > "$D/theme.css"
run "$D" --level L0
expect "a theme selector outside #pp-body fails" 1 "^ERROR theme: theme.css: selector 'header' is not scoped under #pp-body"

fresh; printf '@media print { #pp-body h2, aside { display: none; } }\n' > "$D/theme.css"
run "$D" --level L0
expect "an unscoped selector inside @media fails" 1 "^ERROR theme: theme.css: selector 'aside' is not scoped"

fresh; printf '#pp-bodyx p { color: red; }\n' > "$D/theme.css"
run "$D" --level L0
expect "a look-alike id is not the scope" 1 "^ERROR theme: theme.css: selector '#pp-bodyx p'"

fresh; printf '#pp-body button { background: var(--color-primary); }\n' > "$D/theme.css"
run "$D" --level L0
expect "a var() with no fallback fails" 1 "^ERROR theme: theme.css: var\(--color-primary\) has no fallback"

fresh; printf '#pp-body { font-family: system-ui; }\n' > "$D/theme.css"
run "$D" --level L0
expect "a local theme.css passes" 0 '^CHECK OK'
printf '@font-face { font-family: X; src: url(https://fonts.gstatic.com/x.woff2); }\n' > "$D/theme.css"
run "$D" --level L0
expect "a web font in theme.css fails at any level" 1 "^ERROR network: theme.css"

fresh; printf '<p data-state="loading">…</p>\n' >> "$D/screens/pay.html"
run "$D"
expect "a drawn state the screen never declares fails" 1 "^ERROR fragment: screens/pay.html: data-state='loading'"

fresh; sed -i.bak 's/data-field="client"/data-field="due"/' "$D/screens/dashboard.html"
run "$D"
expect "a data-field not on its list's entity fails" 1 "^ERROR fragment: screens/dashboard.html: data-field='due' is not a field of 'invoice'"

fresh; mutate "$D" 'p["entities"].append({"id":"customer","title":"Customer","fields":["name","email"],"source":"assumed"})'
printf '<ul data-list="customer"><li data-field="name"></li></ul>\n' >> "$D/screens/dashboard.html"
sed -i.bak 's/<td data-field="client"><\/td>/<td data-field="email"><\/td>/' "$D/screens/dashboard.html"
run "$D"
expect "a field of another list on the same screen fails" 1 "^ERROR fragment: screens/dashboard.html: data-field='email' is not a field of 'invoice'"

fresh; printf '<p data-field="amount"></p>\n' >> "$D/screens/pay.html"
run "$D"
expect "a data-field outside any list fails" 1 "^ERROR fragment: screens/pay.html: data-field='amount' sits outside any data-list"

fresh; printf '<h2>Pay</h2>\n' > "$D/screens/pay.html"
mutate "$D" 'p["transitions"].append({"from":"pay","to":"my-invoices","label":"Back"})'
run "$D"
expect "a flow step whose screen has no control for it fails" 1 "^ERROR flow-control: flow 'pay': screens/pay.html has no data-go='my-invoices'"
run "$D" --level L0
expect "the same prototype passes at L0, where there are no controls yet" 0 '^CHECK OK level=L0'

fresh; mutate "$D" 'del p["id"]'
run "$D"
expect "a product with no id fails" 1 "^ERROR id: the product needs a kebab-case id"

fresh; mutate "$D" 'del p["flows"][0]["source"]'
run "$D"
expect "a flow with no source fails" 1 "^ERROR source: flow 'create'"

fresh; mutate "$D" 'del p["entities"][0]["source"]'
run "$D"
expect "an entity with no source fails" 1 "^ERROR source: entity 'invoice'"

fresh; mutate "$D" 'p["roles"][0]["entry"]=["dashboard"]'
run "$D"
expect "a value of the wrong type is an error, not a crash" 1 "^ERROR shape: a value in product.json has the wrong type"

fresh; printf '<ul data-list="payment"></ul>\n' >> "$D/screens/pay.html"
run "$D"
expect "a data-list naming no entity fails" 1 "^ERROR fragment: screens/pay.html: data-list='payment'"

fresh; mutate "$D" 'p["records"][0]["values"]["due"]="2026-01-01"'
run "$D"
expect "a record field not on its entity fails" 1 "^ERROR record: record #0 \(invoice\): fields \['due'\]"

fresh; mutate "$D" 'p["records"][0]["owner"]="guest"'
run "$D"
expect "a record owned by no role fails" 1 "^ERROR record: .*owner 'guest'"

fresh; mutate "$D" 'p["features"][2]["source"]="guessed"'
run "$D"
expect "a source outside answered/assumed fails" 1 "^ERROR source: feature 'export-csv'"

fresh; mutate "$D" 'p["status"]="done"'
run "$D"
expect "an unknown status fails" 1 "^ERROR status:"

fresh; mutate "$D" 'p["screens"][3]["id"]="Pay Screen"'
run "$D"
expect "a non-kebab id fails" 1 "^ERROR id: screens: id 'Pay Screen'"

fresh; mutate "$D" 'p["screens"].append(dict(p["screens"][3]))'
run "$D"
expect "a duplicate id fails" 1 "^ERROR duplicate: screens: id 'pay'"

fresh; mutate "$D" 'p["roles"]=[]'
run "$D" --level L0
expect "no roles at all fails" 1 "^ERROR no-roles:"

fresh; mutate "$D" 'p["openQuestions"][0]["screen"]="checkout"'
run "$D"
expect "an open question on a missing screen fails" 1 "^ERROR question: open question 'partial-pay'"

fresh; mutate "$D" 'p["screens"]="dashboard"'
run "$D" --level L0
expect "a kind that is not a list fails, it is not skipped" 1 "^ERROR shape: screens must be a list"

echo " feature scope"
ffresh() { n=$((n+1)); R="$TMP/r$n"; make_feature_fixture "$R"; D="$R/docs/export-csv/prototype"; }

ffresh; run "$D"
expect "a valid feature prototype passes" 0 '^CHECK OK level=L1 scope=feature roles=1 features=1 screens=3'
if grep -q '^ERROR' <<<"$OUT"; then bad "a valid feature prototype has no ERROR" "$OUT"; else ok "a valid feature prototype has no ERROR"; fi

ffresh; mutate "$D" 'del p["request"]'
run "$D"
expect "a feature prototype with no request fails" 1 "^ERROR request:"

ffresh; mutate "$D" 'del p["screens"][2]["status"]'
run "$D"
expect "a feature screen with no status fails" 1 "^ERROR screen-status: screen 'export'"

fresh; run "$D"
expect "an app prototype needs no status, it defaults to new" 0 '^CHECK OK level=L1 scope=app'

ffresh; mutate "$D" 'del p["screens"][1]["code"]'
run "$D"
expect "a changed screen citing no code fails" 1 "^ERROR code: screen 'invoices' is changed but cites no code"

ffresh; mutate "$D" 'p["screens"][0]["code"]=["src/pages/SignIn.tsx"]'
run "$D"
expect "a cited file that does not exist fails" 1 "^ERROR code: screen 'login': cited 'src/pages/SignIn.tsx' is not a file inside the repository"

ffresh; mutate "$D" 'p["screens"][0]["code"]=["../outside.txt"]'
touch "$TMP/outside.txt"
run "$D"
expect "a cited path outside the repository fails" 1 "^ERROR code: screen 'login': cited '../outside.txt' is not a file inside the repository"

ffresh; mutate "$D" 'p["screens"][0]["code"]=["src/pages"]'
run "$D"
expect "a cited directory is not a citation" 1 "^ERROR code: screen 'login': cited 'src/pages' is not a file"

ffresh; mutate "$D" "p['screens'][0]['code']=['$R/src/pages/Login.tsx']"
run "$D"
expect "an absolute citation fails, it breaks in another checkout" 1 "^ERROR code: screen 'login': cited '/.*Login.tsx' is not a file inside the repository"

ffresh; mutate "$D" 'p["screens"][0]["code"]=["src/pages/Lo\u0000gin.tsx"]'
run "$D"
expect "a citation with a NUL byte is an error, not a traceback" 1 "^ERROR code: screen 'login': cited"

ffresh; mutate "$D" 'p["screens"][2]["code"]="src/pages/Export.tsx"'
run "$D"
expect "code that is not a list fails on a new screen too" 1 "^ERROR code: screen 'export': code must be a non-empty list"

ffresh; mutate "$D" 'p["flows"]=[{"id":"inline","title":"Admin exports in place","role":"admin","steps":["invoices"],"source":"answered"}]'
run "$D"
expect "a one-step flow on a changed screen passes under --feature" 0 '^CHECK OK level=L1 scope=feature'

ffresh; mutate "$D" 'p["flows"].append({"id":"look","title":"Admin signs in","role":"admin","steps":["login"],"source":"repo"})'
run "$D"
expect "a one-step flow on an existing screen fails" 1 "^ERROR flow: flow 'look': needs at least two steps"

fresh; mutate "$D" 'p["flows"].append({"id":"one","title":"Look","role":"admin","steps":["dashboard"],"source":"answered"})'
run "$D"
expect "a one-step flow fails in an app prototype" 1 "^ERROR flow: flow 'one': needs at least two steps"

ffresh; mutate "$D" 'p["roles"].append({"id":"member","title":"Member","entry":"login","source":"repo"}); p["screens"][0]["roles"].append("member"); p["transitions"][0]["roles"]=["admin"]'
run "$D"
expect "a context-only role needs no flow under --feature" 0 '^CHECK OK level=L1 scope=feature roles=2'

ffresh; mutate "$D" 'p["roles"].append({"id":"member","title":"Member","entry":"login","source":"repo"}); p["screens"][0]["roles"].append("member"); p["screens"][1]["roles"].append("member"); p["transitions"][0]["roles"]=["admin","member"]'
run "$D"
expect "a role that sees the change still needs a flow" 1 "^ERROR role-no-flow: role 'member'"

ffresh; rm -r "$R/.git"
run "$D"
expect "cited code outside any git repository fails" 1 "^ERROR code: screen 'login' cites code, but .* is not inside a git repository"

ffresh; mutate "$D" 'p["screens"][2]["status"]="existing"; p["screens"][2]["code"]=["src/pages/Login.tsx"]; p["screens"][1]["status"]="existing"'
run "$D"
expect "a feature with no changed or new screen fails" 1 "^ERROR no-change:"

ffresh; mutate "$D" 'p["screens"][1]["status"]="existing"; p["flows"].append({"id":"sign-in","title":"Sign in","role":"admin","steps":["login","invoices"],"source":"repo"})'
run "$D"
expect "a flow that never reaches the change fails" 1 "^ERROR flow-untouched: flow 'sign-in'"

ffresh; mutate "$D" 'p["features"].append({"id":"sign-in","title":"Sign in","priority":"core","source":"repo"}); p["screens"][0]["features"]=["sign-in"]'
run "$D"
expect "a feature served only by existing screens is a GAP" 0 "^GAP feature-already-built: feature 'sign-in'"

ffresh; mutate "$D" 'p["scope"]="module"'
run "$D"
expect "an unknown scope fails" 1 "^ERROR scope:"

echo " input"
fresh; printf '{not json' > "$D/product.json"
run "$D"
expect "unreadable JSON exits 2" 2 '^CHECK UNREADABLE: product.json is not readable JSON'

run "$TMP/nowhere"
expect "a missing product.json exits 2" 2 '^CHECK UNREADABLE: no product.json'

fresh; run "$D" --level L3
expect "an unknown level is usage" 2 'usage'

run
expect "no arguments is usage" 2 'usage'

echo
echo "$pass passed, $fail failed"
[[ $fail -eq 0 ]]
