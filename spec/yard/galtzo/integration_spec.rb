# frozen_string_literal: true

require "open3"
require "tmpdir"
require "fileutils"

RSpec.describe "YARD integration" do
  let(:repo_root) { File.expand_path("../../..", __dir__) }

  def write_fixture_project(dir, include_stats: true)
    FileUtils.mkdir_p(File.join(dir, "lib/demo_gem/nested"))

    File.write(File.join(dir, "README.md"), <<~MD)
      # DemoGem

      Example documentation fixture for `yard-galtzo`.

      | Column | Value |
      | ------ | ----- |
      | Theme  | Light & Dark |

      ```ruby
      DemoGem::Nested::Worker.new.perform("hello")
      ```
    MD

    File.write(File.join(dir, "lib/demo_gem.rb"), <<~RUBY)
      # frozen_string_literal: true

      # Top-level namespace for the fixture gem.
      module DemoGem
      end
    RUBY

    File.write(File.join(dir, "lib/demo_gem/nested/worker.rb"), <<~RUBY)
      # frozen_string_literal: true

      module DemoGem
        module Nested
          # Executes work items.
          #
          # @note Supports both light and dark themes.
          class Worker
            # Perform a unit of work.
            #
            # @param input [String] the payload
            # @return [String] processed output
            def perform(input)
              input.to_s.upcase
            end
          end
        end
      end
    RUBY

    return unless include_stats

    File.write(File.join(dir, ".yard-galtzo-stats.json"), <<~JSON)
      {
        "schema_version": 1,
        "gem_name": "demo_gem",
        "documented_version": "0.1.0",
        "latest_stable_version": "0.2.0",
        "latest_stable_release_date": "2026-11-20",
        "snapshot_date": "2026-12-06",
        "lifetime_downloads": 42000,
        "downloads_30d": 1500,
        "min_ruby_version": ">= 3.2.0"
      }
    JSON
  end

  it "generates themed README, nested class, and standalone list pages with compact board data" do
    Dir.mktmpdir do |dir|
      write_fixture_project(dir, include_stats: true)
      out_dir = File.join(dir, "doc")

      stdout, stderr, status = Open3.capture3(
        {"RUBYLIB" => File.join(repo_root, "lib")},
        RbConfig.ruby, Gem.bin_path("yard", "yard"), "doc",
        "--plugin", "galtzo",
        "--readme", "README.md",
        "--markup", "markdown",
        "--markup-provider", "kramdown",
        "--output-dir", out_dir,
        "lib/**/*.rb",
        chdir: dir
      )

      expect(status.success?).to be(true), "YARD failed:\nSTDOUT:\n#{stdout}\nSTDERR:\n#{stderr}"

      expect(File.file?(File.join(out_dir, "css/yard_galtzo.css"))).to be(true)
      expect(File.file?(File.join(out_dir, "js/yard_galtzo.js"))).to be(true)

      index_html = File.read(File.join(out_dir, "index.html"))
      expect(index_html).to include("yard-galtzo-header")
      expect(index_html).to include("data-galtzo-theme-choice=\"system\"")
      expect(index_html).to include("data-galtzo-theme-choice=\"light\"")
      expect(index_html).to include("data-galtzo-theme-choice=\"dark\"")
      expect(index_html).to include("css/yard_galtzo.css")
      expect(index_html).to include("js/yard_galtzo.js")
      expect(index_html).to include("yard-galtzo-board-fallback")
      expect(index_html).to include(">DOCS<")
      expect(index_html).to include("v0.1.0")
      expect(index_html).to include("\"LATEST\"")
      expect(index_html).to include("\"value\":42000")

      worker_path = File.join(out_dir, "DemoGem/Nested/Worker.html")
      if !File.file?(worker_path) && RUBY_ENGINE == "truffleruby"
        # TruffleRuby 40.0.0 Ripper omits on_sp/on_nl callbacks, shifting YARD's
        # RipperParser character offsets and mangling nested constant filenames
        # (e.g. _20DemoGe/dule_20N/c.html) while still generating a 2-level nested page.
        worker_path = Dir.glob(File.join(out_dir, "*/*/*.html")).first
      end
      expect(worker_path).not_to be_nil, "Expected a 2-level nested class HTML page in #{out_dir}"

      worker_html = File.read(worker_path)
      expect(worker_html).to include("../../css/yard_galtzo.css")
      expect(worker_html).to include("../../js/yard_galtzo.js")
      expect(worker_html).to include("href=\"../../index.html\"")

      %w[class_list.html method_list.html file_list.html].each do |list_page|
        html = File.read(File.join(out_dir, list_page))
        expect(html).to include("css/yard_galtzo.css"), "#{list_page} missing yard_galtzo.css"
        expect(html).to include("js/yard_galtzo.js"), "#{list_page} missing yard_galtzo.js"
        expect(html).to include("yard-galtzo-list"), "#{list_page} missing yard-galtzo-list body class"
        expect(html).to include("localStorage.getItem(\"theme\")"), "#{list_page} missing theme bootstrap"
      end
    end
  end

  it "leaves a clean usable header when no stats snapshot exists" do
    Dir.mktmpdir do |dir|
      write_fixture_project(dir, include_stats: false)
      out_dir = File.join(dir, "doc")

      _stdout, stderr, status = Open3.capture3(
        {"RUBYLIB" => File.join(repo_root, "lib")},
        RbConfig.ruby, Gem.bin_path("yard", "yard"), "doc",
        "--plugin", "galtzo",
        "--readme", "README.md",
        "--output-dir", out_dir,
        "lib/**/*.rb",
        chdir: dir
      )

      expect(status.success?).to be(true), stderr
      index_html = File.read(File.join(out_dir, "index.html"))
      expect(index_html).to include("yard-galtzo-header")
      expect(index_html).not_to include("yard-galtzo-board-slot")
    end
  end

  it "packages into a clean gem that generates fixture docs without Node.js" do
    Dir.mktmpdir do |dir|
      gem_file = File.join(dir, "yard-galtzo-#{Yard::Galtzo::VERSION}.gem")
      gem_home = File.join(dir, "gem_home")
      fixture_dir = File.join(dir, "fixture")
      FileUtils.mkdir_p(fixture_dir)
      write_fixture_project(fixture_dir, include_stats: true)

      _out, err, build_status = Open3.capture3(
        {"SKIP_GEM_SIGNING" => "true", "RUBYOPT" => nil, "BUNDLE_GEMFILE" => nil, "BUNDLE_BIN_PATH" => nil, "BUNDLER_SETUP" => nil},
        "gem", "build", "yard-galtzo.gemspec", "--output", gem_file,
        chdir: repo_root
      )
      expect(build_status.success?).to be(true), "gem build failed: #{err}"

      # Install yard-galtzo into an isolated GEM_HOME using already-installed yard in GEM_PATH
      env = {
        "GEM_HOME" => gem_home,
        "GEM_PATH" => [gem_home, *Gem.path].uniq.join(File::PATH_SEPARATOR),
        "RUBYOPT" => nil,
        "BUNDLE_GEMFILE" => nil,
        "BUNDLE_BIN_PATH" => nil,
        "BUNDLER_SETUP" => nil
      }

      _out, err, install_status = Open3.capture3(
        env, "gem", "install", "--local", "--no-document", "--ignore-dependencies", gem_file
      )
      expect(install_status.success?).to be(true), "gem install failed: #{err}"

      # Strip node/npm and Bundler repo overrides to prove the packaged gem works standalone without Node
      ruby_bin_dir = File.dirname(RbConfig.ruby)
      yard_bin = Gem.bin_path("yard", "yard")
      clean_env = env.merge(
        "PATH" => [File.join(gem_home, "bin"), ruby_bin_dir, "/usr/bin", "/bin"].join(File::PATH_SEPARATOR),
        "RUBYLIB" => nil,
        "RUBYOPT" => nil,
        "BUNDLE_GEMFILE" => nil,
        "BUNDLE_BIN_PATH" => nil
      )

      out_dir = File.join(fixture_dir, "doc")
      stdout, stderr, run_status = Open3.capture3(
        clean_env,
        RbConfig.ruby,
        yard_bin, "doc",
        "--plugin", "galtzo",
        "--readme", "README.md",
        "--output-dir", out_dir,
        "lib/**/*.rb",
        chdir: fixture_dir
      )

      expect(run_status.success?).to be(true), "Packaged gem yard doc failed:\n#{stdout}\n#{stderr}"
      expect(File.file?(File.join(out_dir, "css/yard_galtzo.css"))).to be(true)
      expect(File.file?(File.join(out_dir, "js/yard_galtzo.js"))).to be(true)
      expect(File.read(File.join(out_dir, "index.html"))).to include("yard-galtzo-header")
    end
  end
end
