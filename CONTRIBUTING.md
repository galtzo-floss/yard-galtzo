# Contributing to yard-galtzo

## Development Setup

1. Install Ruby `>= 3.2.0` and Bundler.
2. Install Ruby dependencies:

   ```bash
   bundle install
   ```

3. Run the test suite (includes fixture doc generation and a clean packaged-gem install test without Node):

   ```bash
   bundle exec rspec
   ```

## Regenerating Pre-Built Theme Assets

The gem ships compiled CSS and JavaScript in `lib/yard/galtzo/templates/default/fulldoc/html/` so consumers never need Node.js.

To modify header/theme styles (`frontend/src/styles.css`), runtime JS (`frontend/src/main.ts`), or bump the pinned `flappy-board` revision (`frontend/package.json`):

```bash
cd frontend
npm install
npm run build
```

Commit the updated `lib/yard/galtzo/templates/default/fulldoc/html/css/yard_galtzo.css` and `lib/yard/galtzo/templates/default/fulldoc/html/js/yard_galtzo.js` alongside your `frontend/` changes, and update `NOTICE.md` if the pinned `flappy-board` revision changes.
