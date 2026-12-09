# hcolumns — Status & Handoff

**Updated:** 2026-12-08 · **Branch:** `main` (through 37 — goals bias ranking) · **Tests:** 427 examples, 0 failures · **Runtime deps:** none required (`ruby-mysql` is a *soft* dep — without it only the beads provider is off)

This is the "where we are / how to resume" doc. For the *why* see [`DESIGN.md`](DESIGN.md)
(the charter); deeper decision history lives in the project memory.

> ✅ **All work is committed, merged, and pushed** (working tree clean, 427 ex green, `main` in sync with
> `origin/main`). `main` holds through **37**: hc-4s4's runner robustness fully closed (stall detector,
> tree-reaping stop, reconcile/survive-the-shell, durable pipe-pane output, user-initiated `hcol retry`),
> **the whole UI-dispatch hop — the guiding star's last hop — CLOSED** (a click queues a Request (34a);
> with `hcol serve . --dispatch` it *runs*, worktree-isolated on `hcol/<key>`, recorded in
> `.hcolumns/audit.jsonl`, branch surfaced for review-only merge-back (34b/34c)), and the `debugging`
> phase now opens on a **failing-assertion facet** (35), and a dispatched task's work is **walkable**:
> `LLMTask` → `ON_BRANCH` its `hcol/<key>` branch → `COMMITTED` commits → diff/blame (36), and a **goal biases ranking**
> (37): `hcol goal <path|bead-id>` / `g` lifts everything within 2 hops of what you're working on. `hc-4s4` is closed.
>
> **▶ RESUME HERE (2026-12-09):** direction restated — see `docs/DESIGN.md` v2 and the constitution
> (`.specify/memory/constitution.md`). **Milestone 1 = the kernel/pack split** (every domain a pack; labels;
> Ruby DSL → plain data; on-expand hooks; fixed section vocabulary; `--packs`). Next step: `/speckit-specify`
> for Milestone 1. **Milestone 2 = "the mound remembers"** (`hc-xj4` lexical index, `hc-5pn` undo / `:retract`)
> follows, built on packs.
>
> **Where we are (the arc so far):** property graph → columns → cascade/TUI → lazy providers
> (fs/naming/git/ruby) → lenses → two-mode confidence → **event log** under the read-model →
> **live agent session** (`hcol walk session --live`, the column grows as the agent works) →
> **sessions index** + **inspector** → **dynamic interface**: per-column **mode tabs** (auto by
> node type, `Tab` to cycle, resolver-ranked), the **agent's phase** reordering modes live (the UI
> follows what the agent is *doing*), a real **diff facet**, and a **full-width detail dock** for
> hunks/breakdowns → **second front-end (web)**: the Panel/Node data serializes to JSON and a
> zero-dep HTTP server (`hcol serve`) renders the *same* walkable columns in a browser — proving the
> cross-front-end contract lives in the data, not any renderer. The terminal stops being the only probe →
> **content tabs**: a node's *contents* are now a facet beside its relations — a file's **source**, a
> commit's **diff** (`git show`, +/- colored in the browser), a run's **output** — derived views read
> from disk/git on demand, never folded into the graph. Same Mode/tab machinery, so the TUI gets them too →
> **live web** (`hcol serve session --live`): the browser watches the agent work — columns grow and the
> auto mode flips editing→testing→reviewing as the Feed releases events. Done by *request-driven polling*
> (a `/state` version the client polls; the server pumps due events per request), not threads/SSE — true
> to the single-writer model; SSE is the upgrade paired with the real async producer →
> **persistence (JSONL)**: the event log serializes one-event-per-line to disk and replays on load
> (`hcol save session f.jsonl` → `hcol walk f.jsonl`), so a session survives a restart — the hügel "the
> mound persists" step. A symbol/Time-faithful codec keeps replay-from-disk *behaviorally* identical to
> in-memory (`:phase` stays a Symbol, so phase-biasing still fires on a reload) →
> **real async producer (out-of-process log-tail)**: a *separate process* appends events to an
> append-only JSONL log in real time (`hcol produce session f.jsonl`) and a consumer *tails* it
> (`hcol walk/serve f.jsonl --live`) — the columns grow as lines land. Concurrency lives **between
> processes** (the file), so the in-memory log stays single-writer and needs **no mutex**: the log-is-truth
> reframe dissolves the thread-safety the STATUS kept promising rather than paying for it. `TailReader`
> duck-types the `Feed` (release/log/done?), so Cascade + Web::App drive it unchanged; a live log is also
> a valid snapshot (same format, `eof` marker skipped). Verified two-process: the phase advances
> editing→testing→reviewing under a tailing consumer →
> **SSE (push, lock-free)**: the file-tail web serve (`serve f.jsonl --live`) now *pushes* over
> `text/event-stream` instead of the `/state` poll. The server goes thread-per-connection (a long-lived
> `/events` stream can't share the single-threaded accept loop), and each connection projects its **own**
> tail of the shared read-only log — so concurrent connections share no mutable state and need **no lock**
> (layer 17's log-is-truth property extended to many in-process readers). Verified over real sockets: the
> stream pushes version bumps 3→…→20 then `done:true`, and `/panel` serves *concurrently* while `/events`
> is held open. The in-memory `Feed` demo (`serve session --live`) stays on `/state` polling →
> **git exploration — per-line blame (refocus)**: priority shifted back to *exploring data sources*
> (git/fs) over the live-agent arc, sharpening the **clients** and the server data behind them. A file in a
> git repo gets a **`blame` tab**: each line tagged with the commit that last touched it (vim-fugitive
> style), every line a focusable item → a **`CommitFile`** node → its **file-scoped diff**, with **ZOOM OUT**
> to the full commit (unscoped diff + history). The whole loop — open file → blame → jump to the commit
> that changed a line → diff → zoom out — walks on the existing git substrate. Both clients rendered for it
> (web: sha column · code · author-in-dock; TUI: full-width dock reads the blamed line + its commit) →
> **beads provider (the plan layer IS the beads DB)**: the project's `bd` issue database walked as columns —
> repo root → `HAS_BEADS` → index → each bead; a bead's dependency rows become typed edges (`HAS_CHILD`/
> `CHILD_OF`, `BLOCKS`/`BLOCKED_BY`, custom kinds upcased) at `structure` 1.0, its file links become
> `TOUCHES` onto real `fs.path` nodes (metadata list → `agent`, prose-scraped path → `inference`) so a walk
> descends bead → file → blame → commit. Read via a **direct MySQL-wire connection** to the dolt
> sql-server (hcolumns as an active *client*; endpoint resolved from `.beads` state, never assumed), a
> `bead` facet renders the issue body, and the repo now dogfoods its own tracking (`bd`, prefix `hc`,
> local shared server :3308) →
> **node flags (the first interaction event)**: the user's up/down/exclude/clear judgment on a node is a
> `:flag` **event** — folded beside the evidence, never into it. Flags **bias the lens score** (Charris's
> call: opinion layer only; confidence keeps reporting the untouched truth, the rank reason shows
> `⚑down (charris)`, the inspector still shows excluded edges). Keys in both clients (`+ - x u`;
> web via `/flag`), `hcol flag <path> <level>` for bulk, and the first **accreting on-disk log**:
> flags append to `.hcolumns/flags.jsonl` as they happen and replay into the next walk — a judgment
> made today shapes tomorrow's columns. Real walks are now log-backed (providers record as they expand) →
> **the bridge leaves home (`hcol init`)**: the hook + the agent skill ship *in the gem* and install into
> **any** repo (merging into whatever hooks are already there), so the live-session stratum stops being a
> feature of hcolumns' own `.claude/` and becomes one of hcolumns. `lib/hcolumns/templates/` is canonical
> and this repo runs it **in place** (settings.json points at it; the skill is a symlink) — the dogfooded
> file *is* the shipped file, no copy to drift →
> **the context stratum**: the token counts stop being abstract — a session's transcript becomes
> **cost-ranked blocks** and descending one shows **the actual tokens**. Cost is **residency**, not size
> (an early read is re-sent every turn after it lands), cache-weighted so the number is honest. Driving it
> corrected three of our own headline numbers — see 30a/30b, and the retraction in 31 →
> **the dictionary**: advice as **Suggestion nodes** on the blocks that cost most, ranked by estimated
> saving, offered as `:inference` so bad advice sinks rather than needing to be hidden. Three rules
> survive **because they were measured**; three plausible ones were deleted **because they weren't** →
> **the loop closes** (`hc-4s4`): `hcol ask`/`hcol fix` queue a **Request** (an intent — a fact, no
> state), `hcol run` puts an LLM on it, and **LLMTask** carries the execution. Outstanding is a question
> the *graph* answers — a Request with no task — so replay can't re-fire work. The default strategy drives
> a real **Claude Code in a tmux pane** you can attach to and take over; completion is the spawned agent's
> own **hook**, not a scraped pane — the thing hugel3 and gastown both lacked. **Proven live: an agent
> fixed a real bug from a queued request.**
>
> **Where the frontier is:** the agent loop is closed AND hardened (33b–33e) AND reachable from the
> browser (34a–34c); what dispatch *produces* is walkable (36) and ranking is goal-aware (37). The backlog is now fully in beads — §8's prose bullets were filed on
> 2026-12-08 (`hc-jm6` task branch node, `hc-9mi` goal ranking, `hc-5pn` undo/`:retract`, `hc-0s3`
> SourceFile gitdiff, `hc-27q` concurrent-runner race, `hc-8v4` newest-first sessions, `hc-8y2`
> phase in the index, `hc-1it` agent-evidence numbers) and `hc-4s4` closed.
>
> **Pick up next:** `bd ready`. Agreed order (Charris, 2026-12-08): ~~`hc-jm6` task branch as a graph
> node~~ (36) → ~~`hc-9mi` goal biases ranking~~ (37) →
> **`hc-xj4` lexical index** (also feeds goal anchors — 10/17 beads link no files) → **`hc-5pn` undo / `:retract`**. Charris earns architecture through
> worked use cases — see project memory.

---

## 1. What this is (one breath)

`hcolumns` ("Harris Columns", h-columns) is a Ruby playground for **semantically-directed
Miller columns**: a structured, directed way to explore a **property graph** (nodes + typed
/weighted edges + properties — the same data a Neo4j browser holds), rendered as ranked,
relation-grouped, **walkable columns** instead of a freeform canvas. "Children of a folder" is
the special case where the only relation is `CONTAINS`.

**Guiding star (VR deferred):** power a UI for building *with* an LLM coding agent — columns
explore code, proposed changes, git history, logs, etc.; the agent is a first-class event
source. Part of the hügel lineage (`~/src/hugel*`, `~/src/vride`): compost-and-grow posture,
the substrate is the product, decay is first-class.

## 2. The pipeline

```
providers append Observations         (filesystem, git, naming-rules, a human, an agent, ...)
   └─> Graph folds them into Edges     (derived confidence + maturity + provenance)
        └─> Tuner scores each edge      (re-weight, don't toggle)
             └─> ColumnBuilder groups & ranks   (by relation type; total order)
                  └─> a Renderer displays        (text column, or side-by-side cascade)
   Workspace ties graph+providers together and expands a node's neighbors LAZILY,
   only when its column is first requested (the pull / on-demand seam).
```

The column never knows what a log line or trace span *is* — only nodes + ranked edges. A new
source is just a new provider that appends observations.

## 3. Layers built (all committed on `main`)

| Commit | Layer |
|---|---|
| `9e0b9f3` | **37** — **a goal biases ranking (`hc-9mi`, the hugel-v1 "soil")**. Worked through with Charris first; **option A**: a goal is a NODE the user names, relevance is graph PROXIMITY. `:goal` is a new flag level (one human judgment on one node, so it rides the whole flag path: `flags.jsonl`, `/flag`, CLI, keys), but its bias reaches the neighbourhood: `Graph#goal_distance` is an undirected BFS (≤2 hops, materialized edges only, cached on edge count + anchors) and `Lens#goal_bias` multiplies the score 1.5/1.4/1.15 by hop — the opinion layer beside `bias(flag)`, so confidence never moves and the rank reason shows `◎goal+1`. A goal flag carries a scalar **anchor snapshot**, so a walk that never reached the bead re-materializes and expands it (`Workspace#materialize_goals`, the one place the pull model is pre-empted, only for nodes the user named). `hcol goal <path\|bead-id>`, `g` in TUI + web. Also fixed: the web flag keys fired while typing in the ask box (since 34a). Dogfooded on the real beads DB: goal `hc-48p` lifts `content_modes.rb`/`mode_resolver.rb`/`providers/git.rb`. **Finding:** 10/17 beads link NO files, so proximity alone has nothing to pull on for most of the backlog; the lexical anchor source (option B, via `hc-xj4`) is the natural next step. 7 specs. |
| `acd0616` | **36** — **a dispatched task's work is walkable (`hc-jm6`)**. The git provider recognizes an `LLMTask` and asks *git* (never the agent) what it did: `ON_BRANCH` → its `hcol/<key>` Branch (diffstat in the summary; the SAME node the repo walk reaches via `HAS_BRANCH`) and `COMMITTED` → each commit the branch added, as real `Commit` nodes, so diff/blame/history follow with no new facets. The range has an honest bottom: the branch's **fork point** from its creation reflog entry (`branch: Created from …`, trusted only when it says so), falling back to merge-base — NOT merge-base first, which collapses to the tip once the branch is merged and would erase the task's work from its own node. `gitdiff` now applies to an `hcol/` Branch as the WHOLE range (`fork..tip`), and `Branch` leads with it; ordinary branches don't get it (no honest fork point). The serve's refresh probe now watches `hcol/*` reflogs, since a worktree commit never touches the main `logs/HEAD`. 9 specs over a real repo + worktree; verified end-to-end through a bridge log. |
| `56ae75e` | **35** — **the debugging phase opens on the evidence: a failing-assertion facet**. A `failure` facet foregrounds *why* a red `TestRun` failed (marker line, the detail window under it, expected/actual, first file:line), keyed on output SHAPE rather than a per-framework matrix. `PHASE_PREFERENCE[:debugging]` is now `failure output gitdiff diff details`; applicability does the branching, so a green run falls through to `output`. |
| `a6972ce` | **34c** — **dispatch from the UI, part 2: a click RUNS the work, opt-in and on the record**. `hcol serve . --dispatch` executes queued Requests (serve polls on the request path — no supervisor), `↻ retry` on a failed task, review-only merge-back (branch + diffstat surfaced, the human merges). Loopback-only serve pinned by spec. |
| `b9dc5ea` | **34b** — **dispatch, isolated and on the record**. `Worktrees`: a checkout per task under `.git/hcolumns/worktrees/<key>` on `hcol/<key>`, branch kept on cleanup (the commits are the deliverable). `Audit`: `.hcolumns/audit.jsonl` — what was asked, what ran, who asked (`cli`/`ui`), what *git* says changed. `hcol run --worktree`. |
| `26a2961` | **34a** — **dispatch from the UI, part 1: a click queues a Request**. Ask box, "▷ dispatch fix" on a Suggestion, `/dispatch`+`/ask` endpoints; `Dispatcher` holds the queue logic. Caught the `AppSource` wrappers' fixed method allow-list hiding new methods (now pinned). |
| `d812912` | **33e** — **`hcol retry`**: a failed task re-runs as a fresh second task on the same Request; nothing auto-retries (Charris's call). |
| `e4b0687` | **33d** — **`pipe-pane -o`: a durable output channel that outlives the pane**. Key-derived file, version-agnostic cleaning (ANSI, `\r`, repaint dupes); `answer()` prefers it over `capture-pane`. |
| `4a22b8a` | **33c** — **survive the shell: reconcile, don't daemonize**. The next `hcol run` re-adopts in-flight tasks and reaps provably-finished panes; `poll` checks finished-on-disk before `alive?`. |
| `a4c68d2` | **33b** — **a stall it can see, a pane it can kill**. Stall = quiet on both the task log AND tmux `window_activity` for 120s; `stop()` kills the session then SIGKILLs the surviving tree leaf-first. |
| `743d027` | **33a** — **the first real run: an agent fixed a real bug, and readiness was lying**. Drove `hcol run` against a **live Claude Code** instead of the Echo double: `hcol ask "calc.rb has a bug: add() subtracts instead of adding. Fix it."` produced `a - b` → `a + b` in a real repo, dispatched from a queued Request, with the agent's own hook reporting `turn`, `TOUCHES calc.rb`, `phase reviewing` and `usage` into its task-scoped log — and `finished?` returns true against that real log, so **completion-by-hook holds outside the fixture**. **SIGWINCH does not bite**: the gap predicted to hurt most turns out not to exist here (tmux 3.6a, macOS) — a bracketed paste lands in an idle, detached TUI with no resize hack, watched live. Gastown's SIGWINCH ritual solves something we don't hit; closed by measurement, not code. **Two bugs only a real run could find.** (1) `start()` **never delivered** — it spawned, accepted trust, returned; the earlier "end-to-end" test had called `deliver()` **by hand**, hiding the gap completely. Delivery moved into `poll()`, which also stops a ~10s boot blocking every other task. (2) **Readiness was `/❯/` alone — and the trust dialog draws its selection as `❯ 1. Yes, I trust this folder`.** So the instant `accept_trust` pressed Enter, the still-rendered dialog matched, the prompt was pasted onto a dying screen, delivery was marked done, and the task sat out its **entire timeout** awaiting an answer to a question nothing had been asked. Precisely gastown's bug — a marker that also appears in a state you are not in yet — walked into *immediately after reading their report of it*. The rule, now pinned both ways: scraping is fine for **readiness** (wrong costs one retry), unacceptable for **completion** (wrong costs a truncated answer). 1 spec (308). |
| `e532588` | **33** — **`hcol run`: the loop closes, and a fix is just a request**. `hcol fix` had been writing requests nobody listened for; this is the consumer, and per Charris's call it dispatches a **Request**, never "a fix". **`FixRequest` is gone as a type** — there is one `Request`, and `kind` (fix/ask/…) + `subject` are **provenance** for a human reading the column; nothing in the runner reads either. So anything that can phrase a prompt queues work (`hcol fix`, the new `hcol ask "<prompt>"`, a hook, a future rule) and the executor is open by construction rather than by a growing case statement. The generalisation split two conflated things: **Request** = the INTENT (a fact — someone asked X at T about Y; immutable, **no state**), **LLMTask** = the EXECUTION (the runner's state machine, hung off it). That split lets a request be **retried** (a second attempt is a second task, not rewritten history) — and turns *"what is outstanding?"* into a question the **graph** answers (a Request with no task referencing it), so **replay safety falls out of the fold** instead of resting on a cursor file that can drift from the log it describes. Verified: replay a log of 2 requests + their 2 tasks → outstanding is 0, so a walk cannot re-fire work. `hcol run [--echo] [--timeout N]`; `--echo` exercises the wiring without spending a token. 5 specs (307). |
| `06d866c` | **32b** — **clear the first-run trust dialog from a fact, not a guess**. `--dangerously-skip-permissions` does **not** dismiss the workspace-trust dialog — verified live in an untrusted dir rather than taken on faith (hugel3 found the same for a *different* flag; it holds for this one). In a detached pane that dialog is invisible, so a first run would wedge until the wall-clock fired. Charris asked whether a first run could be detected and bypassed with something like `yes`. **Detection: better than a heuristic** — Claude Code records `projects[<abs path>].hasTrustDialogAccepted` in `~/.claude.json`, so *"is a dialog coming?"* is a **fact we look up**. That is what makes the keystroke defensible: Enter is pressed only when the dialog is already known to be there, **confirming an expectation** rather than inferring state from pane bytes. **`yes` is the wrong tool**: it streams `y\n` at *stdin*, but a TUI reads raw keys from the tty and the dialog is a numbered menu with option 1 pre-selected — and `yes` never stops, so after the dialog cleared it would type into the prompt box forever. The bypass is **one Enter**. Also rejected: pre-seeding the config — 200KB+ of global state across 62 projects that Claude Code writes concurrently; corrupting it breaks every repo at once (gastown shipped an atomic-write fix after exactly that). One keystroke into our own pane touches nothing outside the task. 6 specs (302). |
| `579eb74` | **32a** — **skip permissions in the spawned pane (Charris's call)**. A permission prompt in a **detached** pane is invisible: the session wedges, no error, and the runner learns nothing until its wall-clock fires. hugel3 shipped the same default for the same reason. The strategy had defaulted to plain `claude`, so nothing had run bypassed before this. Taken deliberately, with the consequence stated: the spawned agent can act unattended on the repo it is pointed at — the seam already allows the mitigation, since `command:` and `root:` are injectable, so an untrusted task can be pointed at a worktree. Recorded as a **spec**, not just a constant: changing a safety trade-off should take saying so out loud. |
| `c93d904` | **32** — **LLMTaskRunner (`hc-4s4`): fire an LLM request, get the answer back as a node**. The consumer `hcol fix` was already writing requests for, and the first step toward hcol as an interface for LLM-backed agentic development. **Seam first**: `LLMTaskRunner(strategy:)` with start/poll/stop, and **`Strategies::Echo`** as the double — so the whole lifecycle (pending → running → done/failed, timeouts, a strategy throwing mid-flight) is specified with **no LLM, no network, no tmux**. A strategy that can only be tested by talking to a model can't be tested. Out of process, per layer 17: concurrency lives between processes, the file is the shared state, no mutex. A task is one digest-keyed `LLMTask` re-emitted per state (the TestRun pattern) — ◌ → ◐ → ✓ flips **in place**; the node exists **before** the work does, because a task you can only see once it finished is a receipt, not a view of work. `DISPATCHED` is `:agent` evidence — a model's answer is its account, not ground truth. **Prior art settled the tmux choices, and hugel3/gastown made OPPOSITE ones** (hugel3's design doc lists gastown's approach in a *Rejected* table). We follow hugel3: **input** = `load-buffer` + `paste-buffer -p -d` + a separate `send-keys Enter` (their note: keystroke injection "is the single biggest reason tmux+TUI looks flaky"; gastown took send-keys and paid ~1100 lines — 512-byte chunking against a 4096 TTY line-discipline limit, a 600ms sleep so readline doesn't read ESC as a meta-prefix, a Rewind-menu detector that re-sends the whole message, a per-vendor Escape-poison matrix). Probed live **before** reading any of it and independently landed on the same commands. **Completion = an event, and neither project had it**: gastown greps the pane for the literal `"esc to interrupt"` (undocumented, cosmetic, and it lies often enough to need a two-poll debounce); hugel3 refused to scrape but its fixed sentinel fires the moment you *paste a prompt containing it*. We need neither — the spawned agent carries our bridge hook, so launched with `-e HCOL_BRIDGE_LOG` at a **task-scoped log** it reports itself, and the harness-enforced Stop hook is the signal. The research agent independently called hooks "the best available signal today that neither used". The task-scoped log also dodges `adopt_spine`, which would have a second agent hijack the shared log's Session node. Fixed 200×50 geometry; panes addressed `session:window.pane`, never bare (gastown: bare targets follow whatever pane the human last clicked). 7 specs (295). |
| `4d1cd1c` | **31** — **the dictionary (`hc-bnh`): suggestions as nodes, and a request an agent can act on**. Advice attached to the blocks that cost the most. **What measurement did to it: the pattern it was built around died.** "The same content gets re-read" was reported at **18.3%** of all cost, headlined by *"one PNG read 8 times = 12% of everything"*. Both were artifacts of my own analysis — grouping ran **across sessions** (a file read once in each of eight sessions is eight necessary reads, not seven wasted ones → 13.3%), and the fingerprint rendered a block to its **text**, which an image has none of, so eight **different** screenshots collided into one bogus group (→ **1.3%**). Each PNG was read once, legitimately, while writing the README; what survives at 1.3% is boilerplate "file has been updated" acks. **Rule deleted**, by the same test that rejected error-results (0.1%) and imported cache-thrash (its ≥12-parallel-call precondition has never once occurred here; our max ever is 3). A rule that fires on nothing teaches you to ignore the panel. The fingerprint **fix** was kept — it was a real bug mis-grouping our largest blocks. Three rules survive with their measured shares: `early_large_read` **13.2%** (the STATUS.md shape), `long_thinking` **20.4%** (shippable only because 30b proved thinking is retained), `unpiped_output` **1.0%**. Suggestions are **nodes** (`SUGGESTS` from the transcript, `ABOUT` the block) — verified live: suggestion → block → `READS` → the real file. An `advice` facet ranks by saving in **cost-equivalent** (wire would overstate every recommendation ~8× — a lie in the user's favour, the worse kind). Advice is `:inference`, so bad advice **sinks** rather than needing hiding. `hcol fix` emits the log's first **intent** and stops: dispatch belongs to a consumer with its own cursor, because the log is replayed on every walk and a read-model must not dispatch code changes behind your back. **Specs pin the rejections**, so the comments can't drift back. 9 specs (288). |
| `9bd6b71` | **30b** — **a turn is a round-trip: the 2.1× inflation, and thinking is retained**. Chasing layer 30's open question — do prior-turn thinking blocks stay in the re-sent context? — found a counting bug under **both** the answer and the shipped headline. **Claude Code writes ONE API response as SEVERAL transcript entries** (one per content block), each repeating that response's usage **and** its message id: 539 entries carrying only **247** distinct message ids; 4133 entry-"turns" for **1931** real round-trips. So the hook's `report_usage` summed usage **per entry**, multiplying every turn's totals by however many blocks the reply happened to have — **the `9.2M in → 32k out` headline shipped in layer 27 had been overstating by ~2.1× ever since** — and the provider inflated every block's residency identically. Both now key on `message.id`. Corrected: **337.1M** wire (reported 685.4M), **39.0M** cost-equivalent (82.6M), 99% of wire is cache reads. This session's own view drops from a claimed 180× re-read to an honest **105×**. Category *shares* survived (the inflation was near-uniform) but every absolute number in the first pass was wrong. **The answer: thinking IS retained.** Ground truth is the observed context size per round-trip (`input + cache_read + cache_creation`); model A (retained) vs B (stripped) fitted against the growth between consecutive round-trips over the **361** pairs where >500 tok of thinking was emitted — **A wins 361/361**, median error 431 tok vs 1749. So the cost is real and `hc-bnh`'s held-back entry could ship. Note what settled it: **measuring**, not the literature — the web research had nothing either way. 1 spec (279). |
| `02282e7` | **30a** — **cost-equivalent, not wire volume: the cache multipliers land**. Research into published cache economics caught the model shipped an hour earlier **overstating the bill ~8×**. Anthropic prices a cache **read** at **0.1×** base input and a **write** at **1.25×** (5-min TTL). The model counted every resident token at face value, reporting "≈7.7M billed" for a block worth ~10× less. Measured across our own 12 transcripts (4102 billed turns): **685.4M wire, but 98% of it cache reads → 82.6M cost-equivalent, 12% of the headline**; fresh input across all 12 sessions is 0.2M, a rounding error. Cost is now `tokens × (1.25 + 0.1 × resident)`, and the facet reports **both** — wire (which carries the re-read story) and cost-equivalent (what you actually paid). Either alone lies: wire invites panic about a bill nobody paid; cost alone hides the ~180× re-read. It also **sharpened the design's central claim** rather than rescaling it: residency still dominates, but there is a **crossover** set by the write premium — a block must stay resident **~19 turns** to outcost one 2.5× its size, **~113** to outcost one 10×. Below the line the bigger block genuinely is dearer. The spec asserting "early small beats late large" had been written *below* the line and correctly started failing; it now pins the crossover instead of a happy accident. Also settles `hc-f47`'s headline question. 1 spec (278). |
| `43c309a` | **30** — **the context stratum (`hc-33x`): where the tokens actually went**. The counts ("9.2M in → 32k out") say a number was billed, not what it WAS. A session's transcript now becomes **cost-ranked blocks**, and descending one shows **the actual tokens**. The measurement that shaped everything: a real session billed **102.9M wire tokens against 2.8MB (~700k) of DISTINCT content** — a ~100× re-read factor, since every turn re-sends the accreted mound through the cache. So "show me all the tokens" is tractable (~700k, not 102.9M). And **cost is residency, not size**: 14.5k tokens read at turn 8 cost **7.7M** by staying resident 531 turns, while a block twice its size cost a sixth as much — ranking by size tells the wrong story. Charris's calls: **both strata, blocks first** (lexical index = `hc-xj4`), and a corpus of **everything** (thinking is the largest category on disk and 6 of the top 10) — **except** that a Read's content is already an `fs.path` node, so **anchor** to it rather than re-index its words; the payoff runs backwards, and a file's incoming edges answer "this file cost me 7.7M". Follows the **content-tab precedent** (21–24): the transcript is re-derivable, so nothing folds into `live.jsonl` — the log records only the **pointer** (`transcript <path>`, the one thing the hook knows and the graph can't re-derive), blocks mint lazily, and a block's **text never enters the graph** (a line pointer + read-back on demand, so 2.8MB costs the graph KBs). Format-awareness lives in the provider, exactly where Git knows git's output. The transcript is a **node, not a Session property** — `apply_node` is last-word-wins on the whole node, so a later stateless `phase` process would silently drop it. **Evidence discipline**: a block's existence is ground truth but its cost is a MODEL, so `CONSUMED` is `:inference` and says "estimated" out loud; cost ordering lives in the **facet** (blame orders by line) and never touches confidence. Two bugs found by driving it: the CLI **joined all argv into one command**, silently breaking the "one command per arg" the help/skill/STATUS all promise (`bridge "session k Title" "phase exploring"` folded the phase into the title — this repo's own log has a Session named `Task: … phase exploring` to prove it); the hook split on spaces and relied on the rejoin, though `system()` takes an array. `spec/cli_bridge_spec.rb` now covers the hook↔library seam **nothing tested before** — which is precisely why it rotted. Also: the skill's own `session` example told you to type "Task:", which the fold adds too. 13 specs (277 total). Verified live on this very session: 534 blocks, 134k distinct, ~22.5M billed, **167× re-read**, its top consumer the `head -70 docs/STATUS.md` that opened the session. |
| `6ccb99a` | **29** — **`hcol init` (`hc-ouk`): the bridge becomes a feature of the gem, not of this repo**. The live-session stratum only existed where hcolumns' own `.claude/` did; `hcol init [dir]` now installs the hook + the `hcol` skill + the settings wiring into **any** repo. The filed premise was half wrong and worth recording: the *hook* was already portable (`HCOL_BIN` defaults to `hcol`, `HCOL_BRIDGE_LOG` to `./.hcolumns/live.jsonl`) — `HCOL_BIN=exe/hcol` lives only in *this* repo's settings.json, where it's the correct dogfood wiring. The real gaps were **distribution** (the gemspec shipped `lib/**/*.rb`, `exe/*`, `docs/**/*.md` — `.claude/` was never in the gem, so there was nothing for an `init` to copy) and **skill text** (an hcolumns-only `./exe/hcol` paragraph; beads assumed). **Charris's call: `lib/hcolumns/templates/` is canonical and hcolumns runs it IN PLACE** — settings.json points at the template path, the repo's SKILL.md is a **symlink** — so a fix made while dogfooding *is* the fix other repos get, rather than a copy that silently drifts (the layer-17 move again: don't sync two copies, make one the source). The repo-specific `./exe/hcol` + `install.sh` convention moved to `AGENTS.md`, where a fresh clone finds it. **`Initializer` never destroys**: settings.json is **merged** (a repo's existing hooks are somebody's working setup — verified preserving `permissions`, a prettier hook and a `say done` Stop hook while adding ours), idempotent **by hook filename** not exact string (a wrapped command counts as wired), a **customized hook is `.bak`'d** before refresh (the header invites swapping it), and an unparseable settings.json **refuses rather than clobbers**. Driving it caught a real bug the feature would have shipped into every repo: `AgentBridge#append` never `mkdir_p`'d, and a fresh repo has no `.hcolumns/` — combined with the hook's deliberate error-swallowing, `init` would have installed cleanly and then **recorded nothing, silently**. Fixed at the bridge (FlagStore's posture), reproduced and specced. Verified from the **built gem** in throwaway repos (not the working tree — the point is what ships): `hcol init` → real hook JSON → `TURN 1 — add a greeting (4 nodes)` with the edit, `✗ pytest`, and the `IN_PROJECT` seam, on a non-Ruby repo with no overrides. 9 specs (264 total). |
| `674a414` | **28** — **Refreshing (`hc-mvg`): the pull strata re-project when the world moves**. Dogfooding surfaced it within an hour of layer 27 shipping: beads filed and commits made while `hcol serve .` ran never appeared — Charris asked "do I need to restart?", and the answer was yes. Root cause is a feature, not a bug: **expand-once is an evidence-math guard, not a cache** — re-running a provider re-appends observations (probabilistic confidence inflates) and re-records into the log-backed graph. So the fix never touches the guard: **the graph is a projection; when the world moves, re-project**. **`Web::AppSource::Refreshing`** — the fourth strategy on the layer-27 seam, proving it again — keeps Locked semantics and adds a **throttled world-fingerprint probe on the pump path** (pump was already "release due events" on every serving path; now it's also the world's second look). On a changed fingerprint the app **rebuilds from the boot recipe and swaps under the lock** — flags replay from their store, the bridge log re-folds, pull strata re-derive lazily — safe by construction, since everything user-visible is durable. A **generation term in the reported version** makes SSE clients refetch open columns (the re-folded log counts the same); `now` **re-pins per projection**, fixing slow recency-decay drift on long-running servers as a side effect. The probe is pure file stats, one look per 2s: **git's reflog `HEAD`** (moves on every commit/checkout/reset; packed-refs-proof), **`.beads` entries** (`backup/` excluded — churns without data changes), **root dir mtime**. The bridge log is deliberately NOT probed — it streams; re-projecting per event would thrash. Live verify caught a real one: `Beads.root_for` returns the *project* root, so the first probe statted `lib/`/`docs/` instead of `.beads/` and bd changes went unseen — fixed, then proven live (version 360→361 on a `bd` change; a closed throwaway bead vanished from the live panel, `hc-mvg` showed `◐`, no restart). The live-view contract now: **session events push instantly; beads/git changes appear within ~2s**; deep fs changes outside a session remain the one blind spot (an fswatch-style probe slots into the same list when wanted). 3 specs (252 total). |
| `8df6142` | **27** — **one server over the composed graph · tokens per turn · the hcol agent skill**. A full-day live dogfood session (the graph watching itself being built), three strata. **(1) One server (Charris's call: consolidate at the graph, NOT in live.jsonl)** — `hcol serve <dir>` composes every stratum into one graph: fs/git/beads/ruby/flags *plus* the agent bridge's log. **`BridgeMount`** (a Feed decorator) hangs the log's Session under the host root as a **paired seam** (`HAS_SESSION` / `IN_PROJECT`) emitted at serve time, so the log stays path-independent and a session-rooted walk reaches the project strata; beyond the seam the worlds unify on their own (bridge edits were already real `fs.path` ids — layer 25's pre-payment collected). The log stays the *activity stratum* only: record what can't be re-derived; the graph is where sources compost. **`Web::AppSource`** is the new concurrency seam (`Single` / `PerConnection` / `Locked`) — built modular on Charris's ask, and immediately vindicated: **share-nothing cannot serve lazy pull strata** (a fresh per-connection graph can't resolve node-id digests minted by another request's expansion — found live when descending `lib` 404'd), so the composed server runs `Locked` (one warm graph, per-call mutex; the /events stream never holds the lock across its loop) while `PerConnection` stays correct for pure log tails. Selectors repointed: **`session` means YOUR session** when a bridge log exists (the frozen demo moved to `demo`/`demos`); `serve [dir] --live` DWIMs to the bridge log (repo-root fallback); banners name the world they serve. **Directory tabs became the stratum switcher** — `default/filesystem/git/beads/session/details` (SessionLens new; planner renamed beads — name it what it is); each tab re-lenses the same node, floating its stratum's sections (never hiding). Turns render **newest-first** (the live turn grows at the top). **(2) Tokens per turn** — a fifth event kind, **`:usage`**: the open turn's running **totals**, folded **last-word-wins** (the `:phase` pattern), so the stateless hook re-reports at any frequency without double-counting — Stop-only today, live-ticking is a frequency change (`hc-8dr`). The hook sums the transcript slice since the last human prompt (sidechains excluded; slice boundaries mirror turn boundaries). Turn headings carry `in→out`; a `TOKENS` section derives session totals at render (aggregates are the fold's business, the log records observations). **(3) The hcol skill** (`.claude/skills/hcol/SKILL.md`) — the agent reads the *same graph* the human watches: `hcol json` grew `--mode` (turns/diff/details/blame/bead); one-shot reads fold the bridge log (a file's panel shows session `TOUCHES` beside blame and beads); **obj: ids resolve across invocations** (identity digests replay deterministically; pull-strata ids via root + one expansion ring). Write side: the verbs hooks can't infer (`session`/`phase`/`log`), with cautions (never `done` into an accreting log). Also carried: the prior session's adopt_spine + stale-eof fixes. 21 new specs (249 total); verified end-to-end live at every step — the session's own turns, tokens (`TURN 17 — go for it (26 nodes · 9.2M→32k)`), and this very layer's TestRuns visible in the browser as they happened. Follow-ons filed: `hc-lmh` search verb · `hc-ouk` portable skill · `hc-f94` stratum bar · `hc-8dr` live usage · `hc-f47` display polish. |
| `7d895cb` | **26** — **turns + test lifecycle (`hc-a6z`, `hc-ljm`): the juggler takeaways land in the event vocabulary**. Two adoptions from the juggler survey ([`docs/notes/juggler-survey.md`](notes/juggler-survey.md)), both done the log way. **(1) Turn grouping** (their per-item `transactionId` + "View Transaction" column): a fourth event kind, **`:turn`** — a *marker* partitioning the log; membership and **ordinals are derived at fold time from log order** (`Graph#apply_turn` numbers turns as it folds; `apply_observe` stamps each observation with the open turn and collects its target into the turn's touched set). The stateless bridge just emits `turn <label>` and never numbers anything — replay is deterministic by construction, and `Observation#turn` is an annotation, **never persisted** (drop the markers, replay, same edges: turns are provenance grouping, not evidence). Surfaced twice: the **inspector** tags each observation `· turn N (label)`, and a **`turns` facet** on the Session (resolver tab) lists each turn's touched nodes, every one descendable — "what did each ask produce", walkable. **(2) Test lifecycle as node states** (their `pending→running→completed` tool-action state machine): `test start <cmd>` emits the TestRun in `:running` (◐); `test ok\|fail <cmd>` **re-emits the same digest-keyed node** in its final state (✓/✗) — the layer-12 `:phase` re-emit pattern (latest fold wins), so **no new event kind** and in-flight work is visible in a live walk, flipping in place when the result lands. `ok`/`fail` still work standalone (the stateless bridge never pairs). Hook grows `UserPromptSubmit` → `turn <prompt…60>` and `PreToolUse` (test-ish Bash) → `phase testing` + `test start`; settings.json.example wires both. Designed-in next, deliberately not built without a driving use case: **approval as an interaction event** on a pending node (structurally a layer-21 flag). 12 specs (228 total); verified end-to-end from simulated hook JSON: two prompts → `TURN 1 — fix the tail reader… (2 nodes)` / `TURN 2 — now update the docs (1 node)`, the run showing `◐ running · phase=testing` mid-flight and `✓ passed` after, its observation stamped `turn=1`. |
| `85f7822` | **25** — **real agent bridge (`hc-gzj`): a live coding agent appends events to the log**. The guiding star, made real — the demo `produce` script is replaced by an *actual* agent's actions, and hcolumns stays **agent-agnostic** (Charris's call: decoupled seam + thin hook, not a Claude-Code-coupled parser). **`AgentBridge`** speaks a small **neutral vocabulary** — `session <key> <title>` · `edit <path>` · `phase <name>` · `test ok\|fail <cmd>` · `log <text>` · `done` — and appends one `Persistence` line per command to an append-only JSONL log; `hcol bridge --log f.jsonl [cmd]` reads a command from argv or stdin. The node/edge shapes **mirror `AgentSession` exactly** (Session `DRIVEN_BY` Agent, `PROPOSES` a ProposedChange, which `TOUCHES` files / is `VERIFIED_BY` a TestRun / `EMITTED` a LogLine), so a bridged session is indistinguishable from the fixture — and an `edit` lands on a **real `fs.path` node** (`Filesystem.node_for`), so the touched file *unifies with the whole graph*: a walk descends change → file → blame → commit, and the beads reverse-walk (`TOUCHED_BY`) lights up. The load-bearing trick: a hook fires the bridge **once per event (a fresh process each time)**, so it holds no memory — but the session spine (Session/Agent/ProposedChange) is **deterministic from the session key** (same identity ⇒ same id), so any process emits edges that reference it, and the one-time header is written only while the log is empty; `phase` re-emits the Session node (latest fold wins → drives the live modes). The **thin Claude-Code piece** lives outside the library: `.claude/hooks/agent_bridge_hook.rb` maps a `PostToolUse`/`Stop` hook's JSON → neutral commands (Edit/Write → `edit`, a test Bash → `test`, Stop → `phase reviewing` + `done`); `.claude/settings.json.example` wires it (opt-in — copy to enable). 7 specs (216 total); verified end-to-end from **simulated real hook JSON**: CC hook → translator → `hcol bridge` → log → `hcol explore/walk/serve --live` renders the session (phase editing→testing→reviewing), and the touched file's node id **equals** the fs-provider's (unification proven). Worked use case delivered: a session on hcolumns itself, watchable live in the browser. |
| `f7d3b9d` | **24** — **source-at-commit facet (`hc-48p`): a CommitFile's contents, not just its diff**. A `CommitFile` (the blame/diff landing node) could only show `gitdiff`+`details` — no way to read the file *as of* that commit. New **`CommitSourceMode`** (`commitsource`), SourceMode's sibling for a CommitFile: reads `Git.show_at` (`git show sha:rel` — the blob, not the diff) as a numbered listing, added to the `CommitFile` POLICY **diff-first** (`gitdiff commitsource details` — blame arrival asks "what changed"; source is one Tab away). So a CommitFile now answers both "what changed here" (diff) and "what did the whole file look like then" (source). **Deleted-file fix** (the bead's second ask): `expand_commit` used to *skip* files a commit deleted (no `fs.path` to unify with) — it now links a **`CommitFile`** for them instead, so a commit's `CHANGED` list is complete and a deleted file is still viewable; `show_at` falls back to `sha^:rel` when the blob is absent at `sha` (a deletion commit's content lived at its parent), distinguishing an empty-but-present file (success, `[]`) from an absent path (nil). En route, fixed a latent **`rel` bug**: `BlameMode` computed the repo-relative path without resolving symlinks, so a repo under a symlinked prefix (macOS `/var`→`/private/var`, or any symlinked checkout) produced a broken `../../` rel that `git show sha:rel` can't resolve — now realpath-normalized on both sides. 4 specs (real-repo harness: blob at a commit, an older revision before a line existed, resolver diff-first, a file deleted by a later commit); live-verified on this repo (blame `mode.rb` → CommitFile → `SOURCE @ f4cb764`, tabs `[gitdiff, commitsource, details]`). |
| `b891289` | **23** — **beads slice 3: ready/blocked views ("what can I start now")**. The planner's first question, answered by the DB's own computation. bd ships `ready_issues` and `blocked_issues` as **SQL views** (ready = open with no active blocker; blocked = an open issue blocks it), so hcolumns reads the DB's answer rather than re-deriving the dependency math — the active-client posture. The Beads **index** node now hangs two overlay edges beside `HAS_BEAD`: `HAS_READY` → each bead the ready view returns, `HAS_BLOCKED` → each blocked one (`Client#ready`/`#blocked`, P-then-id ordered, bounded `MAX_BEADS`). The same bead node carries multiple edges (it's both "a bead" and "ready"), exactly as the repo root carries `HAS_BRANCH`+`HEAD` — an empty view just omits its group (blocked is empty on our repo today, so no `HAS_BLOCKED` shows). The **planner lens** floats `HAS_READY` (1.9) above the full `HAS_BEAD` list (1.6), so standing on the index the first group *is* the startable work. The views are 1.x-only; on an older DB a view query rescues to `[]` (the overlay just vanishes — the schema guard is what signals the version gap). 5 specs (40 in the beads/lens files, 205 total); live-verified: the index's `HAS_READY` is exactly `bd ready` (hc-48p, hc-gzj), `HAS_BLOCKED` empty like `bd blocked`. |
| `b291ca3` | **22** — **beads slice 2: reverse walk + planner lens + status glyphs + schema guard**. The plan layer becomes *navigable as a plan*, and the walk closes back on itself. **(1) Reverse walk (file → beads)** — `recognizes?` now fires on *any* real file under the beads root, and expanding one adds `TOUCHED_BY` edges to every bead that names it, mirroring the forward `TOUCHES` with the same honesty split (`:agent` for a `metadata` file list, `:inference` for a path scraped from prose). The lookup is a **cached reverse index** (`abs path → [{row, kind}]`), built lazily on the first file expansion from **one bulk query** (`reverse_source`, bounded `MAX_BEADS`) and held for the Workspace — the ruby-const-index pattern, so only the first file pays. A file no bead names simply adds no edges. So a walk now runs bead → file → blame → commit *and* file → the beads that touch it. **(2) Planner lens** (`lenses/planner_lens.rb`, `--role planner`) lifts the plan families (`HAS_BEADS`/`HAS_BEAD`, the dependency web, `TOUCHES`/`TOUCHED_BY` — the reverse edge highest, so from a file the beads surface first) and dims filesystem/code/history noise; the agent's `metadata` word is mixed a touch above prose. **(3) Status → glyph** — a bead carries its lifecycle as the same glyph `bd` uses (`○◐●✓❄`) in its display name, so every renderer (TUI, web, `bead` facet) shows the plan's shape at a glance. **(4) Schema-version guard** — `connect` reads `schema_migrations` once and warns if the DB is newer than the `KNOWN_SCHEMA=49` this provider maps (the lesson of the `depends_on_id`→`depends_on_issue_id` rename); a missing table = pre-1.x, read best-effort. 7 new specs (35 in the beads/lens files, 200 total); live-verified against the shared dolt server (:3308): `client_for` connects, `schema_version` reads 49 (no false warning), `reverse_source` round-trips the live schema, planner lifts `HAS_BEADS` over `CONTAINS`, glyphs render. No live `TOUCHED_BY` edges *yet* — no current bead names an in-repo file (all `metadata` is `{}`); dogfooding a file association is the demo. |
| `87c58de` | **21** — **node flags: uprank/downrank/exclude as events, biasing rank only**. The feature Charris asked for after `.beads/interactions.jsonl` noise: flag any node and the judgment follows it everywhere. Two decisions shape it (his calls): **(1) flags are a bias layer** — `Lens#bias` multiplies the *score* (`up` ×1.5, `down` ×0.4), `exclude` hides at build time; edge **confidence is never touched**, the rank reason carries the visible `⚑level (by)`, and the details facet still shows excluded edges (opinion ≠ deletion). **(2) flag-as-event with the log plumbing** — a `:flag` event kind (the first *interaction* event; payload a plain hash, last-flag-wins so `:clear` is the undo), folded by `Graph#apply_flag` beside nodes/edges, replayed by `EventLog#fold`/`project`. **`FlagStore`** is the first accreting on-disk log: each flag appends one JSONL line to `.hcolumns/flags.jsonl` (Persistence codec, so `:level`/Time survive) and replays into the next session's graph — deliberately flags-only (provider observations re-derive from the world; persisting them would double-fold confidence). Real CLI walks now run a **log-backed graph** (the 2b seam, finally used for code) with the store attached. Driven from all three surfaces: TUI keys `+ - x u` → `Cascade#flag_selected` (re-ranks the walked path live), web `/flag?id=&level=` + the same keys on the selected item (re-fetches open columns), and `hcol flag <path> <level>` for bulk/scripted flagging. 10 specs; live-verified: `hcol flag Gemfile.lock down` from one process sinks it (⚑ visible, bar still 1.00) in a fresh `explore .`, exclude/clear round-trip. |
| `22a9722` | **20** — **beads provider: the plan layer is the beads DB**. `Providers::Beads` walks a project's `bd` issue database (Yegge's beads, dolt-backed) as columns: repo root → `HAS_BEADS` → a `Beads` index → `HAS_BEAD` per issue (bounded `MAX_BEADS`, closed ranked last); a `Bead`'s dependency rows map to typed edges — `parent-child` → `HAS_CHILD`/`CHILD_OF`, `blocks` → `BLOCKS`/`BLOCKED_BY`, unknown kinds upcased — all `structure` 1.0 (declared facts in the DB). File links are two-tier by honesty: a `metadata` JSON file list is the agent's word → `TOUCHES` at `agent` (0.7); a path scraped from description/design prose → `inference` (0.3); both land on real `fs.path` nodes so the walk continues into source/blame/git. **Integration posture (decided with Charris): direct MySQL-wire client of the dolt sql-server** — pure-Ruby `ruby-mysql` as a *soft* dependency (`available?` gates on `require`; core stays zero-dep), one cached connection per beads root shared with the new `bead` content facet (issue body: description/design/acceptance/notes). Endpoint **resolved from repo state** (`.beads/metadata.json` database name; `config.yaml` shared-server flag → shared or repo port file), never assumed — the lesson of the orphaned-DB incident. A dead server warns + drops the connection (heals on the next walk), never crashes the cascade. Repo now **dogfoods its own tracking**: `bd` prefix `hc` on the local shared dolt server (:3308), the epic/slice beads carry the provider's own design notes. Specs run against a fake client (the `Client` duck-type), 15 examples; live-verified: `hcol explore .` shows `HAS_BEADS`, the epic column renders `HAS_CHILD`/`RELATED`/`TOUCHES`, the facet renders the body. |
| `553663c` | **19** — **git exploration: per-line blame → file-scoped diff → zoom-out** (vim-fugitive-style). A **refocus on exploration** (git/fs as the subject) over the live-agent arc. A file in a git repo gets a **`blame` tab** (`BlameMode`): one `git blame --porcelain` call tags each line with the commit that last touched it; every line is a *focusable item* whose target is a new **`CommitFile`** node (that commit's change to *this* file). Descend a line → its **file-scoped diff** (`git show sha -- path`, auto mode), carrying two **ZOOM OUT** items — **▲ full commit** (→ the materialized `Commit`, the whole unscoped diff + `PARENT`/history) and **▤ current file**. So the whole fugitive loop — open file → blame → jump to the commit that changed a line → scoped diff → zoom out — is walkable, mostly on the existing git substrate (commits/branches/diffs were already there). `GitDiffMode` broadened to `Commit`+`CommitFile` (scopes on the node's `:path`). The one rule bent: `BlameMode` **materializes** the `CommitFile`/`Commit` nodes its lines point at (a lightweight expansion — nodes, not a per-line edge explosion), the one place a facet writes to the graph. Cheap `Git.in_repo?` (upward `.git` walk, no subprocess) gates the tab. **Both clients polished**: the web renders blame fugitive-style (muted sha column · code, wider column, author/date in the dock) and the TUI uses the full-width dock to read the blamed line + its commit (sha · author · date · summary). Shared `Git.commit_node`/`commit_file_node`/`blame`/`parse_blame`/`show(path:)`. 6 specs. |
| `9db3af8` | **18** — **SSE: push the tail to the browser (lock-free)**. The file-tail web serve stops *polling* `/state` and *pushes* over `text/event-stream`. The load-bearing consequence: a long-lived `/events` stream can't share the single-threaded accept loop, so the server goes **thread-per-connection** — and to stay lock-free (the choice made *with* Charris), each connection builds its **own** `App` tailing the shared read-only log (`Server.new(app_factory:, streaming: true)`), so a stream + concurrent `/panel` fetches share no mutable state and need no mutex (layer 17's log-is-truth property extended to many in-process readers; the `/panel` cost is re-folding the log per request, negligible at demo scale). New `/events` route (held open, pushes `{version, done}` whenever the log grows, closes on `eof`); `stream_events` bypasses the pure `respond` router (which stays `[status,type,body]` for the short routes). Client gains a `STREAM` flag → `EventSource('/events')` in place of the 700ms poll, same reaction (re-fetch open columns on a version bump, stop on done). The in-memory `Feed` demo (`serve session --live`) stays single-threaded on `/state` polling. Non-streaming serve byte-identical. Verified over real sockets (version 3→…→20 then done; `/panel` concurrent with an open stream). 3 specs. |
| `fee683d` | **17** — **real async producer (out-of-process log-tail)**: the live demo's producer stops being a wall-clock-*polled* `Feed` and becomes a genuinely separate **process**. `hcol produce <session\|sessions> f.jsonl` (`LogProducer`) replays the timed script into an append-only JSONL log in real time — the way a live agent would append events as it works. `hcol walk f.jsonl --live` / `serve f.jsonl --live` attach a **`TailReader`** that follows the file: each `release` reads the bytes appended since last call, splits complete lines (a half-written trailing line stays buffered), folds each into the projection, and flips `done?` on an `eof` marker. It **duck-types the `Feed`** (`release(elapsed, into:)`/`log`/`done?`), so `Cascade#tick` and `Web::App#pump` drive it unchanged — `elapsed` is ignored (events arrive on their own, not "when due"). The load-bearing reframe: concurrency lives **between processes**, mediated by the append-only file, so the in-memory `EventLog` stays single-writer and needs **no mutex** — the thread-safety the STATUS kept promising was only ever needed if you insisted on one shared in-memory log. A live log is also a valid snapshot (same JSONL; `eof` skipped by `load`), unifying layers 16↔17. Shared `Persistence.line_for`/`parse_line`/`eof_line`. Verified two-process (producer + tailing consumer): the phase advances editing→testing→reviewing and `done?` trips on eof. 7 specs. |
| `e5977b8` | **16** — **persistence (JSONL)**: the event log serializes to disk (one JSON object per line, seq order = replay order) and replays on load — the hügel "the mound persists" step. `Persistence.dump/load` + `hcol save <session\|sessions> f.jsonl`; a `.jsonl` path to `explore/walk/serve/json` reloads it (graph re-projected from the log, root = the first `:node` event). The load-bearing piece is a **symbol/Time-faithful `Codec`**: JSON drops Ruby Symbols (edge/evidence kinds, a Session's `:phase` — a *string* there silently kills phase biasing) and Time (`observed_at`, drives decay). All-symbol-keyed hashes stay readable plain objects and re-symbolize on load; a mixed/string-keyed hash (a diff's `hunks`, keyed by file path) falls back to a tagged `$map` pair-list so key *types* survive; symbol values → `$sym`, Time → `$time` (via `to_r`, exact instant). So replay-from-disk is *behaviorally* identical to in-memory — verified: a reloaded frozen session's `:phase` is still `:reviewing`, so its auto mode resolves to `reviewer`. `session_context` now keys on the `:phase` property (not the magic arg `"session"`), so a loaded session drives modes too. `sessions_graph` gained an optional `graph:` seam so a log-backed snapshot captures every event. 9 specs. |
| `0ad2737` | **1** — property-graph substrate (Node, Observation, Edge=fold w/ confidence+maturity+provenance, Graph), evidence model w/ decay on an injected clock, confidence+recency Tuner, ColumnBuilder, in-memory fixture, text renderer, `hcol explore` |
| `8159860` | **2** — interactive Miller-column cascade: `Cascade` (pure nav state), `CascadeText` (side-by-side renderer), `TUI` (raw input, arrows/hjkl), `hcol walk` |
| `bf2bcbc` | **3** — lazy `Workspace` + on-demand provider seam; **filesystem** (`CONTAINS`) and **naming-rules** (`PAIR`) providers; `hcol walk <real-dir>`; alphabetical sibling tiebreak |
| `4b1830f` | fix — TUI staircase (emit CR+LF in raw mode) |
| `17a0917` | **4** — **git** provider: `CO_CHANGED_WITH` (weighted by frequency) + `CHANGED_BY` from real history, on-demand per file |
| `21b4e89` | **5** — **ruby_code** provider (Ripper, stdlib): `DEFINES` (file→Class/Module, Class→methods), `DEPENDS_ON` (require/require_relative), `REFERENCES` (const→definition, resolved via a lazy cached repo const index). Columns now descend *into* code, not just files. |
| `724af43` | **6** — **tuner knobs + lenses**: confidence `floor` + per-evidence-kind `evidence_mix` on the Tuner; `Lens` = tuner + relation-family emphasis + optional `scope` (only:/hide:). Live retune in the TUI (`r` cycle lens, `[`/`]` floor) + CLI `--role`/`--floor`/`--strict`. "Same graph, different surface", switchable. |
| `212b05b` | **7** — **git structure** (extends the git provider): repo root → `HAS_BRANCH`/`HEAD`; Branch → `POINTS_AT`; Commit → `PARENT`/`CHANGED`/`AUTHORED_BY`. The repo root is the "git headspace" entrypoint; the `git` lens lifts these families. Authors unify with file `CHANGED_BY`. |
| `724af43` | refactor — `Lens` split into a base engine + one-file-per-type subclasses under `lenses/` (reviewer/explorer/git/filesystem), name→class registry. Adding a lens = drop a file + register. |
| `0afb16b` | fix — **confidence model** reworked to two modes. **Deterministic** evidence (filesystem containment, AST defs, resolved requires) is verifiable ground truth → confidence **exactly 1.0**, `confirmed` maturity, no decay/mix. **Probabilistic** evidence (history/inference/convention/behavior/human) folds via **noisy-OR over per-occurrence reliability** — accrues with evidence, decays with age. Replaces the old sum-then-squash where a lone fact read only 0.63. Added a `convention` kind; reclassified the naming-rule PAIR off `structure` (it's a heuristic). Goldens regenerated. |
| `f1e3728` | **adaptive TUI width** — `CascadeText.render(cascade, width:, height:)`: shows the rightmost columns that fit (older scroll off left, `‹` marker, full trail kept in breadcrumb), grows columns to fill (MIN 16…MAX 44), truncates chrome, clamps height with a `↓ +N` overflow marker. `TUI` reads `winsize` each paint (hardened against 0×0) and repaints live on `SIGWINCH`. No-width path unchanged (goldens hold). |
| `446280e` | chore — `install.sh` (idempotent build+install of the `hcol` gem; rbenv-rehashes). |
| `446280e` | **8** — **agent-as-event-source (frozen)**: an `agent` evidence kind (0.7, ~7d half-life) + `AgentSession` fixture freezing one session as a graph. The route `Session→PROPOSES→ProposedChange→TOUCHES files / VERIFIED_BY TestRun→EMITTED LogLine` walks as a cascade — the guiding-star thesis, made concrete. Deterministic `TOUCHES` (1.0) vs the agent's `PROPOSES`/`FOCUSES_ON` assertions (0.70) are visibly separated; touched files carry real `fs.path` ids so they unify with the code graph. `hcol explore/walk session`. |
| `f0be3a0` | **15** — **live web (request-driven)**. `hcol serve session --live` (and `sessions --live`): the browser watches the agent session grow, the web analogue of `walk session --live`. `Web::App` gains an optional `feed:` + injectable `clock:`; `pump` releases due events (`elapsed = clock − start`) into the graph — single-writer, **per request**, the web echo of `Cascade#tick`. New `/state` route returns `{version, done}`; the server pumps before answering *any* request, so a poll or a descend both see the current graph. The client tracks its open columns, polls `/state` ~700ms, and on a version bump **re-fetches every open column in place** — so a column grows new items and an auto-mode column re-resolves its tab as the phase moves (pinned tabs preserved). A pulsing "● live" badge; "✓ session complete" stops the poll on `done`. **No threads/SSE** — true to the single-writer posture (the `EventLog` thread-safety + SSE belong with the real async producer). Non-live path byte-identical (`feed` nil ⇒ `live?` false ⇒ no pump, `LIVE=false`). 6 specs (injected clock: growth, phase flip, done, `/state`); server-verified the column grows + auto flips reviewer at t≈6s. |
| `be4b56c` | **14** — **content tabs (file source · git diff · run output)**. A node's *contents* become a facet beside its relations: `SourceMode` (a file's text, numbered + bounded), `GitDiffMode` (a `Commit` → `git show --stat -p`, bounded), `OutputMode` (a `TestRun`/`LogLine` → its captured `:output`, falling back to the summary line). Each `applies?` guards its tab, so it only shows when there's real content — a demo node whose path isn't on disk just doesn't get `source`. **Derived views, never folded into the graph** (file bytes/diffs are volatile rendering against the live fs/git, not substrate). I/O lives in the providers (`Filesystem.read_lines` w/ size+encoding guard, `Git.show`). Resolver `POLICY`: `source` on file types, `gitdiff` auto on `Commit`, `output` on `TestRun`/`LogLine`, new `Doc`/`File` entries. Web client colors diff `+`/`-`/`@@`/meta lines and scrolls content both axes. AgentSession s1 enriched with real test/log output. Same Mode machinery → the TUI gets the tabs too. 10 specs; server-verified all three. |
| `597c712` | **13** — **second front-end: web**. `Web::Serializer` (a renderer peer: same `Panel`/`Node` data → plain JSON-able Hashes, geometry ignored — the point being the contract is the *data*); `Web::App` (the consumer the serializer lacked: a node id → its panel + the **resolver-ranked modes**, via the *same* `ModeResolver` the TUI drives, so browser/terminal agree on tabs+auto by construction; one stateful `Workspace` held across calls = descend-as-you-go); `Web::Server` (dependency-free raw-`TCPServer` HTTP — no webrick/rack, matching the hand-rolled TUI; pure `respond(method,path,query)` router split from the socket loop so routing is socket-free testable; `/` serves an inline columns client (HTML/CSS/JS, ROOT_ID patched in), `/panel?id=&mode=` serves the JSON it fetches to render + descend). `hcol json [node]` (the contract on stdout) + `hcol serve [node] [--port]`. pty-free-verified: browser descends README→…, phase drives the session's auto mode to `reviewer`, 404 on unknown node. 15 new specs. |
| `5a39f66` | **12b** — **richer detail + full-width dock**. The selected item's detail (a diff facet's **hunk**, a details facet's edge breakdown) now renders in a **full-width dock below the cascade** (`CascadeText#dock_lines`, separator + clamp to `DOCK_MAX`, body height reserves it) — readable, not clipped to a narrow column. The right **preview column** is a navigational peek of the descend target (auto mode, `details`-facet fallback so a leaf isn't empty). Diff bodies live on the `ProposedChange` node (`properties[:hunks]`); s1 carries representative hunks (a real agent/diff provider would fill them for real). |
| `1357ea5` | **12** — **dynamic interface: agent phase drives the modes**. The auto mode follows what the agent is *doing*. A session's phase (exploring/editing/testing/debugging/reviewing) lives as a `:phase` property on the `Session` node, set by re-emitting it (an event — survives replay, shows in the inspector); `SessionContext` reads it. `ModeResolver` floats `PHASE_PREFERENCE` modes to the head, filtered by `Mode#applies?` (editing can't force `diff` onto a `SourceFile`), `:details` always kept. `Cascade` Frame gains `pinned`; `rebuild!` re-resolves *non-pinned* frames against the current phase (auto follows) and refreshes their node, while a Tab/`i`-pinned frame stays. `AgentSession` s1 emits a phase timeline (editing→testing@4s→reviewing@5.5s) by re-emitting the node. pty-verified: a descended change frame flips diff→reviewer live as the agent moves editing→testing. |
| `d6c70d2` | **11** — **dynamic interface: context-driven mode tabs**. The lens stops being one global toggle and becomes a *function of where you are*: a `ModeResolver` (keyed on node type; `session:` seam reserved for goal/phase biasing) returns a **ranked list of modes** per node — head = auto, rest = the tabs (resolver-ranked, not all-lenses). A `Mode#panel(node,ws,now) → Panel` (a rendering split into sections of headings/lines + focusable `items`); `LensMode` = the lensed column as a panel, `DetailFacet` = the inspector as a panel (the `i` modal retired — details is a tab now), `DiffFacet` = the first *renderer-carrying* facet (a `ProposedChange` as a changeset: files+churn, focus ★, ✓ status, each file descendable). `Cascade` Frame = `{node, modes, tab, cursor, panel}`; nav runs over `panel.items` (any facet); `Tab`/`r` cycle a column's modes, `i` jumps to details, `[`/`]` floor lens panels. Each column can be on a different mode at once. pty-verified on the live session. |
| `35a0a41` | **10** — **sessions index + contextual inspector**: `sessions_graph(now:)` adds a `Sessions` index node with `HAS_SESSION` to every session (one `session_events` builder drives the live script, the frozen `build`, and the index); `hcol explore/walk sessions`, plus `--live` (the newest session streams as you descend, `live_key:` leaves it a shell). `Renderers::Detail` = the inspector: node identity/props + the edge(s) relating it + the confidence math to each observation (reliability = base × decay × lens-mix, noisy-OR vs deterministic pin) + the lens score. TUI `i` inspects the selected entry; `hcol inspect <node\|path>` inspects a node in the round (all in/out edges). Session list is alphabetical, not newest-first (recency doesn't separate non-decaying structure edges) — noted follow-up. |
| `40aa07f` | **9** — **live event log (path a + option B)**: `EventLog` = append-only source of truth (seq/version/since/replay); `Graph` is a projection folded from it, and is **log-backed** (observe/add_node record when a log is attached, `apply_*` folds without re-recording, so the 5 pull providers are unchanged). `AgentSession` is one timed script: `build` folds it whole (frozen), `Feed` releases events as their time arrives (live). `Cascade#tick(elapsed)` releases due events + rebuilds; the `TUI` live loop waits on `IO.select` and repaints only when the column grew (no idle flicker; non-live path byte-identical). `hcol walk session --live` — the cascade grows under the walker (pty-verified). Producer is a wall-clock-polled script (single-writer, deterministic), not a thread. `:retract` event kind designed-in but deferred. |

## 4. File map (`lib/hcolumns/`)

```
identity.rb        {scheme,key} -> obj:<hash>   (cross-source sameness is a SAME_AS edge, not a merge)
evidence.rb        7 kinds in two modes: deterministic (structure → 1.0, verifiable) vs probabilistic
                   (human .95/agent .7/behavior .6/convention .55/history .5/inference .3) + decay half-life
observation.rb     the primitive providers append; reliability(now,mix): 1.0 if deterministic, else
                   decay·kind_reliability·mix (capped <1)
node.rb            graph node (type, identity, properties)
edge.rb            DERIVED fold: confidence = noisy-OR 1−∏(1−rᵢ)^weightᵢ (a deterministic obs pins it to
                   1.0; probabilistic accrues), recency, maturity (deterministic|human ⇒ confirmed)
graph.rb           nodes + edge projection; observe()/add_node() record to an optional log then
                   apply_*(); apply_* fold without recording (the replay path); edges_from/into
event_log.rb       append-only source of truth: append/version/since/fold/project(replay). Graph is
                   a projection folded from it; four event kinds — :node, :observe, :flag (interaction),
                   :turn (a marker partitioning the log into agent turns; ordinals + membership derived
                   from log order at fold time, never stored) (:retract designed-in, deferred)
flag_store.rb      the accreting on-disk log for human judgments: each flag appends one JSONL line
                   to .hcolumns/flags.jsonl, replay() folds them into the next session's graph.
                   Flags-only by design — provider observations re-derive from the world; persisting
                   them would double-fold probabilistic confidence on reload
persistence.rb     JSONL on disk: dump(log,io)/load(io) one event per line; root_id = first :node.
                   Codec round-trips what JSON drops — Symbols ($sym / plain object for all-symbol keys /
                   $map pair-list for mixed keys) and Time ($time via to_r). Node/Observation <-> Hash.
                   line_for/parse_line/eof_line = the per-line seam shared with the tail/producer
tail_reader.rb     consumer of an out-of-process producer: follows an append-only JSONL log a separate
                   process writes, folding new lines into a projection as they land. Buffers a partial
                   trailing line; eof -> done?. Duck-types Feed (release/log/done?) — no mutex (the file
                   is the only shared state; the in-memory log stays single-writer)
log_producer.rb    the producer: replays a timed [{after:,kind:,payload:}] script into a JSONL log in
                   real wall-clock time (injected clock/sleeper for deterministic tests), then an eof
                   marker. `hcol produce session f.jsonl` in one terminal, `walk f.jsonl --live` in another
agent_bridge.rb    the REAL producer (hc-gzj): a neutral agent vocabulary (edit/phase/test/log/done
                   + turn/usage/transcript/task/request)
                   -> Persistence events on an append-only log. Agent-agnostic; a thin external hook
                   feeds it. Stateless per call (a hook = a fresh process): the Session/Agent/Change
                   spine is deterministic from the session key, so any process emits edges referencing
                   it; header written once (log empty). Shapes mirror AgentSession; edits are real
                   fs.path nodes (unify with fs/git/ruby/beads). `hcol bridge --log f.jsonl <cmd|stdin>`.
                   Thin Claude-Code glue: templates/agent_bridge_hook.rb (shipped; `hcol init` installs
                   it + the skill into any repo — hcolumns runs it in place, so no copy drifts)
providers/transcript.rb
                   the CONTEXT stratum (hc-33x): a Claude Code transcript -> cost-ranked ContextBlock
                   nodes. Cost = tokens x (1.25 + 0.1 x resident) — cache-weighted, because a re-read
                   bills at 0.1x and wire volume overstates the bill ~8x. A turn is one API ROUND-TRIP
                   (message.id), not one transcript entry — entries repeat a response's usage, which
                   inflated everything 2.1x until 30b. Text NEVER enters the graph: a line pointer +
                   read-back on demand (the content-tab precedent), so a 2.8MB transcript costs KBs.
providers/context_advice.rb
                   the DICTIONARY (hc-bnh): rules -> Suggestion nodes on the blocks that cost most,
                   ranked by saving, emitted as :inference (advice is a claim; bad advice sinks). Every
                   rule carries its measured share; three plausible rules are deliberately ABSENT and
                   specced as such, because measurement said they fire on nothing.
llm_task_runner.rb the RUNNER (hc-4s4): Request (intent, immutable) -> LLMTask (execution, a state
                   machine). `outstanding` asks the GRAPH which requests have no task, so replay can't
                   re-fire work. Strategy seam: Echo (double — the lifecycle is testable with no LLM)
                   / TmuxClaudeCode (default).
strategies/tmux_claude_code.rb
                   drives a real Claude Code in a tmux pane you can attach to. Input = bracketed paste
                   from a file (hugel3's path; send-keys mangles multi-line). Completion = the spawned
                   agent's own Stop hook writing a task-scoped log — an EVENT, which neither hugel3 nor
                   gastown had. Scraping is used ONLY for readiness (wrong costs a retry) and never for
                   completion (wrong costs a truncated answer).
initializer.rb     `hcol init`: materializes templates/{agent_bridge_hook.rb,SKILL.md} into a repo's
                   .claude/ and MERGES the four hook events into its settings.json (idempotent by hook
                   filename; a customized hook is .bak'd; unparseable settings.json refuses rather
                   than clobbers). The live-session stratum is a gem feature, not an hcolumns one.
tuner.rb           evidence math: score = w_conf·confidence + w_recency·recency; floor + evidence_mix
lens.rb            base engine: tuner + relation_weights + optional scope; score/visible?/admits?/
                   with_floor; name→class registry (preset/cycle). Base IS the neutral :default lens
lenses/            one file per lens type (subclass overrides declarative class-level config):
  reviewer_lens.rb      strict floor + structure/human up, history/inference down
  explorer_lens.rb      low floor + history/inference up, freshness weighted
  git_lens.rb           lift commits/branches/authorship/co-change, dim files (fugitive-style)
  filesystem_lens.rb    mirror of git: lift containment/defs/pairs, dim history (also a pattern demo)
column.rb          ColumnEntry / ColumnGroup / Column   (entry score/confidence come from the lens)
column_builder.rb  outgoing edges -> lens scope+floor filter -> grouped by relation -> total order
workspace.rb       graph + providers + a swappable lens; column_for() expands lazily; the pull seam
panel.rb           what a column generalizes to: a Panel = sections of headings/display lines +
                   focusable items (the cursor's index space); PanelItem(target_id, maturity, glyph,…)
mode.rb            Mode#panel(node,ws,now)->Panel + a name->mode registry. LensMode = lensed column as
                   a panel; DetailFacet = inspector as a panel (items = the node's edges); DiffFacet =
                   a ProposedChange as a changeset (the first renderer-carrying facet)
content_modes.rb   content facets (a node's contents, not relations; derived views, not graph-folded):
                   SourceMode (file text, numbered/bounded), BlameMode (per-line blame; each line an item
                   -> a CommitFile; materializes those nodes), GitDiffMode (Commit -> full git show, or a
                   CommitFile -> file-scoped diff + ZOOM OUT items), CommitSourceMode (a CommitFile's blob
                   AS OF its commit via git show sha:rel; falls back to sha^ for a deletion commit),
                   OutputMode (TestRun/LogLine -> captured :output), BeadMode (a bead's body: description/design/acceptance/notes, read
                   live from the beads DB via the provider's shared client), TurnsMode (a Session's log
                   partitioned into turns — each turn's touched nodes, walkable; the juggler
                   "View Transaction" idea done as derived provenance). Each applies? gates its tab
                   to real content
mode_resolver.rb   node type -> ranked [Mode] (head = auto). A session's phase floats PHASE_PREFERENCE
                   modes to the head (filtered by Mode#applies?), :details always kept. Keystone of the UI
session_context.rb the session a walk sits in; reads the current phase off the Session node (event-
                   sourced via re-emitting the node). Duck-typed `phase`; nil = no biasing
cascade.rb         Miller traversal: Frame={node,modes,tab,cursor,panel}; nav over panel.items;
                   into/back, next_tab/prev_tab/show_details, adjust_floor (global, lens panels only),
                   preview_panel (auto mode), tick(elapsed) advances the live feed + rebuilds; live?
tui.rb (live)      live loop waits on IO.select(POLL); key → act+repaint, timeout → tick + repaint only
                   if the column grew (no flicker). Tab/r cycle modes, i → details tab, [ ] floor
providers/
  in_memory_fixture.rb  demo coding-workspace graph (golden substrate)
  agent_session.rb      the guiding-star sessions. SESSIONS specs → session_events (one timed builder);
                        build()=frozen single session; Feed.release(elapsed,into:)=live release into an
                        EventLog (drives `walk session --live`); sessions_graph(now:,live_key:)=a Sessions
                        index node + HAS_SESSION per session (drives `walk sessions [--live]`)
  filesystem.rb         CONTAINS, one dir level at a time; skips hidden/.git/node_modules/...
  naming_rules.rb       source<->test PAIR by string transform (heuristic; misses flat spec/ dirs)
  beads.rb              the plan layer: a project's beads (bd/dolt) issue DB as columns. Direct
                        MySQL-wire client (soft dep ruby-mysql; available? gates), endpoint resolved
                        from .beads state (shared-server flag + port files). root → HAS_BEADS → index
                        → HAS_BEAD; deps table → HAS_CHILD/CHILD_OF, BLOCKS/BLOCKED_BY (+ upcased
                        custom kinds) at structure 1.0; metadata file list → TOUCHES @ agent, prose
                        path → TOUCHES @ inference, onto real fs.path nodes. Client duck-type
                        (index/deps_for/issues_by_ids/body) = the spec seam
  git.rb                two-faced: file → CO_CHANGED_WITH/CHANGED_BY; repo root → HAS_BRANCH/HEAD,
                        Branch → POINTS_AT, Commit → PARENT/CHANGED/AUTHORED_BY. Bounded as before.
                        Also: blame(repo,path) (--porcelain, per-line sha+author+summary) + parse_blame;
                        show(repo,sha,path:) scopes a diff to one file; in_repo? (cheap .git walk);
                        commit_node/commit_file_node builders shared with the blame facet
  ruby_code.rb          DEFINES/DEPENDS_ON/REFERENCES via Ripper AST; nested Analyzer walks the
                        sexp keeping a module/class scope stack; lazy cached repo const index
                        (MAX_INDEX_FILES=2000) backs cross-file REFERENCES + DEFINED_IN back-edge
web/                    the second front-end — a renderer peer that emits data, not terminal text:
  serializer.rb         Panel/Node/Section/Item -> JSON-able Hash (symbols/nested props made JSON-safe)
  app.rb                node id (+ optional mode) -> serialized panel + resolver-ranked modes, using the
                        SAME ModeResolver as the TUI; one stateful Workspace held across calls = descend.
                        Optional feed: + clock: makes it LIVE: pump releases due events per request
                        (elapsed = clock−start); version/done? drive the client poll (the web Cascade#tick)
  server.rb             zero-dep raw-TCPServer HTTP. pure respond(method,path,query) router (socket-free
                        testable, pumps a per-request app first) + socket loop; `/` = inline columns client,
                        `/panel?id=&mode=` = JSON, `/state` = {version,done}, `/events` = SSE stream. Two
                        modes: Server.new(app) = one shared app, single-threaded (static / Feed live, /state
                        poll); Server.new(app_factory:, streaming:true) = thread-per-connection, a fresh app
                        (own log tail) per connection = lock-free, and /events pushes {version,done} as the
                        log grows. Client: STREAM flag picks EventSource('/events') over the /state poll
renderers/
  text.rb               single column (maturity glyph, confidence bar, rank reason); fixed width
  detail.rb             the inspector: node identity/props + relating edge(s) + confidence math per
                        observation (base×decay×mix, noisy-OR/pin) + lens score. entry() (TUI i) / node() (CLI)
  cascade_text.rb       side-by-side panels (tab strip per column) + a full-width bottom dock for the
                        selected item's detail (hunk/breakdown); viewport-aware render(width:,height:):
                        clip to rightmost fitting columns, grow to fill, reserve dock rows, vertical clamp
tui.rb                  interactive driver (raw mode, arrows/hjkl, r/[/], q/Esc/Ctrl-C; CR+LF on paint);
                        reads winsize each paint (floored vs 0×0), repaints live on SIGWINCH
cli.rb                  explore / walk / nodes / help; --role/--floor/--strict lens flags; real path
                        -> indexed (filesystem+naming+git+ruby); else demo selector
```

(repo root also: `install.sh` idempotent build+install; `exe/hcol` runs from source.)

## 5. What works today

```sh
bundle install
bundle exec rspec                 # 127 examples
./install.sh                      # build + install the hcol gem (idempotent); -s skips tests

# demo graph (in-memory fixture)
./exe/hcol explore                # column for src/orders.rb
./exe/hcol explore repo/          # CONTAINS (folder-style) column
./exe/hcol nodes

# real filesystem + git + ruby, indexed lazily
./exe/hcol walk .                 # interactive cascade (arrows/hjkl; r cycle lens, [ ] floor, q quit)
./exe/hcol explore lib/hcolumns/cascade.rb   # CHANGED_BY + CO_CHANGED_WITH + DEFINES/REFERENCES
./exe/hcol explore .              # repo root: CONTAINS + HAS_BRANCH + HEAD (the git entrypoint)

# lenses — same graph, different surface
# per-line blame (vim-fugitive style): open a file, Tab to `blame`, descend a line
./exe/hcol walk lib/hcolumns/cli.rb          # Tab to the `blame` tab; each line → the commit that touched it
                                             # descend a line → file-scoped diff (Tab → `commitsource`: the file AS OF
                                             #   that commit) → "full commit" row zooms out

./exe/hcol explore . --role git              # lift commits/branches, dim files
./exe/hcol explore lib/hcolumns/cascade.rb --role reviewer   # strict: structure-first, weak edges hidden
./exe/hcol explore . --role explorer --floor 0.6             # speculative + a confidence floor

# flags — your judgment as events; biases rank, never confidence; persists across walks
./exe/hcol flag Gemfile.lock down     # sink it in every column (⚑down, bar unchanged)
./exe/hcol flag AGENTS.md exclude     # hide it from lens columns (details facet still shows it)
./exe/hcol flag AGENTS.md clear       # the undo — last flag wins
./exe/hcol walk .                     # + - x u flag the selection live; .hcolumns/flags.jsonl accretes

# beads — the project's issue DB as columns (needs the shared dolt server; bd dolt start)
./exe/hcol explore .              # …now also HAS_BEADS → the beads (hc) index
./exe/hcol walk .                 # descend into a bead: children/blockers/TOUCHES (⚑ status glyph), Tab → `bead` body
./exe/hcol explore . --role planner          # the plan facet: lift beads/deps, dim code/filesystem noise
./exe/hcol explore lib/hcolumns/cli.rb --role planner   # reverse walk: TOUCHED_BY → the beads that name this file
./exe/hcol walk . --role planner             # index column leads with HAS_READY (bd ready) then HAS_BLOCKED, HAS_BEAD

# the web front-end — same columns, in a browser (zero runtime deps)
./exe/hcol json src/orders.rb                # the node's panel + ranked modes as JSON (the data contract)
./exe/hcol serve .                           # GET / = columns client, /panel?id=&mode= = JSON; --port N
./exe/hcol serve session                     # the agent-session route, walkable in a browser; phase drives auto mode

# persistence — the mound persists (JSONL snapshot + reload)
./exe/hcol save session /tmp/s1.jsonl        # dump the session's event log to disk (one event per line)
./exe/hcol walk /tmp/s1.jsonl                # reload it: the graph re-projects from the log, walkable
./exe/hcol json /tmp/s1.jsonl                # …reloaded phase (:reviewing) still drives the auto mode -> reviewer

# real async producer — two processes meeting only at the file (no threads, no mutex)
./exe/hcol produce session /tmp/live.jsonl   # terminal 1: a separate process appends events in real time
./exe/hcol walk /tmp/live.jsonl --live       # terminal 2: tail it — the cascade grows as lines land
./exe/hcol serve /tmp/live.jsonl --live      # …or in a browser (phase drives the auto mode live)

# real agent bridge — an actual agent's actions, in a neutral vocab (hc-gzj)
./exe/hcol bridge --log /tmp/live.jsonl turn Fix the parser        # a turn boundary (ordinals derived at fold)
./exe/hcol bridge --log /tmp/live.jsonl edit lib/hcolumns/cli.rb   # ProposedChange TOUCHES a real fs.path node
./exe/hcol bridge --log /tmp/live.jsonl test start bundle exec rspec  # TestRun in :running (◐), visible mid-flight
./exe/hcol bridge --log /tmp/live.jsonl test ok bundle exec rspec  # …re-emits the SAME node ✓ passed (latest fold wins)
./exe/hcol bridge --log /tmp/live.jsonl phase reviewing            # re-emits the Session :phase (drives modes)
./exe/hcol walk /tmp/live.jsonl          # the Session's `turns` tab: each turn's touched nodes, walkable
# a thin Claude Code hook feeds these automatically — cp .claude/settings.json.example .claude/settings.json,
# then `hcol serve .hcolumns/live.jsonl --live` and watch THIS session grow in the browser
```

Verified end-to-end (incl. PTY-driven interactive walks of the real repo). On a real file,
git co-change even surfaces source↔test links the naming heuristic misses — multi-source
evidence covering blind spots. The reviewer/git/filesystem lenses visibly reorder and prune the
same column without recompute.

## 6. Load-bearing decisions (recap; full rationale in memory + DESIGN)

- **Property graph is the substrate**; columns are a structured/directed *rendering* of it
  (a "Neo4j browser with structure and direction"). Charris's framing.
- **Event-sourcing decoupled from display.** Columns read a property-graph read-model. MVP
  uses a mutable graph with provenance+confidence on edges (hugel_v2-style). A real event
  log (hugel3-style: append-only + fold + replay) slots underneath *when a feature needs it*
  (agent undo, live/frozen snapshots). Don't pay for it until then; keep the seam.
- **Providers are on-demand / pull.** Protocol: `recognizes?(node)` + `expand(node, graph, now:)`,
  run once per node. Resolves the design's push/pull ambiguity. All future providers inherit this.
- **Injected clock** everywhere (no wall-clock in fold/scoring/decay) → deterministic,
  golden-testable. Tests pin `FIXED_NOW`.
- **Substrate owned by hcolumns**, shaped compatible with the hügel Entry/edge model so a real
  Pile can later be just another provider. Not coupled to Neo4j/Rails. Runs standalone.
- **UI gems (pastel/tty-reader/...) deferred.** Terminal code isolated to `tui.rb` +
  `cascade_text.rb`; the TUI is a probe, not necessarily the final renderer.

## 7. Known limitations / sharp edges

- **Naming rule is heuristic** — lib↔spec transform misses flat `spec/` layouts (e.g. our own repo).
- **Live tail is poll-based, and forgiving-not-bulletproof** — `TailReader` reopens the file each
  `release` and reads from a byte offset (`IO.select` can't truly block on a regular file, so the loops
  still tick at `POLL_INTERVAL`). It buffers a partial trailing line, but does **not** handle log
  *rotation/truncation* (if the file shrinks below the offset it silently reads nothing). Fine for the
  single-writer append-only demo; a real long-running tail would want inotify/rotation handling.
- **Streaming server is thread-per-connection, uncapped** — the file-tail `serve --live` spawns a thread
  per connection (needed so a long-lived `/events` stream doesn't block `/panel`), with no pool/limit, and
  each `/panel` request re-folds the whole log into a fresh projection (lock-free, but O(log) per request).
  Both are fine for a single-user probe; a real deployment would want a thread cap + a shared read-through
  cache. The non-streaming serve (static / `Feed` live) is unchanged: single-threaded, one shared app.
- **The producer is still the demo script** — `hcol produce` replays `AgentSession`'s timed script; a
  *real* external agent appending to the log (via a hook/bridge) is the next step (the transport — a
  file — is already proven). And the pull providers (fs/git/ruby) still don't record into a log, so only
  the agent-session demo is snapshottable/tailable today; a real code walk isn't yet.
- **Beads provider needs a reachable server** — reads want the dolt sql-server up (`bd dolt start`);
  a dead server degrades gracefully (warn + no beads edges) but there's no auto-start. No schema-version
  guard yet (a DB written by a much newer bd could present unknown columns — `deps_for` already hit one
  rename in the wild, `depends_on_id` → `depends_on_issue_id`). Prose path-scraping is a blunt heuristic
  (it will happily TOUCH `.beads/dolt-server.port` if your notes mention it) — honest at `inference` 0.3,
  but a `planner` lens may want to dim it. Index bounded at `MAX_BEADS=200`, no closed-issue paging.
- **Git provider cost** — up to 2 git subprocess calls per file expansion; bounded but not cached.
- **Ruby reference index** — cross-file `REFERENCES` triggers a one-time repo scan (parse every
  .rb, bounded at 2000 files) on first use; cached per Workspace, but the one un-lazy cost here.
  Resolution is by const-name suffix (shortest qname wins) — heuristic, hence `inference` evidence.
- **Ruby provider is Ruby-only** by design — other languages are future sibling providers.
- **Git-structure cost** — expanding the repo root / a commit shells out to git (branches, HEAD,
  per-commit log + name-only); bounded per node, not cached. Repo root only (subdirs don't trigger it).
- **Lens presets are hand-tuned constants** — the floor/mix/relation-weight numbers in each
  `lenses/*.rb` are judgement calls, not learned; expect to tune them as real repos exercise them.
- **Re-lensing rebuilds columns** — `cycle_lens`/`adjust_floor` re-pull every frame from the graph
  (no recompute of evidence, just re-score/regroup); fine at current sizes, watch it if columns grow.
- **No `Rakefile`** — `./install.sh` builds + installs `hcol` (idempotent); `./exe/hcol` runs from source.
- **Glyph display-width** — the cascade adapts to terminal width (clips to the rightmost columns that
  fit, grows to fill, clamps height, repaints on SIGWINCH), but still measures with `String#length`, so
  wide/ambiguous glyphs (CJK, some emoji) can mis-align by a cell. `unicode-display_width` would fix it,
  deferred with the UI gems. The static `Text` renderer (`hcol explore`) is still fixed-width.
- **`homepage` in gemspec is a placeholder**; no `LICENSE` file though gemspec says MIT.

## 8. NEXT UP — open threads

Layers 1–37 are committed and merged to `main`; tree clean, 427 ex green. The backlog lives in **beads** (`bd ready`;
`hcol walk .` → the beads index). What follows is the prose that doesn't fit an issue. **Pick one**
(decide the load-bearing ones *with* Charris first, per [[feedback-discuss-tradeoffs]] — present the
trade-off and a worked use case before recommending).

- **Make the runner survive contact (`hc-4s4`, the live frontier) — the four gaps are now CLOSED
  (layers 33b/33c).** The loop closed in 33/33a and an agent fixed a real bug from a queued request; the
  runner was then hardened against the two failure modes the prior art warned about, plus its two known
  leaks. **Stall detection (33b):** a wedge emits nothing, and absence of a signal isn't a signal, so a
  liveness notion is unavoidable — but NOT gastown's `esc to interrupt` content-grep. `poll` fails a task
  quiet on *both* heartbeats for `STALL_TIMEOUT` (120s): the task log growing (a hook fired — real work)
  *or* tmux's `window_activity` advancing (the pane redrawing, which the Claude TUI does continuously).
  Both are timestamps, same category as file mtime; verified live on tmux 3.6a that `window_activity`
  freezes on silence and advances on output. The log alone was too sparse (Read/Grep and non-test Bash
  emit nothing to it), so `window_activity` covers that blind spot. **Real `stop()` (33b):** was a bare
  `kill-session` (SIGHUPs the pane group — but the agent is exactly what ignores SIGHUP, so children
  leaked); now it captures the pane pid, kills the session, then SIGKILLs the surviving tree leaf-first —
  verified live against a tree that trapped HUP. **Survive-the-shell + orphan reconcile (33c):** `hcol
  run` died with its terminal, stranding finished-on-disk tasks as `running`; rather than daemonize, the
  next `hcol run` calls `reconcile(graph)` — re-adopts every in-flight task (handle rebuilt from the key
  alone) and lets the normal poll loop settle it, with `poll` now checking finished-on-disk *before*
  `alive?` so a completed-but-closed pane reads back as `:done` not a vanished-pane failure — and reaps
  the panes of already-terminal tasks (conservative: only provably-finished sessions, never one a
  concurrent live runner might own). Idempotent throughout, so it's safe under the multi-process model.
  **Durable output channel (33d):** `capture-pane` renders only the VISIBLE grid and cannot read a pane
  that has died — so a long or completed-then-closed session lost its answer. `pipe-pane -o` now streams
  every pane byte to a key-derived file the moment the pane exists; `answer()` prefers that (falling back
  to the live capture, then a log pointer), so the prose is complete AND survives the pane's death — which
  is exactly the dead-pane case reconcile creates. A key-derived path means an ADOPTED task reads the same
  file without re-attaching (a second `-o` would toggle the pipe shut). Cleaning is version-AGNOSTIC (no
  per-vendor chrome matrix — the gastown trap): strip ANSI, resolve `\r`, collapse consecutive repaint
  dupes, keep the tail. *Still genuinely open here:* **retry is deliberately USER-initiated** (Charris's
  call — a failed/stalled task exposes a re-run affordance rather than auto-retrying); the Request/LLMTask
  split already makes a retry a second task, but nothing surfaces it yet. SIGWINCH was on this list until a
  real run **removed it by measurement**.
- **Dispatch from the UI — the guiding star's last hop: CLOSED (34a/34b/34c, all on `main`).** Scoped
  *with* Charris into two halves so the safe win isn't gated behind the risky one. **Phase A — queue
  from the UI: DONE.** Three affordances land a Request on the bridge log the serve is tailing (the
  browser echo of ask/fix), shown live: an ask box in the header, a "▷ dispatch fix" button on a
  Suggestion, and `/dispatch`+`/ask` endpoints mirroring `/flag` (GET, mutation-as-event). A new
  `Dispatcher` (no HTTP, like `Web::App`) holds the queue logic; the App exposes `dispatch`/`ask`/
  `dispatch_available?`; the ask box shows ONLY when a bridge log is present. Queuing is always-on and
  needs no permission story — a Request is an intent, nothing runs until dispatched (as safe as `hcol
  ask`). Caught a real bug: both `AppSource` wrappers (Locked/Refreshing) forward a FIXED method
  allow-list, so the new methods were invisible until added — now pinned by a regression test. **Phase B —
  execute, isolated, OPT-IN: NEXT.** Decisions locked (Charris): `hcol serve . --dispatch` gates
  execution (plain serve stays a read-only viewer); a dispatch spawns a DETACHED `hcol run --worktree`
  scoped to that request → the agent edits in a `git worktree` on branch `hcol/<key>` → commits there;
  **review-only merge-back** (the branch/diff is surfaced, the human merges — a browser click never
  touches the working tree). **Phase B — execute: DONE (34b/34c).** The detached-process question
  DISSOLVED on contact: `tmux new-session -d` already detaches, so there was never a supervisor to keep
  alive — the real question was only *who polls*, and the answer is the serve does, on the request path,
  the same request-driven model `/state` already uses (no thread, no second writer on the log). `Worktrees`
  gives a checkout per task under `.git/hcolumns/worktrees/<key>` on `hcol/<key>`, keeping the branch on
  cleanup because the commits are the deliverable; `Audit` appends what was asked, what ran, who asked
  (`cli` vs `ui`) and what *git* says changed, beside what the agent claims. `--worktree` on `hcol run`,
  `--dispatch` gating the serve, retry-from-UI and review-only merge-back all landed. **On the permission
  trade (Charris's call):** `--dangerously-skip-permissions` STAYS — an unattended agent can't be gated by
  an interactive approval loop without defeating dispatch — so the compensation is layered and mostly
  preventive: loopback-only serve (no `--host`, now pinned by a spec because adding one would quietly make
  a click remote code execution), opt-in execution, worktree isolation; the audit log covers the rest
  detectively. A worktree is NOT a sandbox and the code says so. A task's branch is now a first-class
  graph node (36, `hc-jm6`). `hc-4s4`.
- **Retry — DONE for the CLI (33e), USER-initiated by decision (Charris's call).** `hcol retry [task-key]`
  re-runs failed work as a fresh SECOND task on the same Request (history isn't rewritten — the failed
  task stays as what happened, and `outstanding` stays satisfied so a later `hcol run` won't also re-fire
  it). No key: every request whose ONLY outcome so far is failure, one retry per request (never once-per-
  failed-task, never one that also has a done/in-flight task). A key: that one, even if it succeeded, since
  the user asked by name. NOTHING auto-retries — the stall detector fails fast so the human sees it and
  *chooses*. **The UI affordance is now DONE too (34c):** a failed task shows `↻ retry` under
  `--dispatch`, still user-initiated, still a fresh second task on the same Request.

- **Sharpen the `debugging` phase — DONE (35).** A `failure` facet foregrounds the failing assertion and
  `PHASE_PREFERENCE[:debugging]` leads with it. Leftover filed as `hc-0s3` (a SourceFile's latest diff).
- **Goal biases *ranking* — DONE (37, `hc-9mi`).** Option A (node + proximity), decided with Charris. Open
  follow-ons: a **lexical anchor source** (option B, rides on `hc-xj4`: bead/prompt text → matching nodes as
  extra anchors — needed because most beads link no files); **ancestor reach** (a dir on the path to a
  goal-touched file only gets its pull once its CONTAINS edges are materialized, so the repo root doesn't yet
  steer you toward `lib/`); auto-goal from a claimed bead (deliberately not done — a goal is said, not inferred).
- **Goal/phase reaching the multi-session index (`hc-8y2`).** The index walk passes `session: nil`; deriving
  "which session am I within" from the trail would let phase biasing apply there too.

- **Persistence — accreting on-disk log (layer 16 follow-on) — PARTLY DONE.** Snapshots (`hcol save`), the
  bridge log (appended live by the hook) and `.hcolumns/flags.jsonl` / `audit.jsonl` all accrete on disk.
  Still open: a real *code* walk's `EventLog` writing per-event to disk (today it is log-backed in memory
  only) — do it when undo (`hc-5pn`) or a frozen snapshot wants it.
- **Undo / `:retract` (`hc-5pn`).** The third event kind is designed-in but unimplemented — append a counter-
  event referencing an observation's seq, recompute just that edge (local; the edge keeps its
  observation list). This is the *other* feature that justified the log (agent reject/undo); it
  also unlocks frozen-snapshot-at-seq-K (fold events `seq ≤ K`).
- **Real async producer — DONE out-of-process (layer 17).** A separate process (`hcol produce`) appends
  to an append-only JSONL log; `TailReader` follows it (`walk/serve --live`). Concurrency is between
  processes, so no mutex was needed — the "thread-safety on `EventLog#append`" this bullet used to
  demand turned out to be avoidable by making the *file* the shared state. **SSE is also DONE (layer 18)**
  — the file-tail serve pushes over `/events`, thread-per-connection, each connection lock-free on its own
  log tail. Remaining follow-ons: a **real external agent** as the producer (a Claude Code hook or a
  small bridge appending events) in place of the demo script; and, if an in-process producer is ever
  genuinely wanted, *that* is when the mutex/thread-safety question returns — deliberately not paid for now.
- **Providers feeding the log — DONE (in memory).** Real walks are log-backed: providers record as they
  expand (`cli.rb` walk/serve build `Graph.new(log: EventLog.new)`).
- **`agent` evidence kind (0.7, ~7d) — confirm the numbers** (`hc-1it`), and whether the action-is-certain /
  claim-is-uncertain split should be first-class (today: verifiable actions → `structure`,
  assertions → `agent`).
- **Newest-first session ordering (`hc-8v4`).** The sessions index is alphabetical: `recency` can't separate
  the `HAS_SESSION` edges because `structure` doesn't decay (recency stays 1.0). Wants a recency
  notion driven by `observed_at` age independent of the decay curve (touches the tuner/Edge#recency);
  adjacent to the "decaying deterministic confidence" knob already in §9.
- **Inspector depth.** `DetailFacet` covers a node + its edges + confidence math. Could grow: the
  full event/seq history behind an edge (now that the log carries it).
- **Auto-mode feel.** Worth living with to judge the default picks (`SourceFile`→`default`,
  `ProposedChange`→`diff`) and the phase→mode mappings, and whether re-descending should remember a
  pinned tab (today it reopens on auto).
- **Deepen the web client (layers 13–15 follow-ons).** Renders, descends, content tabs, grows live
  (layer 15 poll), **and now pushes over SSE** (layer 18, the file-tail serve). Remaining, each localized:
  **shareable cascade state** — encode the trail in the URL so a walk is linkable; **the dock** — the
  client shows `detail`/`reason` but not the full-width hunk dock the TUI has; **pin/Tab parity** — a
  pinned tab survives a live refresh but not yet a re-descend; **SSE for the `Feed` demo** — `serve
  session --live` still polls (the in-memory timeline isn't per-connection projectable); **thread hygiene**
  — the streaming server is thread-per-connection with no cap (fine for a probe, not for many clients).
  None are load-bearing; they deepen the probe. The data contract (`Serializer`) is the part that's locked.
- **Scoping lens / "session-only" lens** — `only:`/`hide:` scope is built but unused by any preset;
  a session lens that dims code-graph noise is now a concrete want.
- **Tune lens preset constants**; **lens label in the static renderer**; **other-language code
  providers** (the ruby_code pattern generalizes) — all still open, lower priority.

## 9. Roadmap beyond (not committed)

- **Persistence** — accreting on-disk log/graph (hügel "the mound persists").
- **Event log underneath** — when agent undo / live+frozen snapshots are wanted (hugel3 pattern).
- **Agent provider** — the guiding star: agent edits/chats/proposed-diffs as observations;
  `proposed_change` as a first-class object; the session reflected in columns.
- **hügel-Pile provider** — read an existing hugel knowledge graph as a source.
- **UI gems** — pastel / tty-reader / unicode-display_width if the terminal becomes a keeper.
- **Graph-scene (neighborhood) view** — the canvas counterpart to columns (DESIGN §7.2).
- **Decaying deterministic confidence** — a future knob: even a verified fact could lose confidence
  as the snapshot ages (the FS may have changed since we last looked). Deferred; for now a fact is 1.0.
- **Re-verification of deterministic facts** — on revisit, re-read the source so confidence stays a
  true reflection of the underlying filesystem (today expansion runs once per node and is cached).
