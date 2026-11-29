---
description: >-
  Understand a business domain and decide what to build in it, then write both into one
  self-contained docs/<topic>/spec.html in seven top-down parts: business requirements, domain,
  architectural characteristics, logical components, architectural style, the decisions (ADRs)
  behind them, and technical details. Interviews first, decides the rest by default, never writes
  without a yes, and fits a weekend project and a work system without asking which. Use for ANY
  request to spec, design or architect a build - "brainstorm", "spec this out", "write a design
  doc / PRD / RFC / technical design", "help me architect X", "how should I build X", "design a
  feature for my app", "explain this domain to me", "/r:spec-brainstorm" - and whenever someone
  describes an idea or a feature and wants it designed and written down rather than coded.
  --explain for an unfamiliar domain adds the domain narrative, actors, event timeline, glossary
  and a worked example, and researches how the industry actually builds this. --feature for a
  feature inside an existing repo writes a delta doc, its ADRs in the main spec.
  --from-prototype writes the spec from a frozen /r:product-prototype. --continue resumes an unfinished or old-shape document; --change
  applies a changed requirement to a spec whose plan is partly built. NOT for the phased
  implementation plan - that's /r:spec-design.
model: fable
effort: high
---

# Brainstorm to specification

Interview the user, then write `docs/<topic>/spec.html` — one self-contained page holding what
the domain is and what to build in it — plus `interview-notes.md`, the answer log.

**It reads top-down, in seven parts.** Business requirements → domain → architectural
characteristics → logical components → architectural style → decisions → technical details, then
a closing risks section. Each part summarises the one below it, so a reader can stop at any
boundary with a coarser but still true picture. `references/sections.md` owns what goes in each;
the order is not negotiable and no part is dropped — a part with little to say is three sentences.
A `--feature` run writes a delta doc with its own seven parts instead, and puts its decisions in
the main spec (below, and `sections.md` §14).

**The ceiling.** This document stops at components, the style, named technologies and the API.
No column types, indexes, code or build order — those belong to `/r:spec-design`, which reads
this document and writes `todo.md` beside it: the build order *and* the design contracts (schema
with real types and indexes, endpoint signatures, module boundaries). Writing the code is
`/r:task-run`. Don't write phases here — two plans drift within a day.

**It fits the project it is given.** No depth question, no size flag. A weekend tool has no
integrations and no operations material, so those *sections* don't exist in its document; a work
system's answers fill them. A section with nothing real to say is deleted, not padded — but a
*part* is never dropped, only shortened, because a missing part reads like a question nobody
asked. Say in one line how you read the project, so a wrong read costs one sentence.

## Never write the document until the user says yes

Before creating or changing `spec.html`, say what you are about to write and wait for an explicit
go-ahead — a stop and an answer, not "generating now" or a summary after the fact. This applies to
the first write and to every later edit: changing a document the user builds on, under them,
destroys their trust in it. When resuming, name the sections that will change and how.

If they say go, write. If they say wait, wait. If they don't answer, don't write.

**`interview-notes.md` is the exception.** It is the working transcript, not a document the user
is asked to accept, so it is written continuously from the first answer batch with no gate —
gating it would mean asking permission to remember, and an interview interrupted before
permission is granted is lost.

## The two modes

**Default.** Interview, then the document, in the seven parts above. No web research.

**`--explain`.** Everything above, plus the layer that teaches the domain — narrative, actors,
event timeline, glossary, a worked example, why the rules are what they are, how the field
usually builds this — and the research that feeds it. Each slots into an existing part rather
than forming its own; `sections.md` §11 says which. Reach for it when the domain is unfamiliar,
or when the user wants to understand a business as much as build in it.

Announce which mode is running in one line. `--explain` is off unless the flag is passed; never
turn it on because the domain looks interesting.

## `--feature` — a feature inside this repo

`/r:spec-brainstorm --feature let users export invoices as CSV` settles the scope, so don't ask
it. Read the repo first (`references/interview.md` §7) and open with what you found.

**A feature is a delta against a system that already has its architecture**, so it does not get a
second app spec. Restating the characteristics, the style and the stack for a CSV export produces a
document that reads like a rival design of the whole system, and its ADRs end up where nobody
reading the main spec will look. Two files instead, one write gate:

- **The feature doc** `docs/<feature>/spec.html` — the build input, in the feature shape
  (`references/sections.md` §14): problem & stories · baseline (what exists, every claim
  `path:line`) · domain delta · behaviour · interface delta · fit check · rollout & risks.
  `/r:spec-design` writes this feature's `todo.md` beside it.
- **The main spec** — the project's one `docs/<topic>/spec.html`. It stays the single place to read
  the current system and every decision: the feature's ADRs go into its Part 6 with the next free
  number, a decision that reverses an older one supersedes it there, the domain, component and API
  changes land in Parts 2, 4 and 7, and Part 1's `Features` section links the feature doc. The
  spec may run ahead of the code — nothing waits for the build.

