# frozen_string_literal: true

require "json"

def stylesheets
  super + %w[css/yard_galtzo.css]
end

def javascripts
  super + %w[js/yard_galtzo.js]
end

def galtzo_config
  Yard::Galtzo.config
end

def galtzo_snapshot
  Yard::Galtzo.snapshot
end

def galtzo_board_rows
  return [] unless galtzo_config.board_enabled

  galtzo_snapshot.to_board_rows
end

def galtzo_board_payload_json
  payload = {
    label: galtzo_snapshot.board_label,
    interval: galtzo_config.interval,
    rows: galtzo_board_rows
  }
  JSON.generate(payload).gsub("</", '<\/')
end

def galtzo_nav_href(href)
  return href if href.start_with?("http://", "https://", "mailto:", "#", "/")

  url_for(href)
end
