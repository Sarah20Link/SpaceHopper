# iOS export plan

You can't build or sign iOS apps on Linux. This plan lists what we can prepare here, and what needs a Mac.

## Needs (not owned yet, all need user approval)
- A Mac (Apple silicon) with Xcode, the version Godot 4.8 asks for. It can be borrowed or rented; options: a friend's Mac, a cloud Mac (MacinCloud, about 1 USD/h), or a used Mac mini.
- An Apple Developer Program membership: 99 USD/year, needed for TestFlight and the App Store. Free signing on your own device works without it, for 7 days at a time.
- An iPhone for testing (borrowed is fine). The Simulator in Xcode also works on the Mac.

## Prepare on Linux now (no cost)
1. **Game code:** nothing platform-specific. `Platform.safe_area()` already covers the notch and Dynamic Island, and lifecycle saves already hook `NOTIFICATION_APPLICATION_PAUSED`, which iOS also sends.
2. **Export preset:** add an "iOS" preset in `export_presets.cfg`:
   - bundle id `dev.spacehopper.game`
   - landscape only
   - min iOS version as in the Godot 4.8 default
   - the Team ID stays empty until a developer account exists
3. **Icons:** Godot builds the iOS icon sizes from one 1024x1024 icon without alpha. The Artist makes this together with the Android icon (we don't have a project icon yet).
4. **Launch screen:** a plain navy colour plus the logo. Godot generates the storyboard.
5. **Privacy:** no tracking and no SDKs, so the App Store privacy label is "Data Not Collected" and no ATT prompt is needed. Keep it that way. If rewarded ads ever arrive, the label and ATT need revisiting, and that needs the user's approval.
6. **Age rating:** answer the questionnaire as cartoon/fantasy violence, mild. That likely gives 9+.

## On the Mac (M7, after the playtest)
1. Copy the repo and install Godot 4.8 and its export templates.
2. Export the iOS project from Godot as an Xcode project.
3. Open it in Xcode, set the signing team, and run it on the device and the Simulator.
4. Check:
   - touch and multi-touch
   - the notch and safe area in landscape left and right
   - app-switch pause and save
   - audio after a call interrupts
   - 60 fps on an older iPhone (for example an iPhone 11)
5. Archive and upload to TestFlight for testers.

## Risks
- **No Mac available:** iOS ships later than Android. Android goes first in any case.
- **Rendering:** Godot uses Metal on iOS, while we use GL Compatibility. Test the dithering and the pixel snapping on a device.
