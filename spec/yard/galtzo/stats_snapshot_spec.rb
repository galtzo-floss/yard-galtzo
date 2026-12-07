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
        {"label" => "VERSION", "value" => "v0.2.1 (latest)", "href" => "https://rubygems.org/gems/yard-timekeeper"},
        {"label" => "RELEASED", "value" => "2026-11-20", "href" => "https://rubygems.org/gems/yard-timekeeper"},
        {"label" => "DOWNLOADS (2026-12-06)", "value" => "12,345", "href" => "https://rubygems.org/gems/yard-timekeeper"},
        {"label" => "30D DOWNLOADS", "value" => "1,234", "href" => "https://rubygems.org/gems/yard-timekeeper"},
        {"label" => "MIN RUBY", "value" => ">= 3.2.0", "href" => "https://rubygems.org/gems/yard-timekeeper"}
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
      expect(described_class.from_file("/nonexistent/stats.json").to_board_rows).to be_empty

      Tempfile.create(["bad-stats", ".json"]) do |file|
        file.write("{ not json")
        file.flush
        expect(described_class.from_file(file.path).to_board_rows).to be_empty
      end
    end

    it "renders latest stable alone, with and without a release date" do
      with_date = described_class.new(
        gem_name: "demo",
        latest_stable_version: "0.2.0",
        latest_stable_release_date: "2026-11-20"
      )
      rows = with_date.to_board_rows
      expect(rows.map { |r| r["label"] }).to eq(["LATEST STABLE", "RELEASED"])
      expect(rows[0]["value"]).to eq("v0.2.0 (2026-11-20)")

      without_date = described_class.new(latest_stable_version: "0.2.0")
      rows = without_date.to_board_rows
      expect(rows).to eq([{"label" => "LATEST STABLE", "value" => "v0.2.0"}])
    end

    it "shows both versions without a release date when documented lags latest" do
      snap = described_class.new(documented_version: "0.1.0", latest_stable_version: "0.2.0")

      rows = snap.to_board_rows
      expect(rows.map { |r| [r["label"], r["value"]] }).to eq([
        ["DOCS VERSION", "v0.1.0"],
        ["LATEST STABLE", "v0.2.0"]
      ])
    end

    it "labels lifetime downloads without a snapshot date" do
      snap = described_class.new(lifetime_downloads: 12_345)

      rows = snap.to_board_rows
      expect(rows).to eq([{"label" => "LIFETIME DOWNLOADS", "value" => "12,345"}])
    end

    it "renders first release, release count, and yard coverage rows" do
      snap = described_class.new(
        first_release_date: "2020-01-01",
        release_count: 42,
        yard_coverage: 95.0
      )

      rows = snap.to_board_rows
      expect(rows.map { |r| [r["label"], r["value"]] }).to eq([
        ["FIRST RELEASE", "2020-01-01"],
        ["RELEASES", "42"],
        ["YARD COVERAGE", "95.0%"]
      ])
    end
  end

  describe ".from_file" do
    it "loads a valid snapshot hash from disk" do
      Tempfile.create(["stats", ".json"]) do |file|
        file.write(JSON.generate({"gem_name" => "demo", "documented_version" => "1.0.0"}))
        file.flush

        snap = described_class.from_file(file.path)
        expect(snap.gem_name).to eq("demo")
        expect(snap.documented_version).to eq("1.0.0")
      end
    end

    it "returns an empty snapshot for blank or non-hash JSON content" do
      Tempfile.create(["blank-stats", ".json"]) do |file|
        file.write("  \n")
        file.flush
        expect(described_class.from_file(file.path)).to be_empty
      end

      Tempfile.create(["array-stats", ".json"]) do |file|
        file.write(JSON.generate([1, 2]))
        file.flush
        expect(described_class.from_file(file.path)).to be_empty
      end
    end
  end

  describe ".from_hash" do
    it "builds a snapshot from a hash and ignores non-hash input" do
      expect(described_class.from_hash({"gem_name" => "demo"}).gem_name).to eq("demo")
      expect(described_class.from_hash("junk")).to be_empty
    end
  end

  describe "#board_label" do
    it "includes the snapshot date when both gem name and date exist" do
      snap = described_class.new(gem_name: "demo", snapshot_date: "2026-12-06")
      expect(snap.board_label).to eq("demo statistics as of 2026-12-06")
    end

    it "uses only the gem name when no date exists" do
      snap = described_class.new(gem_name: "demo")
      expect(snap.board_label).to eq("demo statistics")
    end

    it "falls back to a generic label without a gem name" do
      expect(described_class.empty.board_label).to eq("Gem statistics")
    end
  end

  describe "#to_h and #to_json" do
    it "serializes a compact hash and pretty JSON" do
      snap = described_class.new(gem_name: "demo", documented_version: "1.0.0", yard_coverage: 95.0)

      hash = snap.to_h
      expect(hash["gem_name"]).to eq("demo")
      expect(hash["documented_version"]).to eq("1.0.0")
      expect(hash["yard_coverage"]).to eq(95.0)
      expect(hash.key?("downloads_30d")).to be(false)

      parsed = JSON.parse(snap.to_json)
      expect(parsed["gem_name"]).to eq("demo")
    end
  end

  describe "attribute parsing" do
    it "normalizes invalid and out-of-range values to nil or defaults" do
      snap = described_class.new(
        schema_version: "abc",
        lifetime_downloads: -5,
        downloads_30d: "junk",
        yard_coverage: "junk",
        snapshot_date: "not-a-date",
        first_release_date: ""
      )
      expect(snap.schema_version).to eq(1)
      expect(snap.lifetime_downloads).to be_nil
      expect(snap.downloads_30d).to be_nil
      expect(snap.yard_coverage).to be_nil
      expect(snap.snapshot_date).to be_nil
      expect(snap.first_release_date).to be_nil

      out_of_range = described_class.new(yard_coverage: 120.0)
      expect(out_of_range.yard_coverage).to be_nil
    end

    it "accepts valid numeric and date values" do
      snap = described_class.new(
        schema_version: 2,
        yard_coverage: 95.0,
        lifetime_downloads: "12345"
      )
      expect(snap.schema_version).to eq(2)
      expect(snap.yard_coverage).to eq(95.0)
      expect(snap.lifetime_downloads).to eq(12_345)
    end
  end
end
