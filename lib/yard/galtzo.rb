# frozen_string_literal: true

require "yard"
require_relative "galtzo/version"
require_relative "galtzo/config"
require_relative "galtzo/stats_snapshot"
require_relative "galtzo/stats_fetcher"

module Yard
  module Galtzo
    TEMPLATES_PATH = File.expand_path("galtzo/templates", __dir__)

    class << self
      def config
        @config ||= Config.load
      end

      def reload_config!(root: Dir.pwd, env: ENV)
        @config = Config.load(root: root, env: env)
        @snapshot = nil
        @config
      end

      def snapshot
        @snapshot ||= StatsSnapshot.from_file(config.stats_file)
      end

      def register!
        YARD::Templates::Engine.register_template_path(TEMPLATES_PATH)
      end
    end
  end
end

Yard::Galtzo.register!
