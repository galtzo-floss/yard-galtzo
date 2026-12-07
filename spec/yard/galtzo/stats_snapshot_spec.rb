# frozen_string_literal: true

require "tempfile"

RSpec.describe Yard::Galtzo::StatsSnapshot do
  describe "#to_board_rows" do
    it "renders matching documented and latest versions with dated download labels" do
      snapshot = described_class.new(
        gem_name: "yard-timekeeper",
        documented_version: "0.2.1",
        latest_stable_version: "0.2.1",
        latest_stable_release_date: "2026-11-20",
        snapshot_date: "2026-12-06",
        lifetime_downloads: 12_345,
        downloads_30d: 1_234,
        min_ruby_version: ">= 3.2.0"
      )

      rows = snapshot.to_board_rows
      expect(rows).to eq([
        { "label" => "VERSION", "value" => "v0.2.1 (latest)", "href" => "https://rubygems.org/gems/yard-timekeeper" },
        { "label" => "RELEASED", "value" => "2026-11-20", "href" => "https://rubygems.org/gems/yard-timekeeper" },
        { "label" => "DOWNLOADS (2026-12-06)", "value" => "12,345", "href" => "https://rubygems.org/gems/yard-timekeeper" },
        { "label" => "30D DOWNLOADS", "value" => "1,234", "href" => "https://rubygems.org/gems/yard-timekeeper" },
        { "label" => "MIN RUBY", "value" => ">= 3.2.0", "href" => "https://rubygems.org/gems/yard-timekeeper" }
      ])
    end

    it "distinguishes documented version from latest stable when they differ" do
      snapshot = described_class.new(
        gem_name: "yard-timekeeper",
        documented_version: "0.1.0",
        latest_stable_version: "0.2.1",
        latest_stable_release_date: "2026-11-20",
        snapshot_date: "2026-12-06"
      )

      rows = snapshot.to_board_rows
      expect(rows.map { |r| [r["label"], r["value"]] }).to eq([
        ["DOCS VERSION", "v0.1.0"],
        ["LATEST STABLE", "v0.2.1 (2026-11-20)"]
      ])
    end

    it "omits unavailable metrics cleanly" do
      snapshot = described_class.new(
        gem_name: "yard-timekeeper",
        documented_version: "0.2.1",
        downloads_30d: nil,
        lifetime_downloads: nil
      )

      expect(snapshot.to_board_rows.map { |r| r["label"] }).to eq(["DOCS VERSION"])
    end

    it "returns an empty array for missing or invalid files without raising" do
      expect(described_class.from_file("/nonexistent/stats.json").to_board_rows).to eq([])

      Tempfile.create(["bad-stats", ".json"]) do |file|
        file.write("{ not json")
        file.flush
        expect(described_class.from_file(file.path).to_board_rows).to eq([])
      end
    end
  end
end
