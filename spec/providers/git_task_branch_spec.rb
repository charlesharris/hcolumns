# frozen_string_literal: true

require "tmpdir"
require "fileutils"

# hc-jm6: a dispatched task's work is walkable. The LLMTask reaches the
# `hcol/<key>` branch its worktree committed on, and each commit that branch
# ADDED — the same Branch/Commit nodes the repo walk reaches, so diff, blame and
# history follow the work with no new facets. Asked of git, not of the agent.
RSpec.describe "HColumns::Providers::Git task branch (hc-jm6)" do
  def now = FIXED_NOW

  around do |example|
    Dir.mktmpdir("hcol-taskbranch") do |dir|
      @repo = File.realpath(dir)
      git("init", "-q")
      git("config", "user.name", "Tester")
      git("config", "user.email", "tester@example.com")
      commit(@repo, "a.rb", "base\n", "base")
      git("branch", "-M", "main")
      example.run
    end
  end

  def git(*args, dir: @repo)
    system("git", "-C", dir, *args, out: File::NULL, err: File::NULL) or raise "git #{args.inspect} failed"
  end

  def commit(dir, file, body, message)
    File.write(File.join(dir, file), body)
    git("add", file, dir: dir)
    git("commit", "-q", "-m", message, dir: dir)
  end

  def sha(ref) = `git -C #{@repo} rev-parse #{ref}`.strip

  let(:worktrees) { HColumns::Worktrees.new(repo: @repo) }
  let(:provider) { HColumns::Providers::Git.new(@repo) }
  let(:workspace) { HColumns::Workspace.new(providers: [provider]) }

  def task(key)
    workspace.add_node(HColumns::Node.new(type: :LLMTask, identity: { scheme: "agent.task", key: "live:#{key}" },
                                          properties: { name: "✓ fix it", state: :done, task_key: key }))
  end

  def group(node, relation)
    workspace.column_for(node.id, now: now).groups.find { |g| g.relation == relation }
  end

  # The agent's two commits, made in its worktree exactly as a dispatch would.
  def dispatch_and_commit(key)
    tree = worktrees.ensure(key)
    commit(tree, "a.rb", "fixed\n", "fix a")
    commit(tree, "b.rb", "new\n", "add b")
    tree
  end

  it "links a task to the branch its worktree committed on, with the diffstat in the summary" do
    dispatch_and_commit("k1")
    edge = group(task("k1"), :ON_BRANCH).entries.first

    expect(edge.target.name).to eq("hcol/k1")
    expect(edge.target.properties[:tip]).to eq(sha("hcol/k1"))
    expect(edge.edge.observations.first.evidence_summary).to include("hcol/k1", "2 files changed")
  end

  it "reaches the SAME Branch node the repo walk does (identity unifies)" do
    dispatch_and_commit("k1")
    via_task = group(task("k1"), :ON_BRANCH).entries.first.target

    root = workspace.add_node(HColumns::Providers::Filesystem.node_for(@repo))
    via_repo = group(root, :HAS_BRANCH).entries.map(&:target).find { |b| b.name == "hcol/k1" }
    expect(via_repo.id).to eq(via_task.id)
  end

  it "lists only the commits the branch ADDED, as real Commit nodes" do
    dispatch_and_commit("k1")
    commits = group(task("k1"), :COMMITTED).entries.map(&:target)

    expect(commits.map { |c| c.properties[:subject] }).to contain_exactly("add b", "fix a")
    expect(commits.map(&:type).uniq).to eq([:Commit])
    expect(commits.map { |c| c.properties[:sha] }).to include(sha("hcol/k1"))
    expect(commits.map { |c| c.properties[:repo] }.uniq).to eq([@repo])
  end

  it "keeps the task's commits after the branch is merged (fork point, not merge-base)" do
    dispatch_and_commit("k1")
    git("merge", "-q", "--ff-only", "hcol/k1")
    commit(@repo, "c.rb", "later\n", "later work on main")

    subjects = group(task("k1"), :COMMITTED).entries.map { |e| e.target.properties[:subject] }
    expect(subjects).to contain_exactly("add b", "fix a")
  end

  it "expands a task with no branch (run without --worktree) to nothing" do
    expect(workspace.column_for(task("nope").id, now: now).groups).to be_empty
  end

  it "reports a branch with no commits yet as such" do
    worktrees.ensure("k2")
    t = task("k2")
    expect(group(t, :ON_BRANCH).entries.first.edge.observations.first.evidence_summary).to include("no changes")
    expect(group(t, :COMMITTED)).to be_nil
  end

  describe "the branch's gitdiff facet" do
    let(:mode) { HColumns::GitDiffMode.new }

    it "diffs the WHOLE range a task branch added, from its fork point" do
      dispatch_and_commit("k1")
      branch = group(task("k1"), :ON_BRANCH).entries.first.target
      expect(mode.applies?(branch)).to be(true)

      text = mode.panel(branch, workspace, now: now).sections.flat_map(&:lines).join("\n")
      expect(text).to include("+fixed", "+new", "b.rb")
      expect(text).not_to include("+base")
    end

    it "does not apply to an ordinary branch (no honest fork point)" do
      root = workspace.add_node(HColumns::Providers::Filesystem.node_for(@repo))
      main = group(root, :HAS_BRANCH).entries.map(&:target).find { |b| b.name == "main" }
      expect(mode.applies?(main)).to be(false)
    end
  end
  # The serve re-projects when its probe moves. An agent commits in its WORKTREE,
  # which never touches the main checkout's logs/HEAD — the probe has to watch the
  # task branches' own reflogs or the COMMITTED column would never grow.
  it "moves the serve's refresh probe when an agent commits in its worktree" do
    tree = worktrees.ensure("k3")
    probe = HColumns::CLI.new([]).send(:project_probe, @repo)
    before = probe.call
    commit(tree, "z.rb", "z\n", "agent work")
    expect(probe.call).not_to eq(before)
  end
end
