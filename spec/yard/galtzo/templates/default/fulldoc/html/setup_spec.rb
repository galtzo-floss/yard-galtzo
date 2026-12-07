# frozen_string_literal: true

RSpec.describe "yard-galtzo fulldoc/html template hooks" do
  SETUP_FILE = File.expand_path(
    "../../../../../../../lib/yard/galtzo/templates/default/fulldoc/html/setup.rb",
    __dir__
  )

  # Wrapper module with the galtzo template hooks layered over the default
  # YARD fulldoc/html template. `load` with a wrap module gives SimpleCov real
  # coverage of the setup file. It must happen exactly once per process,
  # because reloading a file resets its coverage counters.
  WRAPPER = begin
    parent = YARD::Templates::Engine.template!(
      "fulldoc/html",
      File.join(YARD::ROOT, "..", "templates", "default", "fulldoc", "html")
    )
    wrapper = Module.new
    wrapper.include(parent)
    load(SETUP_FILE, wrapper)
    wrapper
  end

  it "appends galtzo assets to the full-list stylesheet and javascript lists" do
    # Extend a bare object instead of calling Template.new, because the
    # fulldoc/html template's `init` generates and serializes documentation.
    template = Object.new.extend(WRAPPER)

    expect(template.send(:stylesheets_full_list)).to include("css/full_list.css", "css/yard_galtzo.css")
    expect(template.send(:javascripts_full_list)).to include("js/full_list.js", "js/yard_galtzo.js")
  end
end
