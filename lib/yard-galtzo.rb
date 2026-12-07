# frozen_string_literal: true

require_relative "yard/galtzo"
require "version_gem"
require_relative "yard/galtzo/version"

Yard::Galtzo::Version.class_eval do
  extend VersionGem::Basic
end
