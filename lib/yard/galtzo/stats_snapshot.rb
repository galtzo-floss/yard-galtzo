# frozen_string_literal: true

require "date"
require "json"

module Yard
  module Galtzo
    class StatsSnapshot
      SCHEMA_VERSION = 1

      attr_reader :schema_version,
        :gem_name,
        :documented_version,
        :snapshot_date,
        :latest_stable_version,
        :latest_stable_release_date,
        :min_ruby_version,
        :lifetime_downloads,
        :downloads_30d,
        :first_release_date,
        :release_count,
        :yard_coverage,
        :rubygems_url

      def self.empty
        new({})
      end

      def self.from_file(path)
        return empty if path.nil? || path.to_s.empty? || !File.file?(path)

        raw = File.read(path, encoding: "UTF-8")
        return empty if raw.strip.empty?

        parsed = JSON.parse(raw)
        return empty unless parsed.is_a?(Hash)

        new(parsed)
      rescue JSON::ParserError, SystemCallError
        empty
      end

      def self.from_hash(hash)
        return empty unless hash.is_a?(Hash)

        new(hash)
      end

      def initialize(attrs = {})
        data = stringify_keys(attrs)
        @schema_version = parse_integer(data["schema_version"]) || SCHEMA_VERSION
        @gem_name = present_string(data["gem_name"])
        @documented_version = present_string(data["documented_version"])
        @snapshot_date = parse_iso_date(data["snapshot_date"])
        @latest_stable_version = present_string(data["latest_stable_version"])
        @latest_stable_release_date = parse_iso_date(data["latest_stable_release_date"])
        @min_ruby_version = present_string(data["min_ruby_version"])
        @lifetime_downloads = parse_non_negative_integer(data["lifetime_downloads"])
        @downloads_30d = parse_non_negative_integer(data["downloads_30d"])
        @first_release_date = parse_iso_date(data["first_release_date"])
        @release_count = parse_non_negative_integer(data["release_count"])
        @yard_coverage = parse_percentage(data["yard_coverage"])
        @rubygems_url = present_string(data["rubygems_url"]) || default_rubygems_url
      end

      def empty?
        to_board_rows.empty?
      end

      def version_matches_latest?
        !documented_version.nil? &&
          !latest_stable_version.nil? &&
          documented_version == latest_stable_version
      end

      def board_label
        if gem_name && snapshot_date
          "#{gem_name} statistics as of #{snapshot_date}"
        elsif gem_name
          "#{gem_name} statistics"
        else
          "Gem statistics"
        end
      end

      # Returns rows formatted for flappy-board: [{ label:, value:, href: }]
      #
      # Labels and values stay short so a row fits one line on a phone.
      # Counts are Integers, so the board can shorten them (12.3K) when narrow.
      def to_board_rows
        rows = []
        href = rubygems_url

        if version_matches_latest?
          rows << build_row("VERSION", "v#{documented_version}", href)
        else
          rows << build_row("DOCS", "v#{documented_version}", href) if documented_version
          rows << build_row("LATEST", "v#{latest_stable_version}", href) if latest_stable_version
        end

        rows << build_row("RELEASE", latest_stable_release_date, href) if latest_stable_release_date
        rows << build_row("DLS", lifetime_downloads, href) if lifetime_downloads
        rows << build_row("30D DLS", downloads_30d, href) if downloads_30d
        rows << build_row("RUBY", min_ruby_version, href) if min_ruby_version
        rows << build_row("SINCE", first_release_date, href) if first_release_date
        rows << build_row("RELEASES", release_count, href) if release_count
        rows << build_row("DOC COV", format("%.1f%%", yard_coverage), href) if yard_coverage

        rows
      end

      def to_h
        {
          "schema_version" => schema_version,
          "gem_name" => gem_name,
          "documented_version" => documented_version,
          "snapshot_date" => snapshot_date,
          "latest_stable_version" => latest_stable_version,
          "latest_stable_release_date" => latest_stable_release_date,
          "min_ruby_version" => min_ruby_version,
          "lifetime_downloads" => lifetime_downloads,
          "downloads_30d" => downloads_30d,
          "first_release_date" => first_release_date,
          "release_count" => release_count,
          "yard_coverage" => yard_coverage,
          "rubygems_url" => rubygems_url
        }.compact
      end

      def to_json(*args)
        JSON.pretty_generate(to_h, *args)
      end

      private

      def build_row(label, value, href)
        row = {"label" => label, "value" => value}
        row["href"] = href if href
        row
      end

      def default_rubygems_url
        return nil unless gem_name

        "https://rubygems.org/gems/#{gem_name}"
      end

      def stringify_keys(hash)
        hash.each_with_object({}) { |(k, v), acc| acc[k.to_s] = v }
      end

      def present_string(value)
        str = value.to_s.strip
        str.empty? ? nil : str
      end

      def parse_integer(value)
        return nil if value.nil? || value == ""

        Integer(value)
      rescue ArgumentError, TypeError
        nil
      end

      def parse_non_negative_integer(value)
        num = parse_integer(value)
        return nil if num.nil? || num.negative?

        num
      end

      def parse_percentage(value)
        return nil if value.nil? || value == ""

        num = Float(value)
        return nil if num.negative? || num > 100.0

        num.round(1)
      rescue ArgumentError, TypeError
        nil
      end

      def parse_iso_date(value)
        str = present_string(value)
        return nil unless str

        Date.iso8601(str[0, 10]).iso8601
      rescue Date::Error
        nil
      end
    end
  end
end
