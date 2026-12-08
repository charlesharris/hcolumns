# frozen_string_literal: true

module HColumns
  # Owns a graph and a set of on-demand providers, expanding nodes lazily: a
  # node's neighbors are loaded (providers consulted) only when its column is
  # first requested. This is the pull / on-demand seam — navigating into, or even
  # previewing, a node is what pulls its relations into the graph.
  #
  # A provider is any object responding to:
  #   recognizes?(node)         -> Boolean
  #   expand(node, graph, now:) -> appends nodes + observations for node's neighbors
  #
  # With no providers a Workspace just serves a pre-folded graph (the in-memory
  # fixture demo), so one API covers both eager and lazy sources.
  class Workspace
    attr_reader :graph, :lens

    def initialize(graph: Graph.new, providers: [], lens: Lens.new(name: :default), flag_store: nil)
      @graph = graph
      @providers = providers
      @flag_store = flag_store
      @expanded = {}
      self.lens = lens
    end

    # Swap the lens (the live retune). Only the read-model rebuilds — the graph
    # and what's already been expanded are untouched, so re-lensing is cheap.
    def lens=(new_lens)
      @lens = new_lens
      @builder = ColumnBuilder.new(@graph, lens: new_lens)
    end

    def add_node(node)
      @graph.add_node(node)
    end

    # Flag a node up/down/exclude/clear — the user's ranking judgment, recorded
    # as an event (and persisted, when a store is attached, so it outlives the
    # session). `by` defaults to the local user for attribution in rank reasons.
    def flag(node_id, level, at:, by: nil)
      anchor = level == :goal ? self.class.anchor_for(@graph.node(node_id)) : nil
      payload = @graph.flag(node_id: node_id, level: level, by: by || ENV["USER"] || "user", at: at,
                            anchor: anchor)
      @flag_store&.append(payload)
      materialize_goals(now: at) if level == :goal
      payload
    end

    # Replay persisted flags (a prior session's judgments) into this graph.
    def replay_flags(now: Time.now)
      count = @flag_store ? @flag_store.replay(@graph) : 0
      materialize_goals(now: now)
      count
    end

    # A goal pulls on its NEIGHBOURHOOD (hc-9mi), which only exists once the
    # anchor is expanded — a claimed bead's TOUCHES edges are what put its files
    # one hop away. So every goal anchor is materialized (from the snapshot its
    # flag carries, if the walk never reached it) and expanded up front: the one
    # place the pull model is pre-empted, and only for the nodes the user named.
    def materialize_goals(now:)
      @graph.goal_ids.each do |id|
        unless @graph.node(id)
          snap = @graph.flag_info(id)[:anchor] or next
          add_node(Node.new(type: snap[:type], identity: snap[:identity], properties: snap[:properties] || {}))
        end
        expand(id, now: now) if @graph.node(id)
      end
    end

    # Enough of a node to rebuild it: type, identity and its SCALAR properties
    # (outputs, hunks and other bulk stay behind — a provider re-derives them).
    def self.anchor_for(node)
      return nil unless node

      scalars = node.properties.select { |_, v| v.is_a?(String) || v.is_a?(Symbol) || v.is_a?(Numeric) }
      { type: node.type, identity: node.identity, properties: scalars }
    end

    def node(id)
      @graph.node(id)
    end

    # Lazily expand the node (once), then build its ranked column.
    def column_for(node_id, now:)
      expand(node_id, now: now)
      @builder.build(node_id, now: now)
    end

    # Consult every provider that recognizes the node — exactly once per node, so
    # repeated visits don't re-append observations and inflate confidence.
    def expand(node_id, now:)
      return if @expanded[node_id]

      node = @graph.node(node_id)
      return unless node

      @expanded[node_id] = true
      @providers.each { |provider| provider.expand(node, @graph, now: now) if provider.recognizes?(node) }
    end
  end
end