**Find the main spec first.** Glob `docs/*/spec.html` and drop those whose notes say
`scope: feature`. One left: that is it. Several: ask which. None: write a thin one from the code in
the same run (`sections.md` §14) — all seven parts, every claim cited, Parts 3 and 5 stated as
observed rather than ranked, Part 6 holding only what this feature decides.

**Fit check, not a new architecture.** Read the main spec's Parts 3, 5 and 6 before asking
anything. The feature inherits them; round 5's forced trade-off and round 6's style question are
replaced by one check — does this feature put pressure on any inherited characteristic or on the
style? Where it does not, say so in a line. Where it does, that is a real decision: ask it, log it,
and it becomes an ADR in the main spec.

The rest runs as in the default mode: the `path:line` rule, the coverage floor (feature rows,
`interview.md` §11), the decision log — kept in the main spec's `interview-notes.md`, because its
Part 6 is assembled from it — and the write gate, which names the changes to both files. The
feature's own notes carry `scope: feature` and `baseline: docs/<topic>/spec.html`, and the main
notes get a `## Features` entry (`interview.md` §10). `--explain` composes with it, but on this
path the repo is the research and the external fan-out stays off unless a specific question
survives reading the code.

`--continue` and `--change` on a feature doc follow the same split: stories change in the feature
doc, decisions are added or superseded in the main spec.

## `--from-prototype` — the person has already seen the product

`/r:spec-brainstorm --from-prototype docs/<topic>/prototype` writes the spec from a frozen
`/r:product-prototype`. **Read `references/from-prototype.md` in full before Step 0 goes further.**
It owns the gate, the mapping and how each item's `source` survives into the ledger.

The prototype is the interview so far: roles, flows, features with their v1 line, the entities and
the anti-scope arrive settled, and asking them again invites a different answer than the one the
person gave by clicking. So the funnel starts at the first row the prototype did not settle — almost
always the characteristics, the components, the stack and how the product fails. Three rules carry
it:

- **The prototype's checker is the gate.** A draft prototype, or one whose graph has errors, stops
  the run — a spec over a moving or broken picture cites journeys nobody agreed to.
- **`assumed` stays `assumed`.** Freezing accepted the picture, not every default inside it.
- **The spec goes beside the prototype**, at `docs/<topic>/spec.html`, and Part 1 links it.

It does not combine with `--feature`; a feature prototyped inside an existing app still goes
through `--feature`, with the prototype read as evidence. Everything after the interview — the
decision review, the write gate, the checker, the hand-off — runs as in the default mode.

## `--change` — the requirements moved after the plan was built on them

`/r:spec-brainstorm --change "finance approves invoices, not the author"` updates a written spec
for a business change, when `todo.md` beside it may already be partly built. It interviews only
the area the change touches, and leaves a record `/r:spec-design` reads to plan the rework. The
section `## --change` below owns it.

## Read these before you act

At each gate, read the named file **in full**. A skimmed one produces output that looks right and
is wrong in ways nobody catches until implementation.

| Before you… | Read | It owns |
|---|---|---|
| ask the first question | `references/interview.md` | the three question rules, the funnel, the coverage floor |
| start from a prototype | `references/from-prototype.md` | the gate, the mapping, which rows arrive settled |
| dispatch research agents | `references/research.md` | the three agents, lookup caps, honesty rules |
| write `spec.html` | `references/sections.md`, then `references/html.md` | the seven parts and what goes in each; page, navigation and diagram style |

## Step 0 — ground yourself

Do this silently, then report it in one line.

- **Resume.** Glob `docs/*/interview-notes.md`. If one exists, say so and offer to continue it,
  restart it, or start something else. `--continue` and `--change` skip that offer — see below.
- **Under `--feature`**, the main spec is the baseline, not a collision and not a rival plan — the
  two guards below apply to the feature doc's own folder only.
- **Existing plan guard.** If the repo already has a document that owns its plan — a root
  `PROJECT.md`, or a specification another tool maintains — say so and offer to extend that
  instead. A second document gives the repo two answers to the same question, and the stale one
  wins about half the time.
- **Existing docs.** Read `README`, `CLAUDE.md`, `docs/`, any ADRs. Never re-derive a decision
  already written down.
- **Collision.** If `docs/<topic>/` exists, read it, say so, and update in place. Never mint
  `<topic>-2`.
- **Slug.** 2–4 words, kebab-case, no dates, no `-spec` suffix.

## Step 1 — interview

**Read `references/interview.md` in full now.** It owns the rules every question passes, the
eight-round funnel, the question bank and the pushback rules. Do not improvise questions. The
three rules:

