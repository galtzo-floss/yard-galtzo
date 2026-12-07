# frozen_string_literal: true

require "yaml"

module Yard
  module Galtzo
    class Config
      DEFAULT_CONFIG_FILE = ".yard-galtzo.yml"
      DEFAULT_STATS_FILE = ".yard-galtzo-stats.json"
      DEFAULT_HOME_URL = "https://galtzo.com"
      DEFAULT_WORDMARK = "Galtzo FLOSS"
      DEFAULT_INTERVAL = 5000

      DEFAULT_NAV = [
        { "label" => "Galtzo", "href" => "https://galtzo.com" },
        { "label" => "Docs", "href" => "index.html", "active" => true },
        { "label" => "GitHub", "href" => "https://github.com/galtzo-floss" },
        { "label" => "RubyGems", "href" => "https://rubygems.org/profiles/pboling" },
        { "label" => "Discord", "href" => "https://discord.gg/3qme4XHNKN" }
      ].freeze

      attr_reader :wordmark, :home_url, :nav, :stats_file, :interval, :board_enabled

      def self.load(root: Dir.pwd, env: ENV)
        file_config = load_yaml_file(File.join(root, DEFAULT_CONFIG_FILE))
        new(file_config: file_config, root: root, env: env)
      end

      def self.load_yaml_file(path)
        return {} unless File.file?(path)

        parsed = YAML.safe_load_file(path, permitted_classes: [], aliases: false)
        parsed.is_a?(Hash) ? parsed : {}
      rescue Psych::SyntaxError
        {}
      end

      def initialize(file_config: {}, root: Dir.pwd, env: ENV)
        @root = root
        @wordmark = (env["YARD_GALTZO_WORDMARK"] || file_config["wordmark"] || DEFAULT_WORDMARK).to_s
        @home_url = (env["YARD_GALTZO_HOME_URL"] || file_config["home_url"] || DEFAULT_HOME_URL).to_s
        @nav = normalize_nav(file_config["nav"])
        @stats_file = resolve_stats_file(env["YARD_GALTZO_STATS"] || file_config["stats_file"])
        @interval = Integer(file_config.fetch("interval", DEFAULT_INTERVAL))
        @board_enabled = file_config.fetch("board_enabled", true) != false
      end

      private

      def normalize_nav(raw_nav)
        items = raw_nav.is_a?(Array) && !raw_nav.empty? ? raw_nav : DEFAULT_NAV
        items.filter_map do |item|
          next unless item.is_a?(Hash)

          label = item["label"] || item[:label]
          href = item["href"] || item[:href]
          next if label.to_s.strip.empty? || href.to_s.strip.empty?

          {
            label: label.to_s,
            href: href.to_s,
            active: !!(item["active"] || item[:active])
          }
        end
      end

      def resolve_stats_file(path)
        candidate = path.to_s.strip
        candidate = DEFAULT_STATS_FILE if candidate.empty?
        return candidate if File.absolute_path?(candidate)

        File.expand_path(candidate, @root)
      end
    end
  end
end
