# Monetization (M6) - MOCK ONLY

Nothing is enabled. No SDK, no network, no analytics, no ad/device ids; nothing leaves the device.

## What is mocked
- `Monetization` autoload: `can_offer(kind)`, `show_rewarded(kind)`, signals `reward_granted` / `reward_skipped`.
- The "ad" is `ui/ad_mock.gd`: full-screen "Sponsored message (mock)", 3 s countdown, then Close grants the reward.
  Skip before the end (or Android back) = no reward, no cap used.
- `GameState.ad_free` (Settings > "Remove ads (mock purchase)", confirm text says nothing is charged):
  rewards are granted instantly, same daily caps, no overlay.
- Offers (all optional, player-initiated, never at game start, no timers or pressure wording):
  1. Flight arrival card: "Watch a short ad: double this flight's RP bonus" (cap 5/day). The card waits for
     Continue only while this offer is available; otherwise it closes by itself as before.
  2. Dock repair tab: "Watch a short ad: restore 50% shield" (cap 3/day, only if shield < max).
  No offer after a death/tow-back, ever.
- Daily caps: `GameState.ad_day` + `ad_counts` (saved, validated in `from_dict`), reset by calendar date.
  The device clock is trusted (a clock change resets caps; nothing real is at stake).
- Numbers (caps, x2, 50%, 3 s) live in `data/balance.tres` (Ads group).

## Fairness rules
- The game is balanced as if ads do not exist: every reward is a small convenience (a flight bonus is 10 RP,
  a repair can always be paid with iron or RP). Nothing is gated behind an ad.
- No loot boxes, energy, timers, pay-to-win, interstitials, forced or interrupting ads.
- Ad-free gives the same rewards, never more.

## Before any real integration (needs explicit user approval)
- SDK choice (open): Google AdMob, Unity LevelPlay, AppLovin MAX, or none (keep ad-free purchase only).
  Godot needs a community plugin per platform, i.e. a new addon + native build changes.
- Consent: GDPR/EEA via Google UMP (or the SDK's CMP) before the first ad request; UK/US state laws as applicable.
- COPPA / Families Policy / age rating: **open question - target age rating?** (12+ suggested). If the game is
  child-directed or "mixed audience" the Families Program applies: certified ad SDKs only, no personalised ads.
- Privacy policy URL (store requirement) covering ads, consent and data the SDK collects.
- Play Console Data safety form and App Store privacy labels must match the SDK's real behaviour.
- iOS: avoid ATT by serving non-personalised ads only (no tracking, no IDFA request).
- Real purchase for ad-free: Play Billing / StoreKit (or RevenueCat); restore-purchases button required on iOS.

## Open questions for the user
1. Real ads at all, or ad-free-only monetization (cosmetics/donation)?
2. Target age rating (12+?) and whether to join Families.
3. Price for the ad-free unlock.
