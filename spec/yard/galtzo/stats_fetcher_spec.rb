# frozen_string_literal: true

RSpec.describe Yard::Galtzo::StatsFetcher do
  subject(:fetcher) { described_class.new }

  let(:gem_data) do
    {
      "name" => "yard-timekeeper",
      "version" => "0.2.1",
      "version_created_at" => "2026-11-20T12:00:00.000Z",
      "downloads" => 15_000,
      "ruby_version" => ">= 3.2.0",
      "project_uri" => "https://rubygems.org/gems/yard-timekeeper"
    }
  end

  let(:versions_data) do
    [
      {
        "number" => "0.3.0.rc1",
        "prerelease" => true,
        "created_at" => "2026-12-01T00:00:00Z",
        "ruby_version" => ">= 3.3.0"
      },
      {
        "number" => "0.2.1",
        "prerelease" => false,
        "created_at" => "2026-11-20T12:00:00Z",
        "ruby_version" => ">= 3.2.0"
      },
      {
        "number" => "0.1.0",
        "prerelease" => false,
        "created_at" => "2026-01-10T08:00:00Z",
        "ruby_version" => ">= 3.1.0"
      }
    ]
  end

  describe "#build_snapshot" do
    it "builds a version-aware snapshot and picks min_ruby_version for the documented version" do
      history = [
        { "date" => "2026-11-06", "downloads" => 13_500 },
        { "date" => "2026-12-01", "downloads" => 14_800 }
      ]

      snapshot = fetcher.build_snapshot(
        gem_name: "yard-timekeeper",
        gem_data: gem_data,
        versions_data: versions_data,
        documented_version: "0.1.0",
        snapshot_date: Date.iso8601("2026-12-06"),
        history: history
      )

      expect(snapshot.documented_version).to eq("0.1.0")
      expect(snapshot.latest_stable_version).to eq("0.2.1")
      expect(snapshot.latest_stable_release_date).to eq("2026-11-20")
      expect(snapshot.min_ruby_version).to eq(">= 3.1.0")
      expect(snapshot.lifetime_downloads).to eq(15_000)
      expect(snapshot.downloads_30d).to eq(1_500)
      expect(snapshot.first_release_date).to eq("2026-01-10")
      expect(snapshot.release_count).to eq(3)
    end

    it "omits downloads_30d when history is missing or outside the 25-35 day window" do
      too_recent = [{ "date" => "2026-12-01", "downloads" => 14_800 }]

      snapshot = fetcher.build_snapshot(
        gem_name: "yard-timekeeper",
        gem_data: gem_data,
        versions_data: versions_data,
        snapshot_date: Date.iso8601("2026-12-06"),
        history: too_recent
      )

      expect(snapshot.downloads_30d).to be_nil
    end
  end
end
