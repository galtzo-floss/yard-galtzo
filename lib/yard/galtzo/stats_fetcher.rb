# frozen_string_literal: true

require "date"
require "json"
require "net/http"
require "uri"
require_relative "stats_snapshot"

module Yard
  module Galtzo
    class StatsFetcher
      RUBYGEMS_API_BASE = "https://rubygems.org/api/v1"
      DEFAULT_WINDOW_MIN_DAYS = 25
      DEFAULT_WINDOW_MAX_DAYS = 35
      TARGET_WINDOW_DAYS = 30

      def initialize(http_get: method(:default_http_get))
        @http_get = http_get
      end

      def fetch(gem_name:, documented_version: nil, snapshot_date: Date.today, history: nil)
        date = snapshot_date.is_a?(Date) ? snapshot_date : Date.iso8601(snapshot_date.to_s)
        gem_data = fetch_json("#{RUBYGEMS_API_BASE}/gems/#{URI.encode_uri_component(gem_name)}.json")
        versions_data = fetch_json("#{RUBYGEMS_API_BASE}/versions/#{URI.encode_uri_component(gem_name)}.json")

        build_snapshot(
          gem_name: gem_name,
          gem_data: gem_data,
          versions_data: versions_data,
          documented_version: documented_version,
          snapshot_date: date,
          history: history
        )
      end

      def build_snapshot(gem_name:, gem_data:, versions_data: [], documented_version: nil, snapshot_date: Date.today, history: nil)
        date = snapshot_date.is_a?(Date) ? snapshot_date : Date.iso8601(snapshot_date.to_s)
        gem_info = gem_data.is_a?(Hash) ? gem_data : {}
        versions = versions_data.is_a?(Array) ? versions_data : []

        stable_versions = versions.select { |v| v.is_a?(Hash) && !v["prerelease"] }
        latest_stable = stable_versions.first
        doc_ver = documented_version || gem_info["version"] || (latest_stable && latest_stable["number"])
        doc_entry = versions.find { |v| v.is_a?(Hash) && v["number"] == doc_ver }

        lifetime_downloads = gem_info["downloads"]
        downloads_30d = derive_downloads_30d(
          current_downloads: lifetime_downloads,
          snapshot_date: date,
          history: history
        )

        release_dates = versions.filter_map { |v| parse_date_prefix(v["created_at"]) }.sort

        StatsSnapshot.new(
          "schema_version" => StatsSnapshot::SCHEMA_VERSION,
          "gem_name" => gem_info["name"] || gem_name,
          "documented_version" => doc_ver,
          "snapshot_date" => date.iso8601,
          "latest_stable_version" => (latest_stable && latest_stable["number"]) || gem_info["version"],
          "latest_stable_release_date" => parse_date_prefix((latest_stable && latest_stable["created_at"]) || gem_info["version_created_at"]),
          "min_ruby_version" => (doc_entry && doc_entry["ruby_version"]) || gem_info["ruby_version"],
          "lifetime_downloads" => lifetime_downloads,
          "downloads_30d" => downloads_30d,
          "first_release_date" => release_dates.first,
          "release_count" => versions.empty? ? nil : versions.length,
          "rubygems_url" => gem_info["project_uri"] || "https://rubygems.org/gems/#{gem_name}"
        )
      end

      def derive_downloads_30d(current_downloads:, snapshot_date:, history:)
        return nil if current_downloads.nil? || !history.is_a?(Array) || history.empty?

        date = snapshot_date.is_a?(Date) ? snapshot_date : Date.iso8601(snapshot_date.to_s)
        candidates = history.filter_map do |entry|
          next unless entry.is_a?(Hash)

          raw_date = entry["date"] || entry[:date]
          raw_dl = entry["downloads"] || entry[:downloads]
          next if raw_date.nil? || raw_dl.nil?

          entry_date = Date.iso8601(raw_date.to_s[0, 10])
          days_ago = (date - entry_date).to_i
          next unless days_ago >= DEFAULT_WINDOW_MIN_DAYS && days_ago <= DEFAULT_WINDOW_MAX_DAYS

          [days_ago, Integer(raw_dl)]
        rescue Date::Error, ArgumentError, TypeError
          nil
        end

        return nil if candidates.empty?

        best_days, baseline = candidates.min_by { |(days_ago, _)| (days_ago - TARGET_WINDOW_DAYS).abs }
        delta = Integer(current_downloads) - baseline
        return nil if delta.negative? || best_days <= 0

        delta
      end

      private

      def fetch_json(url)
        body = @http_get.call(url)
        JSON.parse(body)
      end

      def default_http_get(url)
        uri = URI.parse(url)
        response = Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == "https", open_timeout: 10, read_timeout: 15) do |http|
          request = Net::HTTP::Get.new(uri)
          request["User-Agent"] = "yard-galtzo/#{Yard::Galtzo::VERSION}"
          request["Accept"] = "application/json"
          http.request(request)
        end

        raise "RubyGems API request failed (#{response.code}) for #{url}" unless response.is_a?(Net::HTTPSuccess)

        response.body
      end

      def parse_date_prefix(value)
        return nil if value.nil? || value.to_s.strip.empty?

        Date.iso8601(value.to_s[0, 10]).iso8601
      rescue Date::Error
        nil
      end
    end
  end
end
