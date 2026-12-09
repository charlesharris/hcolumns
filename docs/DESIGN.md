# hcolumns — Direction & Design

**Status:** Restated charter, v2. Working agreements that can be revised.
**Date:** 2026-12-09 (replaces the 2026-06-10 shaping charter; that version is in git history)

This doc says **what hcolumns is for, how it is structured, and where it is going**. The rules
for *how* it is built live in the constitution (`.specify/memory/constitution.md`). Per-milestone
detail lives in `specs/`. Current state and the resume point live in `docs/STATUS.md`.

---

## 1. What this is: three framings, nested

1. **The mechanism: a Miller-columns kernel for exploring a property graph.** It works on the
   same data a Neo4j browser holds (nodes, typed and weighted relationships, properties), but
   renders it as ranked, relation-grouped columns you walk through. A column is *the top-k related
   nodes from the current selection, grouped by relation, ranked by a tuner, with evidence on
   every entry.* A canvas is good for territory. Columns are good for **routes**. The kernel knows
   nothing about files, git or agents: **every domain is a pack.**
2. **The application: a workbench for building with coding agents.** This is one edition: the
   filesystem, git, Ruby, beads, transcript and agent packs composed over a repo. You walk across
   all of them, watch the agent's work grow in place, and dispatch new work from the same surface.
3. **The long game: the surface of the mound.** Agent sessions are stateless, and what they learn
   evaporates. The hügel answer is to compost session output into a durable, evidenced, decaying
   substrate that primes the next session. hcolumns is where you *see* and *steer* that substrate.

The mechanism is general. The agent workbench is the edition we build toward. The mound is why it
matters. A plain filesystem viewer or a git-history explorer should be just as easy to build: a
couple of packs, no kernel changes.

## 2. Who it is for

- **Primary: one developer working with coding agents on a local repo.** Single-user,
  local-first, loopback-only.
- **Secondary: the agents themselves.** They read the same graph through `hcol json` /
  `hcol search` and the `hcol` skill.
- **Tertiary: whoever writes a pack.** Adding a domain should take a pack file, not a fork.

## 3. The problem it answers

Agent-assisted development produces **routes**: task → files → diff → test → failure → fix →
commit → the issue that asked for it. Transcripts flatten those routes into a scroll.
Dashboards flatten them into tiles. And once a session ends, the route is gone. So the questions
that matter most become expensive to answer:

- *Why is this line the way it is, and who or what made it so?*
- *What is the agent doing right now, and is it working?*
- *What did we already try, decide or rule out here?*
- *What should happen next, and can I hand it off safely?*

## 4. Goals

| # | Goal | Working when… |
|---|---|---|
| G0 | **A modular kernel.** Domains are packs; editions are lists of packs. | A filesystem-only edition is `--packs fs`, with no kernel edit, and porting the existing domains into packs changes no user-visible behaviour. |
| G1 | **Routes, not territory.** Any "why/how did this come to be" question about the repo can be answered by walking columns from where you are. | From any file line you can reach its commit, task, session turn and issue in a few hops. |
| G2 | **The mound remembers.** Activity, opinions and decisions accrete across sessions, stay findable, and can be reversed. | You can find anything by words, see an earlier state, and undo a contribution without rewriting history. |
| G3 | **The session is legible live.** The surface follows what the agent is doing (phase, goal, failures) without you driving it. | During a real session the auto-modes and ranking put the relevant thing first more often than not. |
| G4 | **Hand-off is safe by construction.** Ask, dispatch, retry and review all happen from the surface, and none of it can surprise you. | Every dispatched change shows up as a reviewable branch with an audit trail. |
| G5 | **Context is visible.** What the agent is paying for is a walkable stratum with fixes you can act on. | The advice tab's top suggestion is one you would actually dispatch. |

## 5. Non-goals (for now)

- Multi-user, remote or hosted serving. Binding beyond loopback is ruled out by the constitution.
- Being a general graph-database replacement. The substrate is minimal and in-process.
- Code packs for languages other than Ruby. The pack model makes them possible, but not yet.
- A polished TUI widget stack. The TUI is a probe, and the web client is the main surface.
- Auto-merge, auto-retry, or any token spend without an explicit human act.
- Packs shipping their own renderer code (JS or ANSI). See D4.
- VR or a 3D client. This is still the VRIDE north star, and still deferred.

## 6. Architecture: kernel, packs, editions

```
EDITION  a root + a list of packs                         (fs-viewer · git-explorer · agent-workbench)
   │       chosen with --packs (later: discovered as gems)
PACK     contributes any of:
   │       node labels · relations · sources · views · presenters · lenses · actions · commands
   │       · context policies (e.g. agent phase → preferred views)
KERNEL   Miller columns and nothing domain-specific:
           event log + fold · Graph · identity · ranking engine (tuner, lens, bias) · column/panel
           builder · cascade navigation · panel contract (JSON) · renderers with a fixed widget
           vocabulary (web main, TUI probe) · pack registry + hooks · CLI shell
```

