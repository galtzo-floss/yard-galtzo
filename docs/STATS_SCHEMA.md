# Stats Snapshot Schema (`schema_version: 1`)

`yard-galtzo` reads an offline, dated JSON snapshot (default: `.yard-galtzo-stats.json`, or `YARD_GALTZO_STATS`) to populate the compact `flappy-board` strip in the documentation header.

## Example Snapshot

```json
{
  "schema_version": 1,
  "gem_name": "yard-timekeeper",
  "documented_version": "0.1.0",
  "snapshot_date": "2026-12-06",
  "latest_stable_version": "0.2.1",
  "latest_stable_release_date": "2026-11-20",
  "min_ruby_version": ">= 3.2.0",
  "lifetime_downloads": 12345,
  "downloads_30d": 1234,
  "first_release_date": "2026-01-10",
  "release_count": 6,
  "yard_coverage": 98.5,
  "rubygems_url": "https://rubygems.org/gems/yard-timekeeper"
}
```

## Fields

| Field | Type | Required | Description |
| ----- | ---- | -------- | ----------- |
| `schema_version` | integer | Yes | Currently `1`. |
| `gem_name` | string | Yes | RubyGems name of the current gem. |
| `documented_version` | string | No | Version whose docs are being generated. |
| `snapshot_date` | string (`YYYY-MM-DD`) | No | Date the snapshot was captured. Used to label download counts. |
| `latest_stable_version` | string | No | Latest non-prerelease version on RubyGems. |
| `latest_stable_release_date` | string (`YYYY-MM-DD`) | No | Release date of `latest_stable_version`. |
| `min_ruby_version` | string | No | Minimum Ruby constraint for `documented_version`. |
| `lifetime_downloads` | integer | No | Total RubyGems downloads as of `snapshot_date`. |
| `downloads_30d` | integer | No | Downloads over the prior ~30 days. Omit unless derived from dated history. |
| `first_release_date` | string (`YYYY-MM-DD`) | No | Date of the gem's first release (optional). |
| `release_count` | integer | No | Total published releases (optional). |
| `yard_coverage` | number (`0..100`) | No | YARD documentation coverage percentage (optional). |
| `rubygems_url` | string | No | Link target for board rows (defaults to `https://rubygems.org/gems/<gem_name>`). |

## Semantics & Resilience

- **Current gem only**: The compact YARD header board displays metrics strictly for the gem being documented.
- **Documented vs. latest stable**:
  - When `documented_version == latest_stable_version`, the board shows `VERSION` (`vX.Y.Z (latest)`) and `RELEASED`.
  - When they differ, the board distinguishes `DOCS VERSION` (`vA.B.C`) from `LATEST STABLE` (`vX.Y.Z (YYYY-MM-DD)`).
- **30-day downloads**: `Yard::Galtzo::StatsFetcher` derives `downloads_30d` only when supplied a dated history array (`[{"date": "YYYY-MM-DD", "downloads": N}, ...]`) containing an entry between 25 and 35 days before `snapshot_date` (choosing the entry closest to 30 days). Otherwise `downloads_30d` is omitted.
- **Offline & graceful fallback**: Missing files, malformed JSON, or omitted metrics never fail `yard doc`. An empty snapshot omits the board slot and leaves a clean, usable header.

## Data Sources & Refresh Process

Run `yard-galtzo-stats` from CI or locally when refreshing docs:

```bash
yard-galtzo-stats \
  --gem yard-timekeeper \
  --documented-version 0.2.1 \
  --history path/to/history.json \
  --output .yard-galtzo-stats.json
```

Data is fetched from the public RubyGems API (`/api/v1/gems/<name>.json` and `/api/v1/versions/<name>.json`) with no credentials required.