1. **Order by leverage.** Scope reshapes the entity list; entities and characteristics reshape
   the components; components reshape the API. Asking about pagination while the scope is open
   produces a confident document about the wrong system.
2. **Style follows reversibility.** Expensive to get wrong → ask openly. Moderate → propose the
   answer and let them correct it. Cheap and conventional → assert the default and invite a veto.
   People correct far better than they compose. **Architectural characteristics are the one
   exception** and get a fourth style — a forced trade-off — because asked openly they return an
   adjective and asserted as a default they return a shrug.
3. **Two gates.** Could you decide this yourself? Decide it, record it as an assumption, move on.
   Can only they tell you? Ask. **A question that settles scope passes, even when it is a
   business question** — scope is what is most often got wrong, and it is invisible in the code.

**A question that survives the gates and has named options is asked with `AskUserQuestion`, not
in prose.** A forced trade-off, a default offered for veto, a correction between two shapes — each
is a click; written as a numbered line in a paragraph it comes back as "whatever you think", or as
a silence you have to read as agreement, which is indistinguishable from a veto nobody noticed.
Prose keeps what has no honest option list: the scope, the users, the one case, and a list to edit.
The prose carries the reasoning and the open questions, then one call carries the round's choices —
recommendation first and labelled `(Recommended)`, each option's description naming its cost, no
authored "Other". Every question — in the tool or in prose — is written in plain English at B2
level: short sentences, common words, a technical term explained once, real names and numbers
kept. **Every call comes after a brief**: one line saying what step this is and why you ask now,
then one short block per question — what the thing is in plain words, what the document does
today, what raised it, and which option you would take and why. A bare question cannot be
answered. **The question still carries its own context in short sentences**, because the brief
scrolls away: sentences of 15 words or fewer, no internal name without its plain meaning, a label
of at most five plain words, and each description saying what that option does and costs, on one
line with no line breaks. `references/interview.md` §2 has the brief, the mapping and the
four-question ceiling.

**Decide by default, and say that you guessed.** A wrong guess costs one sentence of correction —
cheaper than asking almost every time. A decision you made goes into the coverage ledger as
`assumed`, **never** as `answered` — as an answer it is indistinguishable from something they told
you, and `--continue` will never raise it again.

Every question must be about the thing being designed. An area that doesn't apply is settled as
not applicable — write down why and move on. **Never ask a question to confirm that something
doesn't apply**, and never hand someone a choice between options you could have chosen between —
gate 1 deletes that question, rather than dressing it up as a click.

**The interview ends two ways only: every coverage row is settled, or the user stops it.** There
is no question quota. After each round, play back the running model — entities, states, module cut
— rather than a paragraph, say what's covered and what isn't with the default you'd take for each
gap, and offer to generate or keep going. After every answer batch, append to
`docs/<topic>/interview-notes.md`, including its `## Coverage` ledger.

## Step 2 — research (`--explain` only)

Without the flag, research does not fire. Say so in one line and go to step 3.

With it: **read `references/research.md` now**, then dispatch the three agents it defines **in a
single message** so they run in parallel. Announce it in one line and ask nothing while waiting.
Research fires *after* round 1 — before that you don't know what to research.

If the `Agent` tool is missing (this skill running nested inside a subagent), degrade to serial
`WebSearch` and **say so** — never fake the fan-out.

When the research lands, **you talk first**: in ≤120 words, name the problem category in the
industry's own vocabulary, list the components that recurred, and say what you copy versus what
you deliberately do differently. Then ask only about the decisions where prior art disagrees,
each as two named options with the force that decides it and your recommendation. Everything the
field agrees on is a statement, not a question. Those disagreements are the tool's shape exactly:
two named options, the force that decides between them in each description, your recommendation
first.

## Step 3 — write the document

**First, the decision review, if `## Decisions` holds any `defaulted` entry** —
`references/interview.md` §13. Every default that rode through a round without an answer is put
back as a tick-list, and the ones the user picks are asked properly. Skipping it writes a Part 6
of decisions the user never saw under a heading that says they made them.

**Stop. Show the plan and wait for a yes before writing anything** — the sections under each of
the seven parts, the diagrams, the decisions you'll write up as ADRs, and anything you defaulted
rather than asked. Writing first and summarizing afterwards is not confirmation.

Under `--feature` the plan names both files: the feature doc's parts, and for the main spec each
ADR by its new number, each one it supersedes, and the sections of Parts 1, 2, 4 and 7 it changes.

If any coverage row is still `open` or `assumed`, this gate is not a yes/no. Name those rows, say
what you'd default each to, and offer the third option: **another round on them.** Otherwise the
user has to notice the hole themselves, usually after the file is written.

- **3a** — read `references/sections.md`, draft the part-and-section plan, read
  `references/html.md`, write `docs/<topic>/spec.html` **one part at a time** (`html.md` §7);
  write the contents links and the seven part ledes last, once the parts they describe exist.
