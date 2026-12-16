# Release checklist: from here to a Play closed test

## You (user) do
1. Create a Google Play developer account ($25 one-time) and complete identity verification (can take days).
2. Create the release keystore and back it up in two places (losing it is bad even with Play App Signing):
   `keytool -genkeypair -v -keystore ~/spacehopper-release.jks -alias spacehopper -keyalg RSA -keysize 2048 -validity 10000`
   Never commit it. Then export the env vars (shell profile, not the repo):
   `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `..._USER` (the alias), `..._PASSWORD`.
3. Create the app in Play Console and enrol in **Play App Signing** (default). Your keystore becomes the upload key.
4. Create an AdMob account, add the Android app, create 3 ad units (banner, interstitial, rewarded). Give the ids to us (or edit them in).
5. Get a developer website (any static host). Host there: the privacy policy (from `docs/privacy-policy.md`, placeholders filled) and `app-ads.txt` (AdMob shows the exact line; the site domain must match the Play store listing developer website).
6. Fill the store listing, Data safety, content rating, target audience from `docs/store/play-listing.md`. Add screenshots (phone, landscape) and a 512x512 icon plus a 1024x500 feature graphic.
7. Upload the AAB to an internal test first, then Closed testing. New personal accounts must run a closed test with **at least 12 testers opted in for 14 continuous days** before applying for production access.

## We (agents) do
- Swap real ad unit ids into the `IDS` dict in `autoload/ad_provider_admob.gd` and the real App ID into project setting `admob/general/android/app_id`. Remove the TEST TODO.
- Fill placeholders in `docs/privacy-policy.md`.
- Build: `tools/build_aab.sh` (fails if keystore env vars missing). Output `build/android/spacehopper-release.aab`.
- Bump `version/code` and `version/name` in the `Android Release` preset for every upload (now 5 / 0.5.0).
- Target SDK: preset leaves it blank, so the Godot 4.8 template default is used (target 36, min 24, compile 36). Play requires target 35+ for new apps (2025 rule); recheck yearly.
- Before RevenueCat ships: update privacy policy, Data safety, and the IARC purchases answer.

## Verify on a real device (release build, not the debug APK)
- Ads: install from the Play internal/closed track; use test device ids in AdMob while testing your own build, never click your own live ads.
- UMP consent form shows in EEA (set a debug geography once) and Settings > Privacy options opens it.
- Interstitial only after a mission, banners only on dock/galaxy map, rewarded grants only on completion.
- 32-bit (armeabi-v7a) and arm64 both run; no crash on first launch, back button, rotate, app switch.
- Save survives app restart; performance steady on a low-end phone.
- Fresh install shows no debug overlays; app name and icon correct.
