# frozen_string_literal: true

module HColumns
  # The property-graph read-model the columns consume: nodes keyed by id, and a
  # derived edge projection keyed by (subject, object, type). Providers feed it by
  # appending observations; the graph folds each into its edge. For layer one this
  # *is* the source of truth (mutable graph + provenance on edges); an event log
  # can slot in underneath later without changing this read interface.
  class Graph
    # An optional EventLog makes this graph log-backed: mutations are recorded as
    # events (source of truth) *and* applied to the projection. With no log it's a
    # plain mutable graph (layer one) — and a projection folded *from* a log is
    # itself log-less (its log is upstream), so folding uses the apply_* path,
    # which records nothing.
    # The vocabulary of human node flags: ranking opinion, folded beside (never
    # into) the evidence. :clear removes a flag (last-flag-wins is the undo).
    # :goal is "this is what I'm working on" (hc-9mi): like :up it is one
    # human judgment on one node, but its bias reaches the node's NEIGHBOURHOOD —
    # see #goal_distance. Mutually exclusive with up/down like any flag level.
    FLAG_LEVELS = %i[up down exclude goal clear].freeze

    # How far a goal's pull reaches, in hops over materialized edges.
    GOAL_HOPS = 2

    def initialize(log: nil)
      @nodes = {}
      @edges = {}
      @flags = {}
      @turns = []
      @log = log
    end

    # Turns folded so far — [{index:, label:, at:, node_ids: []}]. The juggler
    # takeaway (docs/notes/juggler-survey.md #1): a turn is a provenance grouping
    # over the log, derived entirely from the order of :turn markers at fold time.
    attr_reader :turns

    def add_node(node)
      @log&.append(kind: :node, payload: node)
      apply_node(node)
    end

    # Apply a node to the projection without recording it (the replay path).
    def apply_node(node)
      @nodes[node.id] = node
      node
    end

    def node(id)
      @nodes[id]
    end

    def nodes
      @nodes.values
    end

    # Record + fold an observation. The fold itself is apply_observe.
    def observe(observation)
      @log&.append(kind: :observe, at: observation.observed_at, payload: observation)
      apply_observe(observation)
    end

    # Fold an observation into the derived edge projection (no recording). If a
    # turn is open, the observation is stamped with it (a fold-time annotation —
    # see Observation#turn) and its target counts as touched by the turn.
    def apply_observe(observation)
      if (turn = @turns.last)
        observation.turn = turn
        turn[:node_ids] << observation.target_id
      end
      edge = (@edges[observation.key] ||= Edge.new(
        subject_id: observation.subject_id,
        target_id: observation.target_id,
        type: observation.edge_type
      ))
      edge.add(observation)
      self
    end

    # Record + fold a turn marker: everything folded after it (until the next
    # marker) belongs to this turn. Ordinals are assigned here, from fold order —
    # a stateless producer never numbers its own turns.
    def record_turn(label: nil, at: nil)
      payload = { label: label, at: at }
      @log&.append(kind: :turn, at: at, payload: payload)
      apply_turn(payload)
      payload
    end

    # Fold a turn marker into the projection without recording (the replay path).
    def apply_turn(payload)
      @turns << { index: @turns.size + 1, label: payload[:label], at: payload[:at], node_ids: [] }
      self
    end

    # Record + fold the open turn's token usage. The payload carries the turn's
    # running TOTALS, not deltas: the fold is last-word-wins (like :phase), so a
    # stateless producer can re-report at any frequency without double-counting.
    def record_usage(tokens:, at: nil)
      payload = { tokens: tokens, at: at }
      @log&.append(kind: :usage, at: at, payload: payload)
      apply_usage(payload)
      payload
    end

    # Fold usage into the open turn without recording (the replay path). Usage
    # with no turn open has nothing to attach to and is dropped.
    def apply_usage(payload)
      @turns.last[:tokens] = payload[:tokens] if @turns.any?
      self
    end

    # Record + fold a human flag on a node. This is opinion, not evidence: it
    # never touches an edge or its confidence — lenses read it as a score bias
    # (see Lens#bias), so the inspector keeps showing the untouched truth.
    # `anchor` (goals only) is a small snapshot of the node — type, identity,
    # scalar properties — so a later walk can re-materialize a goal it never
    # walked to (a claimed bead, reached only through the beads index).
    def flag(node_id:, level:, by: nil, at: nil, anchor: nil)
      raise ArgumentError, "unknown flag level: #{level.inspect}" unless FLAG_LEVELS.include?(level)

      payload = { node_id: node_id, level: level, by: by, at: at }
      payload[:anchor] = anchor if anchor
      @log&.append(kind: :flag, at: at, payload: payload)
      apply_flag(payload)
      payload
    end

    # Fold a flag into the projection without recording (the replay path).
    # Last flag wins; :clear deletes.
    def apply_flag(payload)
      if payload[:level] == :clear
        @flags.delete(payload[:node_id])
      else
        @flags[payload[:node_id]] = payload
      end
      self
    end

    def flag_of(node_id)
      @flags[node_id]&.fetch(:level)
    end

    def flag_info(node_id)
      @flags[node_id]
    end

    # The nodes currently flagged :goal — the anchors of goal-relevance.
    def goal_ids
      @flags.select { |_, payload| payload[:level] == :goal }.keys
    end

    # Hops from the nearest goal anchor (0 = an anchor itself), or nil when the
    # node is out of reach or no goal is set. Proximity, not text: a claimed
    # bead's TOUCHES edges already point at its files, so "near the goal" is a
    # question the graph can answer (Charris's call — option A; a lexical
    # anchor source can layer on later). Undirected, because relevance doesn't
    # care which way the evidence was recorded (a file is near the bead that
    # touches it). Only MATERIALIZED edges count — the pull model holds.
    def goal_distance(node_id)
      goal_distances[node_id]
    end

    def goal_distances
      anchors = goal_ids
      return {} if anchors.empty?

      # Topology only changes when an edge is added (observations fold into an
      # existing one), so edge count + anchors is a sound cache key.
      key = [@edges.size, anchors]
      return @goal_cache[1] if @goal_cache && @goal_cache[0] == key

      neighbours = Hash.new { |h, k| h[k] = [] }
      @edges.each_value do |edge|
        neighbours[edge.subject_id] << edge.target_id
        neighbours[edge.target_id] << edge.subject_id
      end
      dist = anchors.to_h { |id| [id, 0] }
      frontier = anchors
      1.upto(GOAL_HOPS) do |hop|
        frontier = frontier.flat_map { |id| neighbours.fetch(id, []) }.uniq.reject { |id| dist.key?(id) }
        frontier.each { |id| dist[id] = hop }
      end
      @goal_cache = [key, dist]
      dist
    end

    def edges
      @edges.values
    end

    # Relations pointing *out* from a node — the candidates for its column.
    def edges_from(subject_id)
      @edges.values.select { |e| e.subject_id == subject_id }
    end

    def edges_into(target_id)
      @edges.values.select { |e| e.target_id == target_id }
    end
  end
end
