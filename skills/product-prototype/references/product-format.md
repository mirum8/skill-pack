# `product.json` and the screen fragments

`scripts/check_product.py` is the authority on every rule here; this file explains them. Ids are
lower-case kebab-case everywhere (`new-invoice`, not `NewInvoice`), unique within their kind.

## `product.json`

```json
{
  "id": "invoices",
  "title": "Invoices",
  "status": "draft",
  "vision": "Small firms send invoices and clients pay them online. Not an accounting system.",
  "roles": [
    {"id": "admin", "title": "Admin", "entry": "dashboard", "seesAll": true, "source": "answered"},
    {"id": "client", "title": "Client", "entry": "my-invoices", "source": "answered"}
  ],
  "features": [
    {"id": "create-invoice", "title": "Create an invoice", "priority": "core", "source": "answered"},
    {"id": "export-csv", "title": "Export to CSV", "priority": "maybe", "source": "assumed"}
  ],
  "entities": [
    {"id": "invoice", "title": "Invoice", "fields": ["number", "client", "amount", "status"], "source": "answered"}
  ],
  "records": [
    {"entity": "invoice", "owner": "client", "values": {"number": "INV-1042", "client": "Acme Ltd", "amount": "1 240.00", "status": "sent"}}
  ],
  "screens": [
    {"id": "dashboard", "title": "Dashboard", "roles": ["admin"], "features": ["create-invoice"],
     "states": ["default", "empty"], "purpose": "What the admin sees first: every open invoice."}
  ],
  "transitions": [
    {"from": "dashboard", "to": "new-invoice", "label": "New invoice"},
    {"from": "my-invoices", "to": "pay", "label": "Pay", "roles": ["client"]}
  ],
  "flows": [
    {"id": "create", "title": "Admin creates an invoice", "role": "admin", "steps": ["dashboard", "new-invoice", "dashboard"], "source": "answered"}
  ],
  "openQuestions": [
    {"id": "partial-pay", "text": "Can a client pay part of an invoice?", "screen": "pay"}
  ],
  "feedbackHandled": []
}
```

| key | rules |
|---|---|
| `id` | kebab-case, never changes. Comment exports and the browser's comment store are keyed by it, so two prototypes with the same title never mix their notes. |
| `status` | `draft` or `frozen`. Only the person freezes. |
| `scope` | `app` (the default) or `feature`. A feature prototype also needs `request`: the feature in the person's words. |
| `roles[]` | `entry` is a screen that lists this role. `seesAll: true` shows every record; otherwise a role sees records it owns and records with no `owner`. `source` is `answered`, `assumed`, or `repo` for what was read from the code. |
| `features[]` | `priority` is `core`, `later` or `maybe`. A `core` or `later` feature no screen serves is a `GAP`; a `maybe` one is not. |
| `entities[]` | `fields` is a non-empty list of names. Keep it to what the screens show. `source` as on roles. |
| `records[]` | `values` may only use the entity's fields; `owner`, if present, is a role. Write enough rows to look real (5–8 on a list) and include one awkward one — a long name, a zero, an overdue date. |
| `screens[]` | `status` is `existing`, `changed` or `new` — required under `scope: feature`, `new` by default otherwise. An `existing` or `changed` screen needs `code`: a non-empty list of files it is drawn from, each a path relative to the repo root naming a file inside the repository — never a directory, never an absolute path, which breaks in another checkout. `code` is checked on any screen that carries it. `roles` is who may open it. `states` must include `default`; add `empty`, `error`, `denied` and others the screen really has. `purpose` is one line, shown on L0. |
| `transitions[]` | `from` → `to` with a `label` that is the button or link text. `roles` defaults to the roles of `from`; every role listed must see `from`. A role that cannot see `to` is allowed only when `to` declares `denied` — that is how a no-access screen is shown on purpose. |
| `flows[]` | One per key scenario, at least one per role. `steps` are screens the role can see, and each consecutive pair needs a transition that role may use — and, at L1, a `data-go` on the earlier screen's fragment, or the journey cannot be clicked through. `source` is `answered` when the flow is one of the person's own scenarios. |
| `openQuestions[]` | `screen` is optional; when set it must exist. |
| `feedbackHandled` | ids of comments already applied or declined. Not checked; read by Step 4. |

