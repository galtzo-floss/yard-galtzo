# frozen_string_literal: true

require "tmpdir"

RSpec.describe Yard::Galtzo::Config do
  it "uses sensible Galtzo defaults" do
    Dir.mktmpdir do |dir|
      cfg = described_class.load(root: dir, env: {})
      expect(cfg.wordmark).to eq("Galtzo FLOSS")
      expect(cfg.home_url).to eq("https://galtzo.com")
      expect(cfg.nav.map { |i| i[:label] }).to include("Galtzo", "Docs")
      expect(cfg.stats_file).to eq(File.join(dir, ".yard-galtzo-stats.json"))
      expect(cfg.board_enabled).to be(true)
    end
  end

  it "loads overrides from .yard-galtzo.yml and environment variables" do
    Dir.mktmpdir do |dir|
      File.write(
        File.join(dir, ".yard-galtzo.yml"),
        <<~YAML
          wordmark: Custom Brand
          stats_file: config/stats.json
          nav:
            - label: Home
              href: https://example.com
            - label: API
              href: index.html
              active: true
        YAML
      )

      cfg = described_class.load(root: dir, env: { "YARD_GALTZO_HOME_URL" => "https://example.org" })
      expect(cfg.wordmark).to eq("Custom Brand")
      expect(cfg.home_url).to eq("https://example.org")
      expect(cfg.stats_file).to eq(File.join(dir, "config/stats.json"))
      expect(cfg.nav.map { |i| i[:label] }).to eq(["Home", "API"])
    end
  end
end