- **3b** — set the status in `docs/<topic>/interview-notes.md`: `generated` only if every coverage
  row is `answered`, `repo`, `research` or `n/a`; `generated-partial` if any row is `open` or
  `assumed`. That flag is how `--continue` finds unfinished work, so set it honestly even when the
  file looks complete — a defaulted row is unfinished work no matter how good the default.

The document must carry **user stories with stable `<h3>` names** and a stated **v1 line**.
`/r:spec-design` consumes both; without them no plan can trace back to anything.

**Part 6 is assembled from the `## Decisions` log in `interview-notes.md`, never invented here.**
An ADR written at generate time has a fabricated Alternatives field — the option you would now
reject, not the one live at the time — and nothing in the finished document distinguishes the two.
A thin log makes a short Part 6, which is the honest outcome.

## Step 4 — check the output

Mechanical checks are a script's job:

```
python3 "${CLAUDE_SKILL_DIR}/scripts/check_spec.py" docs/<topic>/
```

Fix everything it reports, then re-run until clean. It catches a missing or out-of-order part, a
missing contents sidebar, a contents list that isn't linked, an anchor pointing at no `id`, more
than three driving characteristics, a characteristic that is an adjective with no number, an
entity owned by two components, an `ADR-n` referenced but never written, unversioned technology,
placeholder text, filler prose, a story with no acceptance criteria, a v1 line naming a story that
isn't defined, a claim about existing code with no `path:line`, a coverage row settled with no
evidence, a `defaulted` decision or a `proposed` ADR under a `decisions` row that claims to be
settled, and — under `--explain` — confidence tags that stopped partway or cite no source — all
invisible on a read-through, which is why they belong to a script. The notes' `scope:` picks the
shape: under `feature` it checks the feature spine, a Baseline with no `path:line`, an ADR written
in the feature doc, an `ADR-n` the main spec does not carry, and a main spec whose notes never
recorded the feature; under `baseline` it lets a thin spec go without stories, a ranking or ADRs.
Run it on the main spec's folder too after a `--feature` run.

Then six judgments a script cannot make. Be willing to delete your own work.

1. **The ledes alone.** Read the seven part ledes and nothing else. Do they describe this system
   correctly? A lede that lists its sections instead of summarising them has failed, and so has a
   part whose lede you could not write.
2. **Proportionality** — does any component, technology or section exist that no story and no
   characteristic forces? Cut it.
3. **Substance** — does any section restate its heading, or say "follow best practices"? Delete it
   rather than pad it. An empty section beats a filled one that says nothing.
4. **Altitude** — has anything drifted below the ceiling: column types, indexes, code, build
   order? Has any *reasoning* drifted upward into Parts 4, 5 or 7 that belongs in an ADR?
5. **Honesty** — is any claim about a third-party product stated more strongly than what you read?
   Does any ADR list an alternative that was never on the table?
6. **Domain** — would a developer new to this industry understand *why* the model is what it is?

## `--continue` — finish an unfinished document

`/r:spec-brainstorm --continue` picks up where a previous run left off. With a path or topic slug,
use it. Without one, glob `docs/*/interview-notes.md`; if several exist, ask which. If none exists,
say so and start fresh rather than pretending to resume.

Three situations, the last two the common ones:

- **`status: interviewing`** — the run was interrupted. Carry on from the first uncovered row.
- **`status: generated-partial`** — the file exists, but the ledger has rows marked `open` or
  `assumed`.
- **`status: generated`** — the previous run believed it was done. Treat the status as a claim to
  check: the user invoked `--continue` on it, so something made them think it wasn't finished —
  find what.

**On `--continue` you ask. That is the entire point of the mode.** "Decide by default" is for a
first pass; resuming and then quietly deciding everything yourself makes `--continue` worthless.

### Audit the ledger before you ask anything

Read the whole notes file first, then **do not take the ledger at face value.** A row an earlier
run marked `answered` may have been decided rather than asked.

For every settled row, look for its evidence — a logged answer under `## Answers`, a `path:line` or
URL citation, or a written `n/a` reason. A row with none was inferred. Downgrade it to `assumed`,
put it in the gap list, and **say which rows you downgraded**:

> "The ledger says integrations is answered, but nothing under Answers records that question being
> asked — the document names SAP and a bank SFTP drop, and that looks inferred rather than told.
> I'm putting the row back on the list."

**Audit `## Decisions` the same way.** An entry with no settled marker whose own wording says the
user never answered — "accepted without objection", "no objection", "let stand", "not discussed",
"silence" — is `defaulted`. So is one marked `accepted` whose Answers trail shows no reply. Mark
them, say how many you found, and name the costliest few:

