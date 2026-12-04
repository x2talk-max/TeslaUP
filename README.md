# TeslaUP

TeslaUP shows which Tesla accessory deals are worth buying now (+ BUY) and which to
wait on (− HOLD), by model and year.

- `ios/TeslaUPNative/` – the native SwiftUI iOS app (bundle id `com.teslaup.app`). Build steps: [ios/TeslaUPNative/README.md](ios/TeslaUPNative/README.md).
- `ios/APP_REVIEW_NOTES.md` – notes for App Review.
- `docs/` – the teslaup.shop GitHub Pages site: redirect to the live site, privacy policy, and `deals.json` (the feed the app reads).
- `scripts/export-deals.mjs` – rebuilds `docs/deals.json` and the app's bundled copy from the live site.
- `scripts/refresh-deals.workflow.yml` – optional GitHub Actions job to run the export every 3 hours.

The old Capacitor WebView shell was removed; Apple rejected it under guideline 4.2.