### Decisions (settled with Charris, 2026-12-09)

- **D1: Nodes carry labels, not a single type.** Several packs can each add a label to the same
  node: `fs` says `File`, `ruby` adds `RubySource`, `naming` adds `Test`. Views, presenters and
  lenses are selected over labels, with a declared precedence, so packs combine without knowing
  about each other. (This replaces today's single `type` symbol.)
- **D2: The specification language is a Ruby DSL that compiles to plain data.**
  `HColumns.pack :name do … end` declares labels, relations (direction, inverse, family, glyph),
  views, presenters, lenses and actions as data that can be serialized. Sources and other
  behaviour are Ruby blocks. Because the schema is data, it can be exported as JSON for other
  languages or tools. A pattern-rule language waits until rules outnumber what blocks handle well.
- **D3: Edge hooks are on-expand only.** A source declares which labels it expands, and it runs
  when such a node is pulled, once per node. That's today's provider protocol, made declarative.
  Its output is ordinary observations attributed to the pack and source, so it stays ranked,
  provenanced and retractable. Reactive "on-observe" hooks are deliberately deferred. They bring
  ordering and termination questions that no use case has paid for yet.
- **D4: Packs emit semantic panels, and renderers own the drawing.** A panel is made of section
  kinds from a fixed vocabulary: list, text/code, diff, table, key-value and actions. Each
  renderer draws every kind. Actions (dispatch fix, retry, …) are declared by packs and drawn
  generically. New visual needs grow the kernel's vocabulary rather than letting packs ship
  widgets.
- **D5: Editions are chosen with `--packs`.** The built-in packs come first, plus an optional
  local edition file. Discovering third-party packs (as gems or similar) comes later through the
  same registry.

### What moves out of the kernel

The per-type tables that block G0 today get moved into packs: `ModeResolver::POLICY` (each label
declares its views), `PHASE_PREFERENCE` (agent pack context policy), the content-mode type lists,
the renderer glyph tables (relation declarations), the web client's hard-coded
Suggestion/LLMTask buttons (declared actions), and provider composition in `cli.rb` (editions).

## 7. Direction: horizons

**Milestone 1: the kernel/pack split (G0).** Introduce the registry and the DSL, labels, relation
and presenter declarations, and the section vocabulary. Port `filesystem` into a pack and ship
`--packs fs` as the proof. Then port git, naming, ruby, beads, transcript and agent, and move
the central tables out. All existing behaviour is preserved, and the spec suite stays green at
every step.

**Milestone 2: the mound remembers (G2).** Built on packs:

1. **Find by words.** A lexical index across packs (`hc-xj4`), which is also the goal's lexical
   anchor source.
2. **Retract / undo.** The `:retract` event kind (`hc-5pn`).
3. **Point-in-time views.** Fold `seq ≤ K` (see open question 3).
4. **Carry forward (stretch).** Prior sessions' work on a node becomes ranking signal.

**Next: a workbench you'd use every day (G3/G4 hardening).** `hcol init` → `serve --dispatch` holds
up for a whole real session in another repo. This includes shareable cascade URLs, the detail dock
in the web client, keeping a pinned tab on re-descend, and docs that match reality.

**Then: earn the thesis, and open the mound.** Run the columns-vs-canvas check (§8.1). Add a hugel
Pile pack. Add pack discovery (D5). Consider a neighbourhood or canvas view as the territory
counterpart.

## 8. Open questions

1. **The thesis is still unearned.** Do structure and direction beat a freeform canvas (or plain
   search) by enough to justify the constraint? This needs a small set of real route-tasks, timed.
2. **Label precedence.** When two packs both offer a view or presenter for a node, who wins?
   Options: declared priority, edition order, or the most specific label. Settle this in the
   Milestone 1 plan.
3. **Snapshots vs re-derivation.** Re-derivable strata aren't persisted, so a past snapshot means
   "the activity log at K plus the code graph as it is now," unless the git pack can fold against
   the commit that was HEAD at K.
4. **What is a "contribution" to undo?** One observation, one agent turn, or one dispatched task?
5. **The `agent` evidence kind's numbers** (0.7, about 7-day half-life) and the action-vs-claim
   split (`hc-1it`) are still judgement calls.

## 9. What changed since the June charter

- The event log moved from "slot it in when needed" to **the source of truth** (layer 9 onward).
- The live agent, persistence, a web front-end (with SSE), dispatch, the context stratum, flags
  and goals were all "out of scope" in June. All of them are built.
- **The kernel/pack split (2026-12-09).** Every domain becomes a pack. Nodes carry labels. A Ruby
  DSL compiles to plain data. Renderers own drawing.
- The web client is now the main surface. Beads replaced the planned Plan/PlanItem layer.
- spec-kit now carries milestone work. Beads holds the backlog between milestones.