> "Of 27 logged decisions, 14 were accepted without an answer — including one deployable, async
> matching and who owns `MatchResult`. They go into the decision review with the rest."

The gap list is therefore: every `open` row · every `assumed` row · every row you just downgraded ·
every `Assumed — not confirmed` line · every open question the user could answer in one sentence ·
every `defaulted` decision, which goes through the decision review (`references/interview.md` §13)
rather than a question each.
Ask about all of them. Batch them, but ask them — and an `assumed` row is a default offered for
veto, which is a click, so it goes through `AskUserQuestion` with the assumption as the
recommended option. A sweep of them is the one place `multiSelect` is right: the rows are
independent, and objecting to two of seven is one answer, not two.

### Audit the shape too — a document can be complete and the wrong shape

A ledger missing `arch-characteristics`, `style-and-topology` or `decisions` is a document written
before those parts existed. Its rows are not `open` — they were never rows. `check_spec.py` reports
this as *"coverage rows never recorded"*: the signal that this resume is a restructure as well as
a top-up. Say so in the same breath as the ledger audit, and say what it costs:

> "Three of the ledger's rows predate the current shape — characteristics, style and decisions were
> never asked. The document is also in the old nine-section layout. Most of that is a reorder I can
> do from the file, but three things need you: which of your five numbered goals are the two or
> three everything gets traded against, which entities each package writes, and what was actually
> on the table for the decisions the document explains but never names an alternative for."

**Most of a restructure is free, and saying which part isn't is the whole job.** Per
`sections.md` §1: Parts 1, 2 and 7 are a reorder of existing prose; Part 3 is usually an
*extraction* — a goals table with real numbers is a characteristics table never called one; Parts
4 and 5 are a split of whatever the old document called modules: what each owns goes up, topology
and how they talk go down. Genuinely missing: the ranking (which three are driving), the
not-optimising-for list, and Part 6.

### Never manufacture Part 6 from a document that has no Decisions log

A document written before the log existed records its reasoning as prose — a non-goal's "revisit
when", a paragraph explaining where a line falls, a risk with an accepted trade. That gives Context
and Consequences honestly, and almost never **Alternatives**, because the option live at the time
was never written down. So an ADR is written here only when the alternative is *on the record* —
named in the document, or recoverable from a logged answer under `## Answers`. For every other
decision, do one of two things and never a third:

1. **Ask.** List them in one batch — "these five look like real decisions; what else was on the
   table for each?" — and write the answers into `## Decisions` as they land, so the log exists
   from now on.
2. **Name them as defaults.** Part 6 carries the ADRs that are real, then a short list: *"these
   were defaults nobody discussed"*.

**Inventing the alternative is the one thing that is not allowed.** It would be the option *you*
would now reject, not the one ever considered, and nothing in the finished file distinguishes the
two — so it devalues every genuine ADR beside it.

Four rules make resuming safe:

1. **Never re-ask a row with evidence behind it.** Quote their earlier answer when you build on it.
   Silence is not evidence: a decision logged as accepted with no answer behind it is `defaulted`,
   and offering it back is not re-asking.
2. **Defaulted assumptions are fair game.** Offer every `assumed` row back as a question — that's
   most of the value of continuing.
3. **Open questions get re-triaged.** Anything the user can answer in one line is a question.
4. **Story names are frozen.** A renamed story silently breaks every `Implements:` line in a plan
   `/r:spec-design` may already have built. New stories append. This binds hardest during a
   restructure: moving stories into Part 1 is not a licence to retitle them.

### After each batch, re-derive the gaps — then offer three choices

Answers open ground — a decision about how the thing installs raises where its binaries come from
— so work out the *new* gap list before proposing any edit.

Then say what's settled, what isn't, and what you'd default the rest to:

> "Settled this round: who runs it — the same nine engineers, no platform team — and that a failed
> match has to be visible in the app rather than dropped. Still unexplored: which external systems
> it talks to, since the SAP and SFTP lines were inferred (I'd keep both and mark them assumed);
> and retention, currently 12 months on my guess. Keep going on those two, apply what we have and
> file them as assumptions, or stop here?"

**Never offer to apply while the gap list still has something on it.** A user who sees only
"Apply?" has to notice the missing topic themselves.

Stop when the gap list is empty, when the user stops you, or when a round produces no new answers
*and* no new gaps.

### Confirm before you touch the file

When the gaps are closed, say what you intend to change, name anything still unanswered, and wait
for a yes:

> "Six answers change four sections: Technologies (two versions pinned), Modules (Settlement now
> async), the v1 line (two stories deferred), and Risks (one accepted). Story names unchanged.
> Nothing left open. Apply?"

A decision the review changed is named at this gate by ADR number, with the Parts 4, 5 and 7
sections it reaches. A kept one flips its ADR from `proposed` to `accepted`; a reversed one gets a
new ADR, and the old one is marked `superseded by ADR-n` and stays.

