# Playtest kit: vertical slice (v0.2.0-m2)

Goal: 10–15 people play the slice on their own Android phones before we expand.

The game collects no data. All feedback comes from testers who choose to answer the questions below. Use a form you control (for example Google Forms), or just a chat.

## Who to ask
- Mix: about 5 people who play mobile games a lot, about 5 casual players, and a few who rarely play.
- Testers must be 16 or older, or have a parent's OK. Don't ask testers for any personal data beyond a first name or nickname.

## Build and share
1. Build: `tools/build_apk.sh` produces `build/android/spacehopper-debug.apk`. It is a debug build, so don't use it for the store.
2. Share the APK file directly (Drive link, Signal, etc.). Don't upload it to public sites.
3. The tester must allow "Install unknown apps" for the app they open the file with. Android will warn them, and that's expected for a test build.
4. Requires Android 7+ (arm64). Play in landscape.
5. Later option: a Google Play internal testing track. It needs a Play Console account (one-time 25 USD) and must be approved first.

## Message to send testers
> Hi! I'm making a small space game and need honest feedback. It takes about 15–20 min. Install the APK (Android will warn you that it's from an unknown source, which is normal for a test build), play from New Game as far as you get, then answer a few questions. There's no tracking or ads, and nothing leaves your phone. Please don't share the file. Thanks!

## What to watch (if you can sit next to them)
Don't explain anything; just watch and take notes.
- Where do they hesitate, die, or get lost?
- Do they find the Thermal Plating and understand the heat gate?
- Do they understand the boss (it only takes damage after it charges into a wall)?
- Which planet controls do they pick, and do they find the setting?
- Do they understand route choice, shield, repair and parts?

## Questions (copy into your form)
1. Phone model? (optional)
2. How far did you get? (story / planet / boss beaten / flight / Phobos)
3. Overall fun, 1–5?
4. What was the most fun moment?
5. What was the most annoying or confusing moment?
6. Planet controls, 1–5. Did you try the other scheme in Settings? Which did you prefer?
7. Flight controls (drag, double-tap dash), 1–5?
8. Was anything too hard or too easy? (jumps, crawlers, boss, flight)
9. Did you ever not know what to do or where to go? When?
10. Did text, buttons or icons feel too small, or hard to read?
11. Any bugs, freezes or crashes? What were you doing?
12. Would you play more planets? Why or why not?
13. Anything else?

## After
Add results to `docs/playtest-results.md`: common themes, a top 5 of problems, and quotes. Then decide the next milestone with the user. Don't expand scope before then.
