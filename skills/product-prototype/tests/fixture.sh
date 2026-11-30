#!/usr/bin/env bash
#
# fixture.sh — one small, valid prototype both suites start from, and a way to break it.
#
#   make_fixture <dir>                 write a valid L1 prototype into <dir>
#   mutate <dir> '<python statement>'  edit product.json; `p` is the parsed object
#
# Each case breaks exactly one thing on a fresh copy, so a failure names one rule.

make_fixture() {
  local d="$1"
  mkdir -p "$d/screens"
  cat > "$d/product.json" <<'EOF'
{
  "id": "invoices",
  "title": "Invoices",
  "status": "draft",
  "vision": "Small firms send invoices and clients pay them.",
  "roles": [
    {"id": "admin", "title": "Admin", "entry": "dashboard", "seesAll": true, "source": "answered"},
    {"id": "client", "title": "Client", "entry": "my-invoices", "source": "answered"}
  ],
  "features": [
    {"id": "create-invoice", "title": "Create an invoice", "priority": "core", "source": "answered"},
    {"id": "pay-invoice", "title": "Pay an invoice", "priority": "core", "source": "answered"},
    {"id": "export-csv", "title": "Export to CSV", "priority": "maybe", "source": "assumed"}
  ],
  "entities": [
    {"id": "invoice", "title": "Invoice", "fields": ["number", "client", "amount", "status"], "source": "answered"}
  ],
  "records": [
    {"entity": "invoice", "owner": "client", "values": {"number": "INV-1", "client": "Acme", "amount": "120.00", "status": "sent"}},
    {"entity": "invoice", "values": {"number": "INV-2", "client": "Globex", "amount": "80.00", "status": "draft"}}
  ],
  "screens": [
    {"id": "dashboard", "title": "Dashboard", "roles": ["admin"], "features": ["create-invoice"], "states": ["default", "empty"]},
    {"id": "new-invoice", "title": "New invoice", "roles": ["admin"], "features": ["create-invoice"], "states": ["default", "error"]},
    {"id": "my-invoices", "title": "My invoices", "roles": ["client"], "features": ["pay-invoice"], "states": ["default", "empty"]},
    {"id": "pay", "title": "Pay", "roles": ["client"], "features": ["pay-invoice"], "states": ["default"]}
  ],
  "transitions": [
    {"from": "dashboard", "to": "new-invoice", "label": "New invoice"},
    {"from": "new-invoice", "to": "dashboard", "label": "Save"},
    {"from": "my-invoices", "to": "pay", "label": "Pay"},
    {"from": "pay", "to": "my-invoices", "label": "Done"}
  ],
  "flows": [
    {"id": "create", "title": "Admin creates an invoice", "role": "admin", "steps": ["dashboard", "new-invoice", "dashboard"], "source": "answered"},
    {"id": "pay", "title": "Client pays", "role": "client", "steps": ["my-invoices", "pay", "my-invoices"], "source": "assumed"}
  ],
  "openQuestions": [
    {"id": "partial-pay", "text": "Can a client pay part of an invoice?", "screen": "pay"}
  ]
}
EOF
  cat > "$d/screens/dashboard.html" <<'EOF'
<h2>Invoices</h2>
<button data-go="new-invoice">New invoice</button>
<table><tbody data-list="invoice"><tr><td data-field="number"></td><td data-field="client"></td><td data-field="amount"></td></tr></tbody></table>
<p data-state="empty">No invoices yet.</p>
EOF
  cat > "$d/screens/new-invoice.html" <<'EOF'
<h2>New invoice</h2>
<label>Client <input></label>
<p data-state="error">Amount must be above zero.</p>
<button data-go="dashboard">Save</button>
EOF
  cat > "$d/screens/my-invoices.html" <<'EOF'
<h2>My invoices</h2>
<ul data-list="invoice"><li><span data-field="number"></span> <span data-field="amount"></span> <button data-go="pay">Pay</button></li></ul>
<p data-state="empty">Nothing to pay.</p>
EOF
  cat > "$d/screens/pay.html" <<'EOF'
<h2>Pay</h2>
<button data-go="my-invoices">Done</button>
EOF
}

# make_feature_fixture <repo> — a git repo with two built pages, and a feature prototype for a CSV
# export at <repo>/docs/export-csv/prototype: the invoice list is changed, the export screen is new.
make_feature_fixture() {
  local r="$1" d="$1/docs/export-csv/prototype"
  mkdir -p "$r/.git" "$r/src/pages" "$d/screens"
  printf 'export const InvoiceList = () => null\n' > "$r/src/pages/InvoiceList.tsx"
  printf 'export const Login = () => null\n' > "$r/src/pages/Login.tsx"
  cat > "$d/product.json" <<'EOF'
{
  "id": "export-csv",
  "title": "Export invoices as CSV",
  "status": "draft",
  "scope": "feature",
  "request": "let admins export invoices as CSV",
  "vision": "Admins hand a month of invoices to the accountant without copying rows.",
  "roles": [
    {"id": "admin", "title": "Admin", "entry": "login", "seesAll": true, "source": "repo"}
  ],
  "features": [
    {"id": "export-csv", "title": "Export invoices as CSV", "priority": "core", "source": "answered"}
  ],
  "entities": [
    {"id": "invoice", "title": "Invoice", "fields": ["number", "client", "amount"], "source": "repo"}
  ],
  "records": [
    {"entity": "invoice", "values": {"number": "INV-1", "client": "Acme", "amount": "120.00"}}
  ],
  "screens": [
    {"id": "login", "title": "Login", "roles": ["admin"], "status": "existing", "code": ["src/pages/Login.tsx"], "states": ["default"]},
    {"id": "invoices", "title": "Invoices", "roles": ["admin"], "status": "changed", "code": ["src/pages/InvoiceList.tsx"], "features": ["export-csv"], "states": ["default"]},
    {"id": "export", "title": "Export", "roles": ["admin"], "status": "new", "features": ["export-csv"], "states": ["default", "error"]}
  ],
  "transitions": [
    {"from": "login", "to": "invoices", "label": "Sign in"},
    {"from": "invoices", "to": "export", "label": "Export CSV"},
    {"from": "export", "to": "invoices", "label": "Done"}
  ],
  "flows": [
    {"id": "export", "title": "Admin exports a month", "role": "admin", "steps": ["invoices", "export", "invoices"], "source": "answered"}
  ],
  "openQuestions": []
}
EOF
  printf '<h2>Sign in</h2><button data-go="invoices">Sign in</button>\n' > "$d/screens/login.html"
  printf '<h2>Invoices</h2><button data-go="export">Export CSV</button><table><tbody data-list="invoice"><tr><td data-field="number"></td></tr></tbody></table>\n' > "$d/screens/invoices.html"
  printf '<h2>Export</h2><p data-state="error">Nothing in that month.</p><button data-go="invoices">Done</button>\n' > "$d/screens/export.html"
}

mutate() {
  python3 - "$1/product.json" "$2" <<'PY'
import json, sys
path, stmt = sys.argv[1], sys.argv[2]
p = json.load(open(path))
exec(stmt)
json.dump(p, open(path, "w"))
PY
}
