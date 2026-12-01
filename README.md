# r — a personal Claude Code skill pack

Twenty-seven engineering skills and the eight agents they dispatch, in one repository,
loaded as a skills-directory plugin named `r`. Every skill is reachable as
`/r:<name>`.

> **This installs at personal scope, which has no trust gate at all.** A skill is
> arbitrary instructions to an agent with tool access, and this pack additionally
> ships executable Python, shell and JavaScript. That is the right trade-off for
> the author's own machine and the wrong one for anybody else. Read what you are
> installing.

## Install

```sh
git clone <this repo> ~/projects/skill-pack && cd ~/projects/skill-pack
./install.sh            # --dry-run to see the commands, --no-deps to skip provisioning
                        # --keep-originals to keep the old flat-named skills installed
```

`install.sh` copies the pack into `~/.claude/skills/r`, provisions the mandatory
prerequisites, removes the global hook registration that points at the retired flat-name `guard-workflow.py` path from
`settings.json` (the pack wires its own from `hooks/hooks.json`), and retires the
flat-named originals of the skills it carries — an original left behind is a twin
that answers to the old name with the old behaviour. `--keep-originals` leaves
them. Then **restart the session** — skills-directory plugins are discovered at
session start, never mid-session. An install that appears to have done nothing is
almost always a session that was not restarted.

Verify in two steps, in this order:

```sh
claude --plugin-dir "$PWD"    # proves the manifest, namespace and layout, installs nothing
/plugin                       # after installing: must list  r@skills-dir
```

Either check alone is ambiguous — a malformed manifest and a pack that was never
copied both present as a namespace that simply is not there.

To uninstall: `rm -rf ~/.claude/skills/r`. The clone survives, so it is never a
data loss. Prerequisites are not removed; they are ordinary tools that may
predate the pack.

### It copies, it does not symlink

**This repository and the installed pack are two separate copies.** Edit here,
then re-run `./install.sh` to publish. A `SKILL.md` edit is live in the current
session once copied; anything else — `agents/`, `hooks/`, `.mcp.json` — needs one
`/reload-plugins`.

A plain directory holding `.claude-plugin/plugin.json` is the documented
skills-directory case. Whether plugin discovery follows a *symlinked* entry is
documented neither way, and it fails identically to a malformed manifest, so the
pack does not rely on it.

## The twenty-seven skills

| command | does |
|---|---|
| `/r:task-run` | one unit of work end to end — plan, implement test-first, review, PR |
| `/r:task-review` | the review pipeline over the current diff; never fires on its own |
| `/r:task-quick` | a small change in one thread — implement, real Codex review, verify each finding, fix what holds |
| `/r:issues-draft` | a free-text message → a verified `issues-<slug>.md` backlog + a reply |
| `/r:issues-fix` | triage, group and fix a backlog — GitHub issues or a markdown list |
| `/r:code-bugs` | hunt real defects, plus drift between the changes and the docs |
| `/r:code-quality` | readability and idiom review; reports, never edits |
| `/r:code-scan` | PMD + SpotBugs + Semgrep as local CLIs, then triage and fix |
| `/r:code-adversarial` | the real Codex review, never an imitation of it |
| `/r:code-refactor` | restructure behind a behaviour-locking test |
| `/r:diff-explain` | a diff → one HTML page drawing the shape of the change with `show-me`, plus what a reviewer should read closely |
| `/r:product-prototype` | idea → a clickable prototype of the whole product: node map of screens, role switcher, flows, comment pins; `--feature` draws one change against the existing app; frozen, it is the context for `/r:spec-brainstorm` |
| `/r:spec-brainstorm` | idea → one `spec.html`: domain model, user stories, modules, stack, API |
| `/r:spec-design` | docs → `todo.md` + `tech-design.md`: milestones, contracts, leaves and a dependency graph; rewrites a plan that already exists rather than overwriting it |
| `/r:plan-run` | build a whole `todo.md` phase by phase; non-overlapping phases can run in parallel sessions |
| `/r:plan-simplify` | review a plan for over-engineering and simplify it without losing a requirement; reuses existing code, adds Simplify phases for over-built landed code |
| `/r:plan-report` | one finished milestone → a self-contained HTML report: design as built, SVG diagrams, cited snippets |
| `/r:plan-unblock` | settle a plan's `## Resolve first` blockers — probe what the repo answers, ask a person the rest |
| `/r:hexagonal-architecture` | Hexagonal Lite boundaries: what lives in core, what a module may import |
| `/r:tests-write` | JVM test conventions; loads proactively on Java/Kotlin work |
| `/r:test-app-create` | scaffold a project-local `/test-app` for the detected stack |
| `/r:ui-prototype` | three candidate `DESIGN.md` identities on one page, any layout against any palette; the pick lands at the repo root |
| `/r:page-serve` | one local page on http — this machine only, or the whole LAN with `--lan` |
| `/r:git-commit` | group the working tree into logical Conventional Commits |
| `/r:claudemd-compact` | compact and de-stale a CLAUDE.md hierarchy |
| `/r:claudemd-patch` | insert the standard rule blocks and the test-writing hook |
| `/r:reuse-index` | mine the plan corpus into one doc naming the canonical example of each pattern |
| `/r:pack-maintain` | take the maintainer post for this pack: ground a peer's defect report, reply with a workaround, file major ones under `issues/` and notify |
| `/r:pack-compact` | restructure the pack's own prose against its frozen behaviour register — same behaviour, fewer seams |