Under `scope: feature` the rules shift: at least one screen is `changed` or `new`; every flow
passes through one of them, and a flow may be a single step when that step is changed or new (a
change made in place); a role that sees no changed or new screen is context and owes no flow; and a
feature served only by `existing` screens is a `GAP` — it may already be built.

Every role must reach every screen it lists, starting from its `entry` and following transitions it
may use — an unreachable screen is an `ERROR`, because on the page it looks finished and nobody can
get to it.

## Screen fragments — `screens/<id>.html`

Plain HTML, no `<html>`/`<head>`/`<script>`. The page supplies a neutral base for headings,
buttons, tables and inputs; the screens' real visual design goes in `theme.css` (below), and a
fragment carries only what is particular to that screen.

**Nothing loads from the network** — no `src`, `href`, `srcset` candidate or `style` to
`http(s)://` or `//`, no remote `url()` or `image-set()`, no `@import`. The checker refuses each one,
in a fragment's markup, its `<style>` or `theme.css`; a remote URL inside an HTML comment or in
plain text is inert and passes. Use system font stacks,
inline SVG and `data:` images.

## `theme.css`

Optional, beside `product.json`, inlined by the build after the page's base styles so it can
override them. The checker holds two rules, and the build refuses a theme that breaks either:

- **Every selector starts with `#pp-body`** — the element each screen renders into — including
  inside `@media`, so the map, the panels and the toolbar keep working whatever the theme does.
  `@keyframes` steps and `@font-face` blocks are exempt.
- **Every `var()` carries a fallback** — `var(--color-primary, #1f3a5f)`. Written against the
  `DESIGN.md` variables, a theme without the fallback loses those declarations whenever the build
  runs without `--tokens`.

| attribute | meaning | checked |
|---|---|---|
| `data-go="<screen>"` | clicking it follows the transition to that screen | must match a transition **from this screen**, or the build refuses (`dead-link`) |
| `data-list="<entity>"` | its contents are a template repeated once per record the current role may see | must be an entity |
| `data-field="<field>"` | inside a `data-list`, filled with that field | must sit inside a `data-list` and be a field of **that** list's entity |
| `data-state="<state>"` | shown only in that state; unmarked content is always shown | must be declared on the screen; every declared state except `default` and `denied` must be drawn |

```html
<h2>Invoices</h2>
<button data-go="new-invoice">New invoice</button>
<table>
  <thead><tr><th>Number</th><th>Client</th><th>Amount</th></tr></thead>
  <tbody data-list="invoice"><tr><td data-field="number"></td><td data-field="client"></td><td data-field="amount"></td></tr></tbody>
</table>
<p data-state="empty">No invoices yet. <button data-go="new-invoice">Create the first one</button></p>
```

When a `data-list` renders no rows for the current role and the screen declares `empty`, the page
switches to `empty` by itself — which is exactly how a role with no records first meets the screen.
A `data-state="denied"` block, when present, replaces the page's built-in no-access card.

A list screen with no `empty` state is a `GAP`: every list is empty for someone, first.

## The page

`index.html` has two views and three tools:

- **Map** — every screen as a node, layered left to right by distance from the roles' entries;
  arrows are transitions; nodes and arrows the selected role cannot use are dimmed; the entry has a
  thick border.
- **Screen** — the fragment (L1) or a card listing purpose, features, states and ways out (L0),
  with a state switcher.
- **Role switcher** — "view as"; changes the screen list, the records and the no-access behaviour.
- **Flows** — pick one, step with ‹ ›; the control that leads to the next step is outlined.
- **Comments** — click **Comment**, then any element or node; **Export feedback** downloads the
  notes as JSON, **Clear all** empties them after export. Comments live in the browser's
  `localStorage` until cleared.
- `ppWalk()` — the browser check Step 3 runs. Not a control on the page.
