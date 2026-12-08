# frozen_string_literal: true

LAYOUT_SETUP_FILE = File.expand_path(
  "../../../../../../../lib/yard/galtzo/templates/default/layout/html/setup.rb",
  __dir__
)

# Wrapper module with the galtzo template hooks layered over the default
# YARD layout/html template. `load` with a wrap module gives SimpleCov real
# coverage of the setup file. It must happen exactly once per process,
# because reloading a file resets its coverage counters.
LAYOUT_TEMPLATE_WRAPPER = begin
  parent = YARD::Templates::Engine.template!(
    "layout/html",
    File.join(YARD::ROOT, "..", "templates", "default", "layout", "html")
  )
  wrapper = Module.new
  wrapper.include(parent)
  load(LAYOUT_SETUP_FILE, wrapper)
  wrapper
end

RSpec.describe(LAYOUT_TEMPLATE_WRAPPER) do
  let(:template) do
    Object.new
      .extend(described_class)
      .extend(YARD::Templates::Helpers::HtmlHelper)
  end

  it "appends galtzo assets to the core stylesheet and javascript lists" do
    expect(template.send(:stylesheets)).to include("css/style.css", "css/yard_galtzo.css")
    expect(template.send(:javascripts)).to include("js/jquery.js", "js/yard_galtzo.js")
  end

  describe "galtzo board helpers" do
    let(:board_enabled) { true }
    let(:config) do
      Yard::Galtzo::Config.new(file_config: {"board_enabled" => board_enabled}, env: {})
    end
    let(:snapshot) do
      Yard::Galtzo::StatsSnapshot.new(
        gem_name: "demo",
        documented_version: "1.0.0",
        latest_stable_version: "1.0.0"
      )
    end

    before do
      allow(Yard::Galtzo).to receive_messages(config: config, snapshot: snapshot)
    end

    it "exposes the config and snapshot to templates" do
      expect(template.send(:galtzo_config)).to be(config)
      expect(template.send(:galtzo_snapshot)).to be(snapshot)
    end

    it "returns board rows from the snapshot when the board is enabled" do
      expect(template.send(:galtzo_board_rows).map { |row| row["label"] }).to include("VERSION")
    end

    it "builds an escaped JSON payload for the board" do
      payload = JSON.parse(template.send(:galtzo_board_payload_json))
      expect(payload["label"]).to eq("demo statistics")
      expect(payload["interval"]).to eq(5000)
      expect(payload["rows"]).to be_an(Array)
    end

    context "with the board disabled" do
      let(:board_enabled) { false }

      it "returns no rows" do
        expect(template.send(:galtzo_board_rows)).to be_empty
      end
    end
  end

  describe "#galtzo_board_value" do
    it "groups digits in counts and leaves strings alone" do
      expect(template.send(:galtzo_board_value, 1_234_567)).to eq("1,234,567")
      expect(template.send(:galtzo_board_value, 42)).to eq("42")
      expect(template.send(:galtzo_board_value, "v1.0.0")).to eq("v1.0.0")
    end
  end

  describe "#galtzo_nav_href" do
    it "returns absolute and anchor hrefs unchanged" do
      expect(template.send(:galtzo_nav_href, "https://example.com")).to eq("https://example.com")
      expect(template.send(:galtzo_nav_href, "mailto:hi@example.com")).to eq("mailto:hi@example.com")
      expect(template.send(:galtzo_nav_href, "#anchor")).to eq("#anchor")
      expect(template.send(:galtzo_nav_href, "/root")).to eq("/root")
    end

    it "routes relative hrefs through url_for" do
      allow(template).to receive(:url_for).with("index.html").and_return("resolved/index.html")
      expect(template.send(:galtzo_nav_href, "index.html")).to eq("resolved/index.html")
    end
  end
end
