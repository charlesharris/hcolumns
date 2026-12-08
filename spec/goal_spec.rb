# frozen_string_literal: true

require "tmpdir"

# hc-9mi — goal biases ranking (Charris's call: option A). A goal is a node the
# user names (a claimed bead, a request, a file); relevance is graph proximity,
# applied in the lens's opinion layer beside flags. The worked use case: you
# claim a bead, walk into lib/, and the files the bead touches rise — without
# anything hiding and without confidence moving.
RSpec.describe "goal biases ranking (hc-9mi)" do
  def now = FIXED_NOW

  def obs(subject, target, type, kind: :structure, weight: 1.0)
    HColumns::Observation.new(provider: :spec, subject_id: subject.id, target_id: target.id, edge_type: type, weight: weight,
                              evidence_kind: kind, observed_at: now, evidence_summary: "#{type} #{target.name}")
  end

  def node(type, key, name = key, **props)
    HColumns::Node.new(type: type, identity: { scheme: "t", key: key }, properties: { name: name, **props })
  end

  # lib/ holds five files; the bead touches two of them; one more co-changes
  # with a touched file (two hops out). Names are ordered so that, with equal
  # evidence, the alphabetical/neutral order puts the relevant files LAST.
  def build
    g = HColumns::Graph.new
    lib = g.add_node(node(:Directory, "lib"))
    files = %w[a_util b_view c_cli runner tmux].to_h { |n| [n, g.add_node(node(:SourceFile, n))] }
    files.each_value { |f| g.observe(obs(lib, f, :CONTAINS)) }
    bead = g.add_node(node(:Bead, "hc-27q", "hc-27q runners race"))
    g.observe(obs(bead, files["runner"], :TOUCHES, kind: :agent))
    g.observe(obs(bead, files["tmux"], :TOUCHES, kind: :agent))
    g.observe(obs(files["tmux"], files["c_cli"], :CO_CHANGED_WITH, kind: :history))
    [g, lib, bead, files]
  end

  def names(ws, id) = ws.column_for(id, now: now).groups.flat_map(&:entries).map { |e| e.target.name }
  def entry(ws, id, name) = ws.column_for(id, now: now).groups.flat_map(&:entries).find { |e| e.target.name == name }

  it "measures hops from the goal over materialized edges, both directions" do
    g, lib, bead, files = build
    g.flag(node_id: bead.id, level: :goal, at: now)

    expect(g.goal_distance(bead.id)).to eq(0)
    expect(g.goal_distance(files["runner"].id)).to eq(1)
    expect(g.goal_distance(files["c_cli"].id)).to eq(2) # bead → tmux → (co-changed) c_cli
    expect(g.goal_distance(lib.id)).to eq(2)            # bead → runner ← lib (undirected)
    expect(g.goal_distance(files["a_util"].id)).to be_nil # 3 hops (via lib) — out of reach
  end

  it "the worked use case: the bead's files rise to the top of lib/, nothing hides" do
    g, lib, bead, = build
    ws = HColumns::Workspace.new(graph: g)
    before = names(ws, lib.id)

    ws.flag(bead.id, :goal, at: now)
    after = names(ws, lib.id)

    expect(after.first(2)).to contain_exactly("runner", "tmux") # one hop: the strongest pull
    expect(after[2]).to eq("c_cli")                              # two hops: a gentler one
    expect(after).to match_array(before)                         # re-ranked, never filtered
  end

  it "biases ranking only: confidence still reports the untouched evidence" do
    g, lib, bead, = build
    ws = HColumns::Workspace.new(graph: g)
    conf_before = entry(ws, lib.id, "runner").confidence

    ws.flag(bead.id, :goal, at: now)
    moved = entry(ws, lib.id, "runner")
    expect(moved.confidence).to eq(conf_before)
    expect(moved.rank_reason).to include("◎goal+1")
  end

  it "composes with a flag rather than overriding it (a downed file near the goal stays down)" do
    g, lib, bead, files = build
    ws = HColumns::Workspace.new(graph: g)
    ws.flag(bead.id, :goal, at: now)
    ws.flag(files["runner"].id, :down, at: now)

    expect(names(ws, lib.id).first).to eq("tmux")
    expect(entry(ws, lib.id, "runner").score).to be < entry(ws, lib.id, "tmux").score
  end

  it "clears like any flag, and the cached distances follow new edges" do
    g, lib, bead, files = build
    g.flag(node_id: bead.id, level: :goal, at: now)
    expect(g.goal_distance(files["a_util"].id)).to be_nil

    g.observe(obs(bead, files["a_util"], :TOUCHES)) # the bead grows a link
    expect(g.goal_distance(files["a_util"].id)).to eq(1)

    g.flag(node_id: bead.id, level: :clear, at: now)
    expect(g.goal_distance(files["runner"].id)).to be_nil
  end

  # A goal set on a bead you never walked to must still pull: the flag carries a
  # snapshot of its anchor, and the next walk materializes + expands it.
  describe "persistence and materialization" do
    # A provider that knows the bead's TOUCHES only when asked to expand it —
    # the pull model, as the real beads provider behaves.
    class StubBeads
      def initialize(files) = @files = files
      def recognizes?(node) = node.identity[:scheme] == "t" && node.type == :Bead

      def expand(node, graph, now:)
        @files.each do |f|
          graph.observe(HColumns::Observation.new(provider: :stub, subject_id: node.id, target_id: f.id, edge_type: :TOUCHES,
                                                  weight: 1.0, evidence_kind: :agent, observed_at: now))
        end
      end
    end

    it "replays a goal into a fresh walk that never reached the bead, and it still pulls" do
      Dir.mktmpdir do |dir|
        store = HColumns::FlagStore.new(File.join(dir, "flags.jsonl"))
        g1, _lib1, bead1, = build
        HColumns::Workspace.new(graph: g1, flag_store: store).flag(bead1.id, :goal, at: now)

        # Tomorrow: lib and its files, but no bead node and no TOUCHES yet.
        g2 = HColumns::Graph.new
        lib = g2.add_node(node(:Directory, "lib"))
        files = %w[a_util b_view tmux].to_h { |n| [n, g2.add_node(node(:SourceFile, n))] }
        files.each_value { |f| g2.observe(obs(lib, f, :CONTAINS)) }
        ws2 = HColumns::Workspace.new(graph: g2, flag_store: store, providers: [StubBeads.new([files["tmux"]])])

        ws2.replay_flags(now: now)
        expect(g2.node(bead1.id)&.name).to eq("hc-27q runners race") # rebuilt from the snapshot
        expect(names(ws2, lib.id).first).to eq("tmux")
      end
    end

    it "snapshots only scalar properties (bulk stays behind for a provider to re-derive)" do
      n = node(:LLMTask, "k", "task", output: ["a" * 1000], state: :done)
      expect(HColumns::Workspace.anchor_for(n)[:properties]).to eq(name: "task", state: :done)
    end
  end
end