On yes, **update in place** — rewrite only the sections those answers touch, refresh the coverage
ledger with its verdicts, and set the status. Never regenerate from scratch, never mint a second
folder, never rewrite a section no new answer affected.

**A restructure touches every section, and it is still not a regeneration.** Prose that is only
moving is moved, not rewritten: same sentences, numbers and story names under a new part. What is
rewritten is what the new shape changes — a goals table becoming a characteristics table with a
ranking, a modules section splitting in two, the sidebar, the ids, the seven ledes and Part 6. Say
which is which at the gate, because they carry different risk:

> "Restructuring into the seven parts. Moving unchanged: problem, non-goals, all 16 stories, the
> domain model, key flows, the keymap, risks. Rewriting: Goals becomes Part 3 with startup and
> repaint as the two driving rows and the other three demoted to supporting; Modules and structure
> splits into Parts 4 and 5; Part 6 gets 4 ADRs from your answers plus 3 choices listed as defaults
> nobody discussed. New: the sidebar, the glance card, the part ledes. Story names unchanged.
> Apply?"

Then re-run `check_spec.py` before showing it: a restructure moves the whole file at once, so it is
the run most likely to leave a dead anchor or a part with no lede.

## `--change` — apply a requirement change

`/r:spec-brainstorm --change [<path or slug>] "<what changed>"`. A spec must already exist. With no
path, glob `docs/*/spec.html` and ask which if there are several; with none, say so and offer a
normal run — there is nothing to change.

This is not `--continue`. `--continue` finishes a document; `--change` moves one that was finished,
and the code may already hold the old answer. Everything below exists because of that second half.

### Map the change before you ask anything

Read the spec, `interview-notes.md` and the `todo.md` beside them. Name the stories and ADRs the
change touches, each with an effect: **changed** (same story, new behaviour), **retired** (the
business dropped it), **added** (new), or an ADR **superseded**. Then ask the plan what is built:

```bash
python3 "${CLAUDE_PLUGIN_ROOT}/skills/spec-design/scripts/change_impact.py" \
  docs/<topic>/todo.md --stories "<story>" "<story>"
```

It prints JSON: each story's leaves with their state — `built`, `partly` or `unbuilt` — the
unmerged `phase-*` branches, and `stops`. Show it as a table before the first question:

| Story / ADR | Effect | Leaves | State |
|---|---|---|---|
| Approve an invoice | changed | Phase 3 | built |
| Self-approve small invoices | retired | Phase 5 | built |
| ADR-4 | superseded | — | — |

**A stop ends the run here, before any question.** A stop is a leaf of a touched story that is
partly built, or a `phase-*` branch nobody merged. Both mean the plan on disk is not the whole
truth: half a leaf's work landed and half did not, or a phase finished on a branch the base never
saw. A change planned over either reworks code that is not where the plan says. Name each stop
with its fix — finish the phase (`/r:plan-run --from N`, or `--land` for a finished branch) or
abandon it (delete the branch, un-tick the items and revert their code) — and run `--change` again
after. Record the run with `stopped: true`.

The script decides `built` / `partly` / `unbuilt`, never a read of the checkboxes. A leaf with one
tick among five open items reads like "not started" at a glance, and that is the leaf a change
does the most damage to.

### Interview only what the change touches

Use the `--continue` mechanics — audit the ledger, re-derive the gaps, offer the three choices —
but only over the rows and decisions the change reaches. The rest of the document was settled
before the change and nothing about the change unsettles it; re-asking it spends the user's
attention on what did not move.

The brief before each call (`references/interview.md` §2) opens with the change itself: what moved
in the business, which stories it reaches, and which built phases hold the old answer. Then one
block per question, as usual. Without that line, a question about one column of a built phase
reads as coming from nowhere.

A question only the business can answer, and that the user cannot answer now, goes to
`## Open questions` with `Owner:` and `Blocks:`, never to a default. `/r:spec-design` turns it
into a `## Resolve first` entry on the rework leaf, so `/r:plan-run` stops before building on a
guess.

### Confirm, then write

The gate names the sections that will change, plus every story and ADR effect:

> "This change touches three stories and one decision. Approve an invoice — changed: finance
> approves, the author cannot (Part 1, Part 4 Approvals row). Self-approve small invoices —
> retired. Escalate a rejected invoice — added, after the v1 line. ADR-4 superseded by ADR-9.
> Built work this reaches: Phase 3 and Phase 5; `/r:spec-design` will plan their rework. Apply?"

On yes, update in place, as `--continue` does:

- **A changed story keeps its `<h3>` name**, and only its body is rewritten. Built leaves cite
  that name; a new name orphans them.
