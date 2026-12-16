# Monetization - MOCK ONLY

Ads are the revenue plan (decisions.md 2026-12-16). Nothing real is enabled: no SDK, no network, no ad/device ids.

## Structure
- `Monetization` autoload = the only API (rules, caps, ad_free). It shows things through
  `autoload/ad_provider_mock.gd` (`is_busy`, `show_rewarded`, `show_interstitial`, `show_banner`, `hide_banner`,
  signal `finished(completed)`). A real AdMob plugin replaces that one script.
- `ui/ad_mock.gd` = the mock fullscreen overlay.

## Placements (all numbers in `data/balance.tres`, Ads group)
- Interstitial (fullscreen): only after a mission: flight arrival (after the card, before the dock) and boss claim
  (when boarding the ship). Never during play, never on mission 1 of a save, not on tow-backs, skipped when a
  rewarded arrival ad was just watched. Min 180 s since the last one, max 6/day. Mock: "Ad (mock interstitial)",
  Close after a 5 s countdown (no early exit).
- Banner: dock and galaxy map only. Never flight, planet, intro, title, ending. Layout reserves the strip, so it
  covers no button (checked at 16:9 and 20:9). Mock is 200x24 viewport px; the real AdMob banner is 320x50 dp.
- Rewarded (optional, player-initiated): arrival "double RP bonus" (5/day), repair "restore 50% shield" (3/day).
- Remove ads: $2.99 one-time (`Monetization.AD_FREE_PRICE`), Settings. Removes interstitials and banners;
  rewarded ads then grant instantly. Mock: nothing is charged.
- Caps are per calendar day (`GameState.ad_counts`); the mission counter is flag `ad_missions`.

## Fairness
Nothing is gated behind an ad; no loot boxes, energy, timers or pay-to-win. Target age rating 12+.
Purchases later via RevenueCat + Supabase (not now).

## Real AdMob step needs from the user
1. AdMob account, app id (per platform), ad unit ids (banner, interstitial, rewarded).
2. Install a Godot AdMob Android plugin (new addon + export template changes: needs approval).
3. Google UMP consent form for EEA/UK before the first ad request; non-personalised if declined.
4. Privacy policy URL covering ads and consent.
5. Play Data safety: ads collect/share device ids (advertising id) and usage data; iOS privacy labels to match.
6. Test ids during development; real ids only in release builds.
