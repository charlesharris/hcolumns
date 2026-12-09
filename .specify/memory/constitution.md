<!--
Sync Impact Report
- Version change: (template) → 1.0.0 — first ratification
- Principles added: I. The Log Is Truth · II. Truth vs Opinion · III. Deterministic and Golden-Testable
  · IV. Kernel + Packs: Every Domain Is a Pack · V. The Contract Lives in the Data
  · VI. Safe Dispatch by Construction · VII. Grow Small and Slow
- Sections added: Constraints · Development Workflow · Governance
- Removed sections: none (template placeholders only)
- Templates: plan-template's "Constitution Check" reads this file at runtime; no template edits needed
- Follow-up TODOs: none (AGENTS.md updated to match the Development Workflow tracking split)
-->

# hcolumns Constitution

These are the invariants that 37 layers of building have earned. Every spec, plan and task is
checked against them. They describe how hcolumns is built, not what it builds next; for direction
and goals see `docs/DESIGN.md`.

## Core Principles

### I. The Log Is Truth

The append-only event log is the source of truth. The graph is a projection folded from it, and
columns are a rendering of the graph.

- State that cannot be re-derived (agent activity, human flags, goals, dispatch, audit) MUST be
  recorded as events on an append-only log and MUST survive a restart.
- State that can be re-derived (filesystem, git, code, beads) MUST NOT be persisted as
  observations. It re-derives on demand. Persisting it would double-fold probabilistic confidence.
- Past events are never rewritten. Undo, correction and retraction MUST be new events that
  reference earlier ones, followed by a re-fold.
- Any projection MUST be reproducible by replaying the log up to a given sequence number.

Rationale: replay, live growth, snapshots and undo all fall out of this one rule. A mutable
store that "loses track of reality" is the failure the hugel lineage already paid for.

### II. Truth vs Opinion

Confidence is derived from evidence and never hand-set.

- Every edge MUST carry provenance: the observations, their evidence kinds and their sources.
- Human and agent opinions (flags, goals, phase, lens choice) MUST act as a bias layer on
  ranking or visibility. They MUST NOT mutate edge confidence.
- Verifiable actions (an agent touched a file, a test failed) are `structure` evidence. Claims
  (an agent proposes, focuses on, asserts) use a weaker, decaying kind. The split MUST stay
  visible in the rank reason.
- Decay is first-class. A stale edge carrying false confidence is worse than no edge.

### III. Deterministic and Golden-Testable

- No wall-clock time inside the fold, the scoring or the decay. The clock is injected, and tests
  pin `FIXED_NOW`.
- Ranking MUST be a total order (score descending, then a stable tie-break), so output can be
  golden-tested.
- Every layer ships with specs, and the full suite MUST be green before a layer merges.
- Integration with external tools (git, tmux, dolt) SHOULD be tested against the real tool where
  behaviour matters. Test doubles confirm assumptions; the real tool falsifies them.

### IV. Kernel + Packs: Every Domain Is a Pack

- The kernel is Miller columns and nothing domain-specific: log, fold, graph, ranking,
  column/panel building, navigation, the panel contract, renderers, and the pack registry. Kernel
  code MUST NOT name a domain's labels, relations or views.
- Domains (filesystem, git, ruby, beads, transcript, agent, …) are packs declared with the Ruby
  DSL, which compiles to plain, serializable data. An edition is a list of packs (`--packs`).
- Nodes carry labels contributed by any pack. Behaviour is selected over labels, never by
  checking a single type.
- A source joins the graph only through an on-expand hook. It is pulled on demand, once per node,
  and its output is observations attributed to its pack and source. Reactive on-observe hooks
  are out until a use case pays for them.
- Packs emit semantic panels from the kernel's fixed section vocabulary. They MUST NOT ship
  renderer code. New visual needs grow the vocabulary.
- Cross-source identity is a shared `{scheme, key}` (for example `fs.path`) or a `SAME_AS` edge.
  Sources are never merged.
- An unavailable source MUST degrade gracefully: warn, contribute no edges, and keep everything
  else working.

### V. The Contract Lives in the Data

- The serialized Panel/Node model (`hcol json`) is the single contract. The TUI, the web client
  and agents all read it. A renderer MUST NOT hold graph logic.
- Anything a human can see in a column, an agent MUST be able to read through the CLI/JSON
  surface.
- A cap, a truncation or a degraded source MUST be reported, never silent.

### VI. Safe Dispatch by Construction

The server is a local tool, and a click must never become remote code execution.

- `hcol serve` MUST bind loopback only. There is no `--host` flag, and a spec pins this.
- Spending tokens is always a human decision. Queuing is free. Execution is opt-in
  (`--dispatch` / `hcol run`). Nothing auto-retries.
- Dispatched work runs isolated (a worktree on `hcol/<key>`), is recorded in the audit log, and
  merges back only after human review. A click never touches the working tree.
- The code and the docs MUST NOT describe a worktree as a sandbox.

### VII. Grow Small and Slow

- Each layer runs, is tested, and is committed before the next one starts.
- Zero required runtime dependencies. A dependency MUST be soft: its absence disables only the
  provider that needs it.
- Don't pay for machinery until a concrete use case wants it, and keep the seam so adding it
  later is a slot-in.
- Prefer non-destructive change: soft-deprecate, use `EVOLVED_FROM` / `SUPERSEDES`, and let
  things decay rather than deleting them.

## Constraints

- Ruby ≥ 3.0, stdlib first. The web server is raw `TCPServer`, with no Rack or Sinatra. UI gems
  stay deferred while the TUI is a probe.
- Single-user, local-first. Concurrency lives between processes (the file is the shared state).
  An in-memory log stays single-writer, so no mutex is needed until an in-process producer
  actually exists.
- The substrate stays shape-compatible with the hügel Entry/edge model, so that a hugel Pile can
  become one provider. hcolumns MUST run standalone.

## Development Workflow

- **Milestones** go through spec-kit: `/speckit-specify` → `/speckit-clarify` → `/speckit-plan`
  → `/speckit-tasks` → `/speckit-implement`. Specs live in `specs/<NNN-name>/`. That
  milestone's `tasks.md` is the tracker for its work.
- **The backlog and work found outside an active milestone** stay in beads (`bd`, prefix `hc`).
  When a milestone is specified, the beads it absorbs are closed with a pointer to the spec.
- **Load-bearing choices are earned, not assumed.** Before building, present the trade-off with
  a concrete worked use case, then decide together. The plan's "Complexity Tracking" records
  any deviation from this constitution and why.
- Run `./exe/hcol` (the working tree) while developing. `./install.sh` refreshes the installed
  `hcol`.
- Raise context, token and efficiency costs early, while there is still a decision to make.
- `docs/STATUS.md` is the resume point: what's built, what's next, sharp edges. Rationale
  belongs in specs, plans and memory, not in STATUS.

## Governance

This constitution overrides conflicting guidance in other docs. An amendment needs: the proposed
change, the use case that motivates it, an approved version bump, and an updated Sync Impact
Report. Versioning: MAJOR when a principle is removed or redefined, MINOR when a principle or
section is added or materially expanded, PATCH for clarifications. Every `/speckit-plan` MUST
pass its Constitution Check, or justify the deviation in Complexity Tracking.

**Version**: 1.0.0 | **Ratified**: 2026-12-08 | **Last Amended**: 2026-12-09
