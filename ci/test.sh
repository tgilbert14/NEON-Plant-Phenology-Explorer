#!/usr/bin/env bash
# This app's own tests. check.yml runs this after the packages are installed;
# run it yourself with `bash ci/test.sh` before you push.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

# The browser and the server must agree on message names, and the cover page
# must keep its agreed content.
node scripts/check_custom_message_handlers.mjs
node scripts/check_cover.mjs
# A load says "ready" only after the flush that switches tabs, and the picker
# map draws after "change site" (scripts/check_tab_after_load.mjs is the
# browser check).
Rscript --vanilla scripts/test_ui_contracts.R

# The numbers: bundle identity rules and the helper maths.
Rscript --vanilla scripts/test_bundle_identity.R
Rscript --vanilla scripts/test_helpers.R
# The shared climate method: settings, seasons, the stated driver table.
Rscript --vanilla scripts/test_climate.R
# The layer, the table and the weather file are the release's, and Connect
# publishes all three; the message names the file and the fix.
Rscript --vanilla -e 'source("R/climate.R"); climate_ci_check("data", "terrestrial", "greenup_doy")'

# The committed bundles and indexes must be what the committed bundles
# produce. Normalize the bundles and rebuild the indexes in a scratch copy of
# the repo, then compare the bytes of data/ and data-sample/ with the
# committed files. The scratch copy has no manifest writer, so the rebuild
# leaves manifest.json alone (ci/manifest.sh checks it).
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
git ls-files -z | rsync -a --from0 --files-from=- ./ "$work/"
rm -f "$work/scripts/write_manifest.R"
(cd "$work" && Rscript --vanilla scripts/normalize_empty_trends.R && Rscript --vanilla scripts/rebuild_indexes.R)
drift=0
while IFS= read -r f; do
  # The Atlas feed is compared by content below: its sums can differ in the
  # last digits between a Mac and Linux.
  [[ "$f" == data/annual_signals.rds ]] && continue
  if ! cmp -s "$f" "$work/$f"; then
    echo "::error title=Rebuild drift::$f differs from a rebuild of the committed bundles"
    drift=1
  fi
done < <(git ls-files data data-sample)
for f in $(cd "$work" && find data data-sample -type f | sort); do
  git ls-files --error-unmatch "$f" >/dev/null 2>&1 || { echo "::error title=Rebuild drift::the rebuild wrote $f, which is not committed"; drift=1; }
done
[[ "$drift" == 0 ]] || exit 1
Rscript --vanilla scripts/check_annual_signals.R "$work/data/annual_signals.rds" data/annual_signals.rds
echo "rebuild ok: data/ and data-sample/ equal a rebuild of the committed bundles"

# Every site bundle, index, the demo and manifest.json have the schema,
# checksums and package records the app expects.
Rscript --vanilla scripts/verify_bundle.R
