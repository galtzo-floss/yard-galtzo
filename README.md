# yard-galtzo

A public MIT-licensed YARD plugin that applies the shared Galtzo header, compact [`flappy-board`](https://github.com/galtzo-floss/flappy-board) gem statistics strip, and System / Light / Dark theming across generated YARD documentation and navigation frames.

## Features

- **Zero-Node runtime**: Pre-built CSS (`css/yard_galtzo.css`) and JS (`js/yard_galtzo.js`) are packaged inside the RubyGem so consumers generate docs offline without Node.js, npm credentials, or a Svelte toolchain.
- **Shared Galtzo header**: Wordmark, configurable navigation with active state, visible `System / Light / Dark` theme control, and a compact split-flap stats slot below navigation.
- **Full light/dark YARD theming**: System preference applies before scripts run and responds to OS changes; explicit overrides persist per origin and stay synchronized across the main document and same-origin class/method/file navigation iframe.
- **No-JS baseline**: Ordinary links, system colors, and the first stats row render statically in HTML.
- **Version-aware stats snapshots**: Offline-first `.yard-galtzo-stats.json` input distinguishing documented version vs. latest stable release, clearly labeled download counts and snapshot date, and graceful omission of missing metrics.

## Installation

Add `yard-galtzo` to your gem's `Gemfile` or gemspec:

```ruby
gem "yard-galtzo"
```

## Usage

Enable the plugin in `.yardopts`:

```text
--plugin galtzo
```

Or pass it directly on the command line:

```bash
yard doc --plugin galtzo
```

### Coexistence with Other YARD Plugins

`yard-galtzo` uses uniquely named assets (`css/yard_galtzo.css` and `js/yard_galtzo.js`) and extends YARD's `stylesheets` / `javascripts` hooks via `super`, so it coexists cleanly with `yard-fence`, `yard-yaml`, `yard-timekeeper`, `yard-junk`, and `yard-relative_markdown_links`.

### Opt-In Recipe for Galtzo Gems

1. Add `yard-galtzo` to your documentation gemfile (e.g. `gemfiles/modular/documentation.gemfile`):

   ```ruby
   gem "yard-galtzo", github: "galtzo-floss/yard-galtzo", require: false
   # Once published to RubyGems:
   # gem "yard-galtzo", "~> 0.1", require: false
   ```

2. Add `--plugin galtzo` to `.yardopts` alongside existing plugins:

   ```text
   --plugin fence
   -e yard/fence/hoist.rb
   --plugin yaml
   --plugin junk
   --plugin relative_markdown_links
   --plugin galtzo
   ```

3. Generate (or refresh) the gem's offline stats snapshot so the compact board rotates through metrics for this gem only:

   ```bash
   bundle exec yard-galtzo-stats \
     --gem your-gem-name \
     --documented-version 1.0.0 \
     --output .yard-galtzo-stats.json
   ```

4. Run `bundle exec rake yard` (or `bundle exec yard doc`) and commit `.yard-galtzo-stats.json` alongside regenerated `docs/`.

### Configuration (Optional)

Create `.yard-galtzo.yml` in your gem root to customize navigation or stats path:

```yaml
wordmark: Galtzo FLOSS
home_url: https://galtzo.com
stats_file: .yard-galtzo-stats.json
interval: 5000
board_enabled: true
nav:
  - label: Galtzo
    href: https://galtzo.com
  - label: Docs
    href: index.html
    active: true
  - label: GitHub
    href: https://github.com/galtzo-floss
```

Environment overrides: `YARD_GALTZO_STATS`, `YARD_GALTZO_WORDMARK`, `YARD_GALTZO_HOME_URL`.

## Stats Snapshots

Generate or refresh a dated stats snapshot from RubyGems:

```bash
yard-galtzo-stats --gem yard-timekeeper --documented-version 0.2.1 --output .yard-galtzo-stats.json
```

See [docs/STATS_SCHEMA.md](docs/STATS_SCHEMA.md) for the full JSON schema, 30-day download derivation rules, and offline fixture workflow.

## Supported Ruby & YARD Matrix

| Ruby | YARD | Status |
| ---- | ---- | ------ |
| 3.2  | `>= 0.9.34, < 1.0` | Supported (CI) |
| 3.3  | `>= 0.9.34, < 1.0` | Supported (CI) |
| 3.4  | `>= 0.9.34, < 1.0` | Supported (CI) |

## Regenerating Built Assets (Maintainers)

Built assets live in `lib/yard/galtzo/templates/default/fulldoc/html/` and are committed so gem builds require no Node.js. To regenerate them from the pinned `flappy-board` revision in `frontend/package.json`:

```bash
cd frontend
npm install
npm run build
```

See [NOTICE.md](NOTICE.md) for asset provenance and licensing.

## License

Released under the [MIT License](LICENSE.md).
