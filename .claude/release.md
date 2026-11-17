# Release config (names only; no secret values)

targets: ios-asc (Android: not wired up yet)
github secrets used by `.github/workflows/ios-testflight.yml`: ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_P8_B64, ENV_PROD_JSON_B64
github variables: none
missing: none known (check with `gh secret list`)
notes:
  - Written by hand when the techne structure was adopted; `release-setup.sh` was not run.
  - The setup already exists and overrides the recipes: tag with `scripts/release_tag.sh <major|minor|patch>` (tags `origin/main`, pushes only the tag); CI builds and uploads to TestFlight. Runbook: `docs/release.md`.
  - The secret is `ASC_KEY_P8_B64`, not the recipe's `ASC_KEY_P8_BASE64`.
  - There is no `scripts/release.sh`; release-manager does not create one.
