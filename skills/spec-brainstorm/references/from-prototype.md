# `--from-prototype` — the prototype is the interview so far

A frozen prototype from `/r:product-prototype` holds what the person **saw and agreed to**: who uses
the product, what each role does, the screens, the journeys, the things it keeps, and what it
deliberately does not do. Asking those again wastes the work and invites a different answer than
the one they gave by clicking. What a prototype cannot show — load, the characteristics, the
integrations, the stack, how it fails — is still a question, and this mode asks only those.

## The gate

Run the prototype's own checker before reading anything else:

```bash
python3 "${CLAUDE_PLUGIN_ROOT}/skills/product-prototype/scripts/check_product.py" <dir> --level L0
```

| result | do |
|---|---|
| exit 2 — no `product.json`, or not JSON | stop: the directory is not a prototype |
| exit 1 — `ERROR` lines | stop and show them: a spec written over a broken graph describes journeys the product does not support |
| `status: draft` | stop: "freeze it in `/r:product-prototype` first". A spec from a draft cites a moving target, and freezing is the person's yes |
| exit 0, `frozen` | go on; every `GAP` line becomes an open question below |

`--level L0` on purpose: the spec needs the graph, not the fragments, and a frozen L0 map is valid
input.

## Where things go

The spec goes **beside** the prototype: `<dir>` is `docs/<topic>/prototype`, so the document is
`docs/<topic>/spec.html` and the notes `docs/<topic>/interview-notes.md`. The notes' frontmatter
gains `prototype: docs/<topic>/prototype`; Part 1 links `prototype/index.html` as the picture of the
product the requirements describe.

## Mapping

| `product.json` | spec | ledger row |
|---|---|---|
| `vision` | Part 1 problem statement | `users-and-job` |
| `vision`'s out-of-scope line, `maybe` features | Part 1 anti-scope | `anti-scope` |
| `roles[]` (+ `seesAll`, record `owner`) | actors, and the permission rules per role | `users-and-job` |
| `flows[]` | the core flow and the use cases; flow titles are the person's words, keep them | `core-flow` |
| `features[]` + `priority` | user stories; `core` is the v1 line, `later` and `maybe` sit beyond it | `stories-and-v1` |
| `entities[]` + record fields | the domain model's entities and their attributes | `domain-model` |
| `screens[]` states `error` / `denied` / `empty` | unhappy paths and failure behaviour, as far as the screens show them | `process`, `failure-behaviour` |
| `transitions[]` labels | the commands the domain must support | input to Part 2 and the API |
| `screens[]` grouped by the entity they mainly write | **input** to the component cut, never one component per screen | `boundaries` stays open |
| `openQuestions[]` + `GAP` lines | `## Open questions`, four fields each | — |

## Verdicts — `source` survives the trip

- An item with `source: answered` lands as `answered (prototype)`. Roles, features, flows and
  entities carry `source`; anything without one — screens, transitions, a field the person never
  saw named — is `assumed`, because missing provenance is never evidence that someone said it.
- An item with `source: assumed` lands in `## Assumptions (not confirmed)` and keeps its row at
  `assumed`, even though the prototype was frozen. Freezing accepts the picture, not every default
  inside it; a guess turned into an answer here becomes a requirement nobody stated, and
  `--continue` will never raise it again.
- A row the prototype only partly covers (`domain-model` has entities but no lifecycle;
  `process` has states but no point of no return) is `assumed` with what it does show as evidence,
  and goes into the first round.
- Every open question carries the four fields: the text, owner (the person, unless they name
  someone), what it blocks (the screen it hangs on), and the default if unanswered.

## The interview that remains

Play back the mapped picture first — roles, flows, the v1 line, the entities, every `assumed`
item — in one message, so a wrong mapping costs one sentence. Then run the normal funnel
(`interview.md` §3–§4) **from the first row that is not settled**, usually:

1. the partly covered rows (lifecycle, the point of no return, what happens on failure);
2. Round 5 — the architectural characteristics, as a forced trade-off;
3. Round 6 — components, style and API, with the screen grouping as the starting proposal;
4. Round 7 — stack, constraints, integrations;
5. scale and rollout where they apply.

Never re-ask a row the prototype settled as `answered`. If the person contradicts the prototype in
an answer, the answer wins, the decision goes into `## Decisions` as `corrected`, and the hand-off
says the prototype is now behind the spec — reopening it is their call.
