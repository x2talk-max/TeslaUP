# App Review notes: TeslaUP (native rebuild)

Paste the "Notes" section into App Store Connect → App Review Information → Notes
when resubmitting. Update it as each phase lands (see the phase list at the end).
No account or sign-in is needed to review the app.

## Notes (current build: phase 1)

TeslaUP was rebuilt from scratch as a fully native SwiftUI app in response to the
4.2 / 4.2.2 rejection. It no longer contains a web view or loads a website. All
screens are native SwiftUI; the only web content is the retailer's own page, shown
in Safari (SFSafariViewController) after the user taps "Go now".

What to look at:

1. **Native deal feed.** Launch the app. The Deals screen lists Tesla accessories
   with a native + BUY / − HOLD mark, the lowest price on file, the seller and the
   price movement. Tap the category, model and year chips to filter (for example
   Model Y, 2025), use the search field, or use the sort button (top right) for
   lowest price or biggest cut.
2. **Deal detail with native chart.** Tap any deal. It shows the price, seller,
   the date it was checked, a 90-day price chart drawn with Swift Charts, the
   factors behind the Buy/Hold score, and every seller's price.
3. **Works offline.** Turn on Airplane Mode and relaunch: the last downloaded
   prices are stored on the device and the full feed and detail screens still
   work. Pull down on the list to refresh when back online.
4. **Retailer handoff.** "Go now" opens the seller's product page in Safari. Purchases
   happen on the retailer's site; the app sells nothing itself. Amazon links carry
   our Amazon Associates tag.

## Planned for the resubmission (fill in as they ship)

- My Garage: save your Tesla model and year on the device; the feed shows only parts that fit.
- Watchlist: star deals, stored on the device, available offline.
- Price-drop and Buy alerts: local notifications when a watched item drops below
  your target price or turns Buy (Background App Refresh). Reviewer steps and a
  screen recording of an alert arriving will be added here.
- Home Screen (small, medium) and Lock Screen widgets with the top deal for your car
  and your watched prices.
- Siri and Shortcuts: "Show today's Tesla deals", "Check my TeslaUP watchlist".
- Scan to compare: point the camera at a product barcode to look it up in the deals.