- **A retired story stays where it is**, as `<h3 class="retired">`, followed by one line:
  `Retired <yyyy-mm-dd> — <reason>`. It needs no Given/When/Then and it leaves the v1 line.
  Deleting it breaks every built leaf that cites it, and the record of why it existed goes with
  it.
- **An added story appends**, the same as on `--continue`.
- **A reversed decision gets a new ADR**, and the old one is marked `superseded by ADR-n` and
  stays.

Then append the change record to `interview-notes.md` (`references/interview.md` §10 owns the
format):

```
## Changes
### 2026-10-12 — Finance approves invoices
- Why: <the business reason, in the user's words>
- Stories: changed "Approve an invoice"; retired "Self-approve small invoices"; added "Escalate a rejected invoice"
- ADRs: ADR-9 supersedes ADR-4
- Built when recorded: "Approve an invoice" — Phase 3 (built); "Self-approve small invoices" — Phase 5 (built)
```

The heading line is the change's handle, and `/r:spec-design` writes it into the plan once the
plan absorbs it. An entry the plan does not list is pending — so write one entry per change, and
never edit an entry the plan already lists: change the business again, and that is a new entry.

Run `check_spec.py`. It checks that every name in the record resolves, in the state the record
says.

### Hand off to the plan

Step 5 runs as usual, and it names the rework: which built leaves the change reaches and what
`/r:spec-design` will add for each — a rework leaf for a changed story, a removal leaf for a
retired one. Re-running the same `/r:spec-design` command plans them, with every built phase
frozen.

## Step 5 — hand off

Summarize the folder, the mode used, the sections and diagrams included, every row you settled as
`assumed` rather than asked, and anything left in Open questions. Then give the next command:

```
/r:spec-design docs/<topic>/spec.html
```

which turns the document into a phased plan beside it. After `--feature` the command names the
feature doc, `/r:spec-design docs/<feature>/spec.html`: the plan sits beside the feature, and
spec-design reads the decisions from the main spec its notes name. Offer to refine any section or diagram first
— cheaper now than after the plan is built on it. When a `todo.md` already sits beside the spec and
this run reversed a decision, say that the plan was built on the old answer and that re-running the
same command rewrites it with every built phase frozen. After `--change`, name the built leaves
the change reaches, from the record.

## Step 6 — record the run

One line into the pack-wide store — counts only, never a topic, a section title or a question the
user answered. **Record even when the user says no at the gate**, with `wrote: false`: a declined
document is the most informative row this skill can write, and dropping it leaves a store in which
every spec was one somebody wanted.

```bash
python3 "${CLAUDE_PLUGIN_ROOT}/lib/record-run.py" <<'STATS_JSON'
{"skill":"r:spec-brainstorm","mode":"full","rounds":0,"questionsAsked":0,
 "rowsAsked":0,"rowsAssumed":0,"openQuestions":0,"sections":0,"diagrams":0,
 "adrs":0,"adrsFromLog":0,"decisionsDefaulted":0,"decisionsReviewed":0,"decisionsChanged":0,
 "drivingCharacteristics":0,"restructured":false,
 "storiesChanged":0,"storiesRetired":0,"storiesAdded":0,"adrsSuperseded":0,
 "builtLeavesTouched":0,"stopped":false,"baselineCreated":false,"adrsToMain":0,
 "researchRan":"skipped","checkerProblems":0,"rowsFromPrototype":0,"wrote":false,"blockedReason":null}
STATS_JSON
```

`restructured` is `true` when the resume re-shaped an old-layout document rather than topping up a
current one. Both are `mode: continue` but not the same unit of work — one rewrites a file and
interviews for a ranking and alternatives, the other settles two rows — so averaging their
`rounds` and `questionsAsked` describes neither.

`mode` is `full` | `explain` | `feature` | `continue` | `change` | `prototype`; it keeps the other numbers
comparable, since an `--explain` run researches and a `--feature` run reads a codebase, so their
question counts answer different questions.

**The change fields are filled on `mode: change` and zero elsewhere.** `builtLeavesTouched` counts
the built leaves the change reaches — the rework this run hands to `/r:spec-design`, and the
number that says whether changes arrive before the build or after it. `stopped: true` is a run
that ended at a stop, with `wrote: false` and no `blockedReason`: the skill ran, the plan was
not in a state a change can be planned over.

**`rowsFromPrototype` is filled on `mode: prototype` and zero elsewhere** — the ledger rows the
prototype settled as `answered`. Read beside `rowsAsked`: it is what the prototype saved the
interview, and a value near zero means the prototypes are arriving too thin to be worth the step.
A run the gate stopped is `stopped: true`, `wrote: false`.

**The feature fields are filled on `mode: feature` and zero elsewhere.** `adrsToMain` counts the
ADRs this run wrote into the main spec — most features should need none, so a high average means
the fit check is being skipped and features are re-deciding the architecture. `baselineCreated` is
a first feature in a repo with no main spec.

