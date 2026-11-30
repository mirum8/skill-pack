# Interview — what to ask, and what to leave to the screen

The interview collects the **whole vision**, not a short pitch: a prototype built on a guess about
who the users are shows a generic product, and the person spends three rounds correcting it back
to theirs. But it stops before the questions a screen answers better. The line between the two is
the whole skill.

How each question is delivered — the one-line brief, `AskUserQuestion` for anything with named
options, `(Recommended)` first, plain English at B2 level, short sentences — is
`${CLAUDE_PLUGIN_ROOT}/skills/spec-brainstorm/references/interview.md` §1 (rules 2 and 3) and §2.
Read those there. This file decides **which** questions exist.

## Ask — the prototype cannot draw these without you

| area | why it comes first | goes into |
|---|---|---|
| **The problem and the people** — who has it, what they do today, what goes wrong | everything on screen serves someone; without this the map has no centre | `vision` |
| **Roles** — every kind of user, what each may see and do, who sees whose data | a role changes the menu, the screens and the records shown; adding one late redraws the map | `roles[]` (`entry`, `seesAll`) |
| **The full feature list** — let them dump it, then play it back as a list to edit | each feature has to land on a screen; one nobody listed is a hole nobody sees | `features[]` |
| **Priorities** — `core` / `later` / `maybe` for each feature | decides what gets drawn in full and what stays a bare node | `features[].priority` |
| **Key scenarios, in their words** — "a client opens the email, pays, gets a receipt" | each one becomes a flow; their wording becomes the flow title | `flows[]` |
| **Out of scope** — what this product deliberately does not do | stops the map growing screens for a product they did not ask for | `vision` (one line), never a screen |
| **The main things it keeps** — invoices, orders, bookings — and two or three fields each | the fake data has to be about the right things | `entities[]` |

Ask for the feature list openly and let it be long and messy. Then **play it back as a numbered
list** with a proposed priority on each, and let them correct it — people correct a list far better
than they compose one, and a priority offered for veto comes back faster than one asked for.

Roles are asked openly too, then confirmed with one call per open choice: "Can a client see other
clients' invoices?" is a yes/no that reshapes the records; "Does the admin also do everything a
manager does?" decides whether two roles collapse into one.

## Do not ask — draw it, and let them react

- Layout, what goes where on a screen, which list is a table and which is cards.
- The exact fields on a form, their order, which are required.
- The order of steps inside a flow, and whether something is one screen or two.
- Empty, error, loading and no-access states.
- Wording of buttons and labels.
- Anything they answer with "it depends" or "I'll know when I see it".

Each of these is a decision you make, record as `assumed`, and put on screen where the person can
point at it. Asking it in the abstract costs a round and the answer usually changes once it is
drawn.

## The stop rule

**Stop when the answers turn into "I need to see it".** Two of those in a row, or one on something
central, ends the interview: the rest belongs on screen. Each such answer becomes an
`openQuestions` entry with the `screen` where it will be settled, so it shows up in the page's left
panel instead of disappearing into the chat.

Also stop when every row in the table above is settled — either answered, or decided by you and
said out loud as a guess. There is no question quota; a person who arrives with a written brief
may need two questions, a person with a vague idea may need six rounds.

## Playing back before building

Before Step 2, play back in one message: the vision in two lines, the roles with one line each,
the feature list grouped by priority, and the scenarios that will become flows — with every guess
marked as a guess. One correction here saves a redraw. Then build; do not wait for a formal yes on
the play-back, because the map is the better place for the next correction.

## Feature — the interview under `--feature`

The request settles the scope and the code answers most of the table above, so the interview is
small. Open with what the code showed — the pages the feature touches, the roles the app has, the
entities it stores — then ask only:

| ask | why |
|---|---|
| **Who uses it** — which existing roles, and whether it needs a new one | a new role redraws access across the app; better to know before the map |
| **The scenarios, in their words** — "at month end the admin exports last month for the accountant" | each one becomes a flow, and every flow must reach the change |
| **What must not change** — the screens, steps or data that stay exactly as they are | it decides which neighbours are drawn `existing` and which `changed` |
| **Where it starts** — the page the person is on when they reach for it | it is the edge of the map, and the place the new control goes |

Priorities apply inside the feature (`core` for the first release of it, `later` for the rest).
The stop rule is the same: "I need to see it" ends the interview. Never ask what a grep, a read of
the routes or a look at the auth code would answer — state it, as `source: repo`, and let them
correct it.

## `source` — the one rule that must not slip

`answered` means the person said it — in the interview, in a comment pin, or by accepting a guess
they were explicitly asked about. `repo` means the code shows it, at a path you can name.
Everything else is `assumed`, including a default they did not
object to because they never saw it. The spec is written with `product.json` as context, and an
`assumed` item there is a guess to confirm; recorded as `answered`, the same guess becomes a
requirement nobody stated, and nothing later will raise it again.
