# frozen_string_literal: true

require_relative "lib/yard/galtzo/version"

Gem::Specification.new do |spec|
  spec.name = "yard-galtzo"
  spec.version = Yard::Galtzo::VERSION
  spec.authors = ["Peter H. Boling"]
  spec.email = ["floss@galtzo.com"]

  spec.summary = "Galtzo shared header, compact flappy-board stats, and light/dark theme for YARD."
  spec.description = "A YARD plugin that applies the shared Galtzo header, compact flappy-board gem stats, and system/light/dark theming across generated YARD documentation and navigation frames."
  spec.homepage = "https://github.com/galtzo-floss/yard-galtzo"
  spec.licenses = ["MIT"]
  spec.required_ruby_version = ">= 3.2.0"

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = "#{spec.homepage}/tree/v#{spec.version}"
  spec.metadata["changelog_uri"] = "#{spec.homepage}/blob/v#{spec.version}/CHANGELOG.md"
  spec.metadata["bug_tracker_uri"] = "#{spec.homepage}/issues"
  spec.metadata["rubygems_mfa_required"] = "true"

  gemspec_root = __dir__
  enumerate_files = lambda do |root|
    Dir.glob(File.join(gemspec_root, root, "**", "*"), File::FNM_DOTMATCH).filter_map do |path|
      next unless File.file?(path) && ![".", ".."].include?(File.basename(path))

      path.delete_prefix("#{gemspec_root}/")
    end
  end

  metadata_files = %w[
    CHANGELOG.md
    LICENSE.md
    NOTICE.md
    README.md
  ].select { |path| File.exist?(File.join(gemspec_root, path)) }

  spec.files = [
    *metadata_files,
    *enumerate_files.call("lib"),
    *enumerate_files.call("exe")
  ]

  spec.bindir = "exe"
  spec.executables = ["yard-galtzo-stats"]
  spec.require_paths = ["lib"]

  spec.add_dependency("yard", ">= 0.9.34", "< 1.0")

  spec.add_development_dependency("kramdown", "~> 2.4")
  spec.add_development_dependency("rake", "~> 13.0")
  spec.add_development_dependency("rspec", "~> 3.13")
end
