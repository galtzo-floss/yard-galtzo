# frozen_string_literal: true

require "tmpdir"

RSpec.describe Yard::Galtzo do
  after do
    described_class.instance_variable_set(:@config, nil)
    described_class.instance_variable_set(:@snapshot, nil)
  end

  describe ".config" do
    it "memoizes the loaded config" do
      Dir.mktmpdir do |dir|
        described_class.reload_config!(root: dir, env: {"YARD_GALTZO_WORDMARK" => "Custom Brand"})
        expect(described_class.config.wordmark).to eq("Custom Brand")
        config = described_class.config
        expect(config).to be(described_class.config)
      end
    end
  end

  describe ".reload_config!" do
    it "replaces the config and clears the memoized snapshot" do
      Dir.mktmpdir do |dir|
        first = described_class.reload_config!(root: dir, env: {})
        expect(first).to be_a(Yard::Galtzo::Config)

        described_class.snapshot
        second = described_class.reload_config!(root: dir, env: {"YARD_GALTZO_WORDMARK" => "Reloaded"})
        expect(second.wordmark).to eq("Reloaded")
        expect(described_class.config).to be(second)
      end
    end
  end

  describe ".snapshot" do
    it "memoizes a snapshot loaded from the configured stats file" do
      Dir.mktmpdir do |dir|
        File.write(
          File.join(dir, ".yard-galtzo-stats.json"),
          JSON.generate({"gem_name" => "demo_gem", "documented_version" => "1.0.0"})
        )
        described_class.reload_config!(root: dir, env: {})

        snapshot = described_class.snapshot
        expect(snapshot).to be_a(Yard::Galtzo::StatsSnapshot)
        expect(snapshot.gem_name).to eq("demo_gem")
        expect(described_class.snapshot).to be(snapshot)
      end
    end

    it "returns an empty snapshot when no stats file exists" do
      Dir.mktmpdir do |dir|
        described_class.reload_config!(root: dir, env: {})
        expect(described_class.snapshot).to be_empty
      end
    end
  end
end
