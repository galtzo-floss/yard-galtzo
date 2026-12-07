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
        {"date" => "2026-11-06", "downloads" => 13_500},
        {"date" => "2026-12-01", "downloads" => 14_800}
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
      too_recent = [{"date" => "2026-12-01", "downloads" => 14_800}]

      snapshot = fetcher.build_snapshot(
        gem_name: "yard-timekeeper",
        gem_data: gem_data,
        versions_data: versions_data,
        snapshot_date: Date.iso8601("2026-12-06"),
        history: too_recent
      )

      expect(snapshot.downloads_30d).to be_nil
    end

    it "handles a string snapshot_date and malformed input types" do
      snapshot = fetcher.build_snapshot(
        gem_name: "yard-timekeeper",
        gem_data: "not-a-hash",
        versions_data: "not-an-array",
        snapshot_date: "2026-12-06"
      )

      expect(snapshot.gem_name).to eq("yard-timekeeper")
      expect(snapshot.snapshot_date).to eq("2026-12-06")
      expect(snapshot.release_count).to be_nil
      expect(snapshot.first_release_date).to be_nil
      expect(snapshot.latest_stable_version).to be_nil
      expect(snapshot.downloads_30d).to be_nil
      expect(snapshot.rubygems_url).to eq("https://rubygems.org/gems/yard-timekeeper")
    end

    it "ignores invalid created_at dates when collecting release dates" do
      versions = [
        {"number" => "0.2.1", "prerelease" => false, "created_at" => "bogus-date"},
        {"number" => "0.1.0", "prerelease" => false, "created_at" => "2026-01-10T08:00:00Z"}
      ]

      snapshot = fetcher.build_snapshot(
        gem_name: "yard-timekeeper",
        gem_data: gem_data,
        versions_data: versions,
        snapshot_date: Date.iso8601("2026-12-06")
      )

      expect(snapshot.first_release_date).to eq("2026-01-10")
      expect(snapshot.latest_stable_release_date).to be_nil
    end
  end

  describe "#fetch" do
    let(:responses) do
      {
        "https://rubygems.org/api/v1/gems/yard-timekeeper.json" => JSON.generate(gem_data),
        "https://rubygems.org/api/v1/versions/yard-timekeeper.json" => JSON.generate(versions_data)
      }
    end

    it "requests both RubyGems API endpoints and builds a snapshot from a string date" do
      fetcher = described_class.new(http_get: ->(url) { responses.fetch(url) })

      snapshot = fetcher.fetch(gem_name: "yard-timekeeper", snapshot_date: "2026-12-06")

      expect(snapshot.gem_name).to eq("yard-timekeeper")
      expect(snapshot.documented_version).to eq("0.2.1")
      expect(snapshot.latest_stable_version).to eq("0.2.1")
      expect(snapshot.release_count).to eq(3)
    end

    it "accepts a Date snapshot date" do
      fetcher = described_class.new(http_get: ->(url) { responses.fetch(url) })

      snapshot = fetcher.fetch(gem_name: "yard-timekeeper", snapshot_date: Date.iso8601("2026-12-06"))

      expect(snapshot.snapshot_date).to eq("2026-12-06")
    end
  end

  describe "#derive_downloads_30d" do
    it "skips malformed history entries and rescues invalid dates" do
      result = fetcher.derive_downloads_30d(
        current_downloads: 15_000,
        snapshot_date: "2026-12-06",
        history: [
          "junk",
          {"downloads" => 100},
          {"date" => "not-a-date", "downloads" => 100},
          {"date" => "2026-11-06", "downloads" => 13_500}
        ]
      )

      expect(result).to eq(1_500)
    end

    it "returns nil when the baseline exceeds current downloads" do
      result = fetcher.derive_downloads_30d(
        current_downloads: 100,
        snapshot_date: Date.iso8601("2026-12-06"),
        history: [{"date" => "2026-11-06", "downloads" => 150}]
      )

      expect(result).to be_nil
    end

    it "returns nil without usable history" do
      expect(fetcher.derive_downloads_30d(current_downloads: 10, snapshot_date: Date.today, history: "junk")).to be_nil
      expect(fetcher.derive_downloads_30d(current_downloads: nil, snapshot_date: Date.today, history: [])).to be_nil
    end
  end

  describe "#default_http_get" do
    def stub_http_start(response)
      http = instance_double(Net::HTTP)
      allow(http).to receive(:request).and_return(response)
      allow(Net::HTTP).to receive(:start) do |_host, _port, **_kwargs, &block|
        block.call(http)
      end
    end

    it "returns the body for a successful response" do
      success = Net::HTTPSuccess.new("1.1", "200", "OK")
      allow(success).to receive(:body).and_return('{"ok":true}')
      stub_http_start(success)

      body = fetcher.send(:default_http_get, "https://rubygems.org/api/v1/gems/demo.json")
      expect(body).to eq('{"ok":true}')
    end

    it "raises for a non-success response" do
      failure = Net::HTTPNotFound.new("1.1", "404", "Not Found")
      stub_http_start(failure)

      expect {
        fetcher.send(:default_http_get, "https://rubygems.org/api/v1/gems/demo.json")
      }.to raise_error(RuntimeError, /404/)
    end
  end
end