Names are domain-first (`<domain>-<action>`, at most three kebab segments) so the
alphabetically sorted `/` menu groups the families: `claudemd-*`, `code-*`,
`issues-*`, `spec-*`, `task-*`. `hexagonal-architecture` is the one exception — it
is a rulebook rather than an action, and "hexagonal" is the word someone reaches for.

`task-run`, `task-quick`, `issues-fix`, `plan-run`, `spec-design`, `ui-prototype`,
`product-prototype`, `page-serve`, `pack-maintain` and `diff-explain` carry `disable-model-invocation: true` — each says
in its own text that it must never fire on its own, and the frontmatter enforces
that rather than trusting the prose. Each mutates the repo or a plan on a scale
nobody wants arrived at by inference — or, in `page-serve`'s case, opens a socket
that `--lan` makes reachable from every device on the network, which is the same
thing nobody wants inferred. `diff-explain` changes nothing and is flagged by choice: a
review page is asked for when someone sits down to review, not inferred from talk about a diff.
They stay invocable by name; they just will not
auto-load, and their descriptions are not in context at all, which is why none of
the nine counts against the 16,000-character listing budget below.

`task-review` says the same thing but carries no flag, on purpose. The flag is
all-or-nothing: it blocks the Skill tool outright, so it cannot tell "the model
auto-loaded this" from "the model was told to run this" — and `task-run`'s Step 5
is *required* to invoke `/r:task-review`. With the flag on, that step could not
reach it and the mandatory review would be something the user has to type. For
that one skill the no-auto-fire rule is carried by its description and its
non-negotiables instead. `plan-report` and `plan-unblock` are the
second and third such cases, for the same reason: `/r:plan-run` invokes one at
each milestone boundary and offers the other at its Step 1 gate, so a flag would
block those along with the auto-load it was meant to stop.

The eight agents in `agents/` are what the review fan-out dispatches to — four
bug hunters, two build runners, and two stack-specific implementers.

## Prerequisites

`./check-prereqs.sh` reports all of them and exits non-zero only if a **mandatory**
one is missing. The skills also check themselves at the point of use, which is
better — those checks can say which coverage was lost. This one answers the
question they cannot answer between them: will the pack work here at all?

**Mandatory** — the pipeline cannot run honestly without them. `task-review`
calls `code-scan` on every tier and treats it as required, and verification of a
**web** UI goes through `agent-browser`.

| tool | for | install |
|---|---|---|
| `pmd`, `spotbugs`, `semgrep` | `code-scan` | `brew install pmd spotbugs semgrep` |
| `agent-browser` | web UI verification | `npm i -g agent-browser && agent-browser install` |
| `node`, `python3` | workflow scripts, analyzers | — |