**`rowsAsked` against `rowsAssumed` is the bar this skill is tuned on.** All-asked means the
interview offloads decisions the skill should make; all-assumed means it guesses at things one
question would have settled, and the guesses reach the plan and then the code.

**`adrs` against `adrsFromLog` is the honesty check on Part 6.** `adrs` is how many the document
carries; `adrsFromLog` how many trace to a line written in `## Decisions` during the interview.
Equal is the design working; `adrs` well above `adrsFromLog` means Part 6 is reconstructed at
write time, which the finished file cannot show.

**`decisionsDefaulted` is how many decisions went into the review, `decisionsReviewed` how many the
user picked to decide, `decisionsChanged` how many of those came out different.** It is the check on
the review itself: `adrs` far above `decisionsDefaulted` plus the questions asked means proposals
are being logged as choices again, and `decisionsChanged` near zero across many runs means the
defaults are good enough that the review is only a formality — worth knowing either way.
`decisionsDefaulted` counts what was left `defaulted` after the review, so it is the number that
stays unchosen in the document.

**`drivingCharacteristics` should be 2 or 3.** One means round 5 produced a single number and
nothing was traded; more than three means the forced trade-off was asked and not enforced, and
every decision below Part 3 can point at whichever characteristic suits it.

**`checkerProblems` is what `check_spec.py` reported on the first run**, before fixing. Consistently
zero means Step 4 is not earning its place; consistently high means this skill writes documents it
already knows how to reject.

**`wrote: false` with no `blockedReason` is a decline; with one it is a blockage.** They need
opposite fixes — a declined document means the proposal was wrong, a blocked one means the skill
could not run.

The script always exits `0` — a lost row is a lost row, never a failed run, and it must never change
what was written. Never retry it.

## Never do this

- Never reference a path outside this skill's directory except through `${CLAUDE_PLUGIN_ROOT}`.
- Never create or change `spec.html` before the user has said yes to what you're about to write.
  `interview-notes.md` is the working transcript and is written as you go.
- Never ask how big or how serious the project is. Read it from the answers and say how you read it.
- Never offer "apply?" or "write it?" as the only choice while a coverage row is still `open` or
  `assumed` — offer another round on those topics too, and say what you'd default them to.
- Never record a decision you made as `answered`. It becomes invisible to `--continue`, the one
  mechanism that would have caught it.
- Never read `status: generated` as proof there is nothing left to continue, and never read a
  complete-looking document as proof it is in the current shape.
- Never write an ADR for a decision whose alternative was never recorded. Ask for it, or list the
  choice as a default nobody discussed.
- Never rewrite prose during a restructure that is only moving. Moving a section is not a licence
  to reword it, and least of all to retitle a story.
- Never ask a settled choice in prose. If you can name its two to four options, it goes through
  `AskUserQuestion` — a numbered line in a paragraph is answered with "whatever you think".
- Never ask what you could decide yourself and record as an assumption.
- Never log a proposal nobody answered as accepted. It is `defaulted`, its ADR is `proposed`, and
  the decision review puts it back in front of the user before anything is written.
- Never ask what a grep, a read or a fetch could answer. State what you found.
- Never accept an adjective as a requirement. Reflect it back as a number or a rule.
- Never state a price, quota, limit or version you did not read this session.
- Never introduce a component, service or technology no story and no characteristic forces.
- Never drop one of the seven parts — of the app shape, or of the feature shape under `--feature`.
  Shorten it to three sentences; a missing part reads exactly like a question nobody asked.
- Never write an ADR into a feature doc, and never restate the main spec's characteristics, style
  or stack there. Decisions live in the main spec; the feature doc links to them.
- Never let a characteristic through as an adjective, and never carry more than three as driving.
- Never write an ADR at generate time that was not logged during the interview, and never write
  one whose only alternative you invented to fill the field.
- Never argue a decision inline in Parts 4, 5 or 7 — state the outcome and point at its ADR.
- Never emit FR-, NFR-, BR-, R- or OQ- style requirement ids. `ADR-<n>` is the only id scheme
  here; story handles are their `<h3>` names.
- Never write schema columns, indexes, code or build phases — that is below this document's ceiling.
- Never write a `todo.md` here — that's `/r:spec-design`.
- Never delete a story a plan may cite. Retire it as `<h3 class="retired">`; a deleted name
  orphans every built leaf that implements it.
- Never write a change while a stop stands — a partly built leaf of a touched story, or an unmerged
  `phase-*` branch. The plan is not the whole truth until it is resolved.
- Never edit a `## Changes` entry the plan already lists. A second change is a second entry.
- Never object twice to the same decision.
- Never claim research ran when it didn't, and never run it without `--explain`.