**Optional** — absent, what is lost is **named** and the run continues. None of them is ever
satisfied by a model-written substitute: a skipped step reported as a review is worse than
no review at all.

| tool | for | absent |
|---|---|---|
| `gh` (authenticated) | `task-run` issue sources and PRs; `issues-fix` against GitHub | GitHub stops being one of the sources |
| `codex` plugin | `code-adversarial`, and the **default fixer** in `task-review` (see below) | the review step is recorded as **skipped** and named; the fixers fall back to Claude and say so |
| `tmux` | driving a **terminal** app in a real pty — `test-app-create`'s TUI track and `task-review` Step 8 on a `tui` surface | the TUI checks are recorded as **not run** and named, and that track is reported blocked rather than clean; web and command-line projects are unaffected |
| `frontend-design` skill (Anthropic's `frontend-design` plugin) | the design rubric `task-run`'s UI phase designs against, and `product-prototype` loads before drawing any screen | `product-prototype` names the skip and draws on its neutral base styles |
| `show-me` skill | `diff-explain` draws every view with it — `npx skills add humanlayer/skills --skill show-me` | `diff-explain` stops and names it; nothing else uses it |
| `herdr` | `--herdr` on `plan-run` and `issues-fix` — a worktree and a watchable session per unit, however many run at once | the flag stops and names it; both skills run their serial path and lose no coverage, only wall-clock |

`--herdr` also needs the repo to have been **trusted in Claude Code** at least once. Workspace trust
is per path and a worktree is a new path, so each unit's session would otherwise open on the trust
dialog and never read its prompt. The fan-out copies the repo's own trust decision onto the worktrees
it creates and refuses when there is none to copy — it inherits a judgement, never invents one.

`install.sh` provisions only the mandatory tools, so it does **not** install `tmux` — the same
rule that leaves `gh` and the codex plugin alone. Most projects have no terminal UI, a surprise
`brew install` for a track that will never run is worse than a named absence, and tmux leaves a
server process behind, which is a thing a user opts into rather than something an installer
decides. The CLI half of that track needs no terminal at all: argv, exit codes, stdout/stderr
separation, piping and signals are plain shell.

`--herdr` is the one optional tool whose absence is a **stop** rather than a named skip, and only
because it is never reached by accident: the flag has to be typed. Everywhere else a missing tool
costs coverage, so continuing and naming the gap is the honest move; here it costs only wall-clock,
and quietly running serially would hand back something other than what was asked for. The serial
run is then offered as the user's choice.

The pack runs end to end **without GitHub**. `task-run` takes a todo phase, a list item or
free text as its source and finishes by merging the feature branch instead of opening a PR;
`issues-fix` reads the list file at the repo root. Only issue sources, `gh pr create` and
closing issues on merge need `gh`, and each says so rather than improvising — which is why
it is not mandatory: a machine without it loses one source, not the pipeline.

The `codex` plugin comes from the `openai-codex` marketplace:

```
/plugin marketplace add openai-codex
/plugin install codex@openai-codex
```

A skills-directory plugin has no way to declare a dependency on another plugin,
which is why this is a README section and a runtime check rather than metadata.

Known-good versions, read 2026-07-30 — recorded as tested-against, not as minimum
floors, because no lower bound was tested: `pmd` 7.26.0 · `spotbugs` 4.10.2 ·
`semgrep` 1.168.0 · `gh` 2.96.0 · `codex-cli` 0.146.0 · `node` v26.4.0 ·
`agent-browser` 0.26.0 · `tmux` 3.7b · `herdr` 0.9.0 · Claude Code 2.1.220.

## Configuring it

Two files, read in this order, each key resolved independently:

| file | what it is |
|---|---|
| `<project>/.config/skill-pack.yaml` | your edit point — per project, outside anything the installer touches |
| `~/.claude/skills/r/.config/defaults.yaml` | the shipped defaults; **`./install.sh` rewrites this on every run**, so edit the project file instead |

Naming one key inherits the rest, so a project that only wants a different depth writes only that:

```yaml
steps:
  implement:
    provider: claude      # claude | codex
    model: opus           # codex: passed to the CLI; claude: fable|opus|sonnet|haiku
    effort: high          # low | medium | high | xhigh | max
    wrapperModel: haiku   # codex only — the Claude subagent that DRIVES the CLI
    wrapperEffort: medium #   (not the writer; see below)
  fix:                    # the three fixers in /r:task-review — same five keys
    provider: codex
    model: gpt-5.6-sol
    effort: low
  fanout:
    maxUnits: 3           # 1..16 — units /r:plan-run and /r:issues-fix keep live under --herdr
```

Under `provider: codex` two agents run and they are tuned apart: Codex writes the code at
`model`/`effort`, and a Claude subagent at `wrapperModel`/`wrapperEffort` drives the CLI, collects a
run that outlives the ~600s Bash cap, and reads the working tree to report what landed. They fail
differently — a cheap writer writes worse code, which the review catches; a cheap wrapper halts the
run over work Codex actually finished, which nothing catches. On `provider: claude` there is no
wrapper and both keys are ignored.

The shipped `wrapperModel: haiku` is an experiment under measurement. The wrapper's failure was
never depth — it was the agent deciding a live worker PID looked stuck — and the collect is now one
blocking shell loop bounded below the ~600s cap, so that call is no longer the model's to make.
What it reports comes from `git status --porcelain`/`git diff`, not from Codex's summary.
`wrapperEffort` deliberately stays at `medium`: the tree read at the end is real work. If runs start
reporting blocked slices over a working tree that already holds the change, set it back to `sonnet`.

`fanout.maxUnits` is one setting for both skills, because both drive the same fan-out script.
Three full implement+review pipelines is already the machine's limit, so raise it as a measurement
rather than a guess; a value the reader rejects falls back to 3 and the run never goes uncapped.

`steps.fix` governs `fix-correctness`, `end-verify-fix` and `ui-fix-minor` — not the readability
refactor, which invokes `/r:code-refactor` and has nothing to hand a CLI. A fixer's brief is one
finding at one file and line, so it is never given more depth than the implementer whose code it
patches; the two rows are independent and nothing enforces that for you.

`model` and `effort` belong to the **selected provider** — under `claude` they are the subagent's
own model and reasoning effort, under `codex` they become `--model` and `--effort` on the CLI call.
The shipped defaults are `claude` / `opus` / `medium` for the implementers and
`codex` / `gpt-5.6-sol` / `low` for the fixers — Claude writes the change, Codex patches it.

Nothing here fails a run. A missing file, a malformed line, an unknown key or a value outside its
enum resolves to the built-in default and the run **logs which key was substituted and why** — a
config that quietly does nothing is worse than one that says so. `provider: codex` on a machine
with no Codex plugin falls back to Claude the same way, whole row at once, and names it.

Read it yourself with:

```sh
python3 ~/.claude/skills/r/lib/read-config.py --step implement
python3 ~/.claude/skills/r/lib/read-config.py --step fix
```

## Maintaining it

```sh
./validate.sh            # run before every push
./install.sh             # publish repo edits into ~/.claude/skills/r
```

There is no CI, so `validate.sh` is the whole gate. It checks that the manifest
parses with `name == "r"`, the skill directories are exactly the set
`tools/rename_rules.py` names and sit two levels deep, every frontmatter is valid
YAML with a `description` under the 1,536-character cap, the listing cost of the
model-invocable skills stays under 16,000, no skill name is referenced without its
`r:` prefix, no reference dangles, every bundled agent is dispatched by some skill,
every skill has an eval suite with the case kinds its flag requires, the shipped
`.config/defaults.yaml` is accepted by the reader, no absolute path points into a
skill directory, no build artefact is tracked, and no two descriptions open with
nearly the same sentence. Then it runs the two workflow test suites,
`claude plugin validate`, the guard's behaviour tests, the plan graph's (edges,
derived waves, same-wave file collisions and the concurrency preflight), the suite
beside every bundled script, the config reader's, the stats store's, and the
installer's. The whole run is a few seconds; `SKIP_INSTALL_TEST=1` drops the
slowest part.

### Layout

```
.claude-plugin/plugin.json   identity and namespace — nothing else
.config/defaults.yaml        the shipped settings; a project overrides them in its own .config/
skills/<name>/               SKILL.md, plus references/ scripts/ tests/ evals/
agents/<name>.md             the eight the skills dispatch
hooks/                       hooks.json, the workflow-immutability guard, the stats hook
lib/                         the pack-wide stats sink, reporter and config reader, shared by every skill
tools/                       build and validation scripts, not shipped
docs/skill-pack-repo/        the design write-up, not shipped
```

`install.sh` copies only `.claude-plugin/`, `.config/`, `skills/`, `agents/`,
`hooks/`, `lib/` and `check-prereqs.sh`. Everything else stays in the repo.

### Measuring the pack

`lib/record-run.py` writes into `~/.claude/skill-stats.db` (SQLite, WAL);
`lib/skill-stats.py` reads it back. Four tables, defined in `lib/schema.sql`:

| table | one row per |
|---|---|
| `runs` | invocation (`event=invoke`, from the hook) or outcome (`event=result`, from a skill) |
| `findings` | finding, with the **verdict** triage reached — `confirmed` / `dismissed` / `unresolved` |
| `items` | workflow agent: its prompt, its result, its model, tokens and wall-clock |
| `meta` | `schema_version` |

```sh
python3 lib/skill-stats.py                  # everything
python3 lib/skill-stats.py --review         # the review pipeline's per-track table alone
python3 lib/skill-stats.py --mine-items     # fill `items` from the workflow transcripts on disk
python3 lib/skill-stats.py --import-jsonl   # copy the pre-SQLite JSONL archive in, once
python3 lib/skill-stats.py --backfill       # recover past reviews from transcripts, once
```

Runs are counted from `invoke` rows only — the same run produces both shapes, and
counting both would double every number. `session_id` joins them, and points at the
transcript the run left on disk.

**`findings.verdict` is what makes a track judgeable.** A track that surfaces ten
real defects triage rejects scores exactly the same zero in `fixes by source` as a
track that finds nothing; only the rejections separate a noisy track from a quiet
one. Both pipelines and the report-only skills therefore record what they *dropped*,
not just what they kept. Descriptions are one line — the store holds titles, never
finding bodies, because the payload travels inside an agent's prompt.

**`items` is mined, not recorded.** Claude Code persists every workflow run under
`~/.claude/projects/<project>/<session>/subagents/workflows/wf_*/` — a
`journal.jsonl` of each item's return value, plus a full transcript per agent
carrying its prompt, model, effort, timestamps and token usage. `--mine-items`
reads those, so the pipelines pay nothing at run time and every run on disk is
recoverable. `prompt` and `result` are capped and `transcript_path` keeps the full
text one read away. Neither workflow could time itself in any case: `Date.now()`
is unavailable inside a `Workflow` script.

**Cost is reported per pipeline step, not per agent type.** Claude Code persists a
subagent's `agentType` but not the workflow's `label`, and one type covers many
steps — `general-purpose` alone spans the codex pass, triage, `code-scan`, the UI
deploy and the sink. So `items.label` is recovered by matching the prompt against
the literal chunks of each `agent()` dispatch in the shipped `*.workflow.js`. The
mapping is read from the scripts rather than kept in a table, so a reworded prompt
updates it with the wording, and a rename fails to an **unlabelled** row — counted
and named in the report — never a confidently wrong one. Flat pre-pack skill names
are aliased so rows recorded under them still classify; for rows recorded by a
script the pack does not ship, point `--label-source <script>` at it.

The stats hook watches three routes, because no one of them sees the others:
`PostToolUse`/`Skill` when the model invokes a skill, `PostToolUse`/`Workflow` when
a pipeline runs by its canonical `scriptPath` or workflow `name`, and
`UserPromptSubmit` when a person types `/r:<name>`. Only `r:`-prefixed names are
recorded.

`~/.claude/skill-stats.jsonl` is the pre-SQLite archive: read by `--import-jsonl`
once, never written. The import derives each `run_id` from a hash of the line it
came from, so a second import inserts nothing, and the file stays where it is —
the import is a copy, never a move.

There is **no fallback store**: a row the db rejects is lost, and the reason goes to
stderr. That is why the inserts name the one conflict they mean to ignore rather
than using `INSERT OR IGNORE`, which also swallows a `NOT NULL` violation and would
drop rows in silence.

These numbers are the pack's second instrument, next to the eval suites: they say
which skill is *used*, what it *finds*, how much of that survives judgement, and
what it cost. A skill with no rows was never **observed** — recording starts when
the hook is installed, and the report says so rather than showing a zero.

### Paths inside skills

Nothing may hard-code an install location. A skill referring to its own files
uses `${CLAUDE_SKILL_DIR}`; a skill referring to another's uses
`${CLAUDE_PLUGIN_ROOT}/skills/<name>`. The two are not interchangeable —
`${CLAUDE_SKILL_DIR}` is the skill's own subdirectory and cannot reach a sibling.

Neither placeholder is substituted inside a `*.workflow.js` that the `Workflow`
tool executes, so those receive the pack root as `args.packRoot`, passed from the
`SKILL.md` that invokes them. `validate.sh` fails if an absolute path reappears.

### The workflow guard

`hooks/guard-workflow.py` keeps the `task-review` and `task-run` pipelines
immutable: a forked copy of either cannot be run or written, whether as a
`scriptPath`, an inline script, or a `Write`/`Edit` that would create one. Its
allow-list is built at run time from `$CLAUDE_PLUGIN_ROOT`, so it travels with the
pack, and it matches only real workflow scripts — prose that merely quotes a
guarded pipeline name is left alone.

It also approves a `Workflow` call on either canonical script, so no permission
rule is needed to run them. The permission dialog must display a script before it
can approve it, and both pipelines are too large for it — past that size it offers
only "No". The approval covers the installed pack's own two files and nothing else.

`hooks/tests/guard.test.sh` covers every half: the canonical pipelines run and are
approved, forks do not run, and nothing else is approved.

### Eval suites

Every skill has `evals/evals.json` with at least one **trigger** case and one
**neighbour-exclusion** case — except the five `disable-model-invocation` skills,
which no prompt can route to and which carry a **behaviour** case instead. They
need a model, so run them deliberately — after editing any description, and before
a release — rather than on every push.

They are the only instrument the pack has for its most likely failure. The router
is a model reading prose, so a description that drifts until it stops triggering
looks exactly like a skill nobody needed. A failing neighbour-exclusion case means
that skill is mis-routing right now.

### Rollback

Fix a wrong skill here and re-run `./install.sh` — the repo is the copy to edit.
It is **not** necessarily the only copy on this machine: while a flat-named
original sits in `~/.agents/skills/`, an edit that lands there works under the old
name and is missing under the new one. `validate.sh` names any that remain on
every run; treat that line as a standing warning, not as noise. The pre-pack
versions are also archived under `~/.claude-backups/`:

```sh
tar -xzf ~/.claude-backups/claude-skills-<stamp>.tar.gz -C ~/.claude
```

That archive holds `~/.claude/skills`, `agents/` and `settings.json` from before
the pack was installed.

## Provenance

`skills/spec-brainstorm/references/html-effectiveness/` is vendored third-party
material, retrieved 2026-07-30, kept so `spec-brainstorm` works offline and its
citations stay valid. Its `LICENSE`, `CODE_OF_CONDUCT.md` and `SECURITY.md` are
preserved verbatim.

The design is written up in `docs/skill-pack-repo/` — `spec.html`,
`architecture.html`, and the interview notes behind them.

Everything else: MIT, see `LICENSE`.
