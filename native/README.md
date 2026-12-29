# Sameer Fitness — native iOS / App Store skeleton

Capacitor shell around the existing web app, plus native Swift for the
things a PWA cannot do: **Dynamic Island / Lock Screen Live Activity rest
timer with interactive buttons, HealthKit, Apple Watch app + complication,
Home/Lock Screen widgets, iCloud/CloudKit sync, and StoreKit 2.**

## Honest status — read first

- This is a **skeleton**, not a built app. There is no `.xcodeproj`, no app
  icon PNG, no signing, and nothing here has been compiled.
- Building, testing on a phone/watch, TestFlight, and App Store submission
  all require a **Mac with Xcode** and an **Apple Developer Program**
  membership ($99/yr). There is no way around that for iOS.
- `../index.html` (the web app) is **not modified** by this skeleton and
  keeps working as the PWA. Wiring the web UI to the native bridge is a
  separate, deliberate step (snippet below).
- All bundle IDs / product IDs are `com.example.*` **placeholders**. Replace
  every one before building (table below; `grep -rn "com.example" native/`).
- The older `../ios-live-activity/` folder is superseded by
  `ios/App/Shared/` + `ios/App/RestTimerWidget/` here. Do not add both to
  Xcode — the type names collide. Keep the old folder as reference only.
- See `../APP-STORE-CHECKLIST.md` for the product-level gap list (privacy
  policy, screenshots, onboarding, brand name, Guideline 4.2, etc.).

## What's here

```
native/
  package.json              Capacitor 7 deps + scripts (copy:web, sync, add:ios, open:ios)
  capacitor.config.ts       appId/appName/webDir, splash/status-bar/notification config
  native-bridge.js          window.SameerNative — safe no-op on plain web
  native-bridge.d.ts        types for the bridge
  scripts/copy-web.mjs      copies web app -> native/www (allowlist; excludes sw.js, hanaa/)
  ios/App/
    Podfile                 reference Podfile (cap add ios generates the real one)
    Shared/                 App + widget targets BOTH
      RestTimerAttributes.swift        ActivityKit attributes/content state
      RestTimerStateStore.swift        App Group snapshot + widget keys
      RestTimerActivityController.swift update/end activity + rest-done notification
      RestTimerIntents.swift           iOS 17 interactive buttons (pause/+15/end, widget start)
    App/                    iPhone app target
      AppDelegate.swift               notifications, WatchConnectivity, CloudKit push hook
      MainViewController.swift        registers the local Capacitor plugins
      Info.plist                      NSSupportsLiveActivities, NSHealth* strings, bg modes
      App.entitlements                HealthKit, App Group, iCloud/CloudKit, push
      PrivacyInfo.xcprivacy           privacy manifest skeleton
      Base.lproj/Main.storyboard      bridge VC (custom class MainViewController)
      Base.lproj/LaunchScreen.storyboard
      Assets.xcassets/AppIcon.appiconset/  (add 1024x1024 no-alpha PNG)
      Plugins/
        RestTimerPlugin.swift         JS: Capacitor.Plugins.RestTimer
        FitnessNativePlugin.swift     JS: Capacitor.Plugins.FitnessNative
      Managers/
        RestTimerManager.swift        Activity.request start/pause/+15/end
        HealthKitManager.swift        auth, save workout/weight, read weight/workouts
        CloudSyncManager.swift        CloudKit private-DB backup record + KV settings
        StoreKitManager.swift         StoreKit 2 products/purchase/restore/entitlements
        PhoneWatchConnectivityManager.swift
    RestTimerWidget/        Widget extension: Live Activity + weekly-minutes widget
      RestTimerWidgetBundle.swift  RestTimerLiveActivity.swift  WeeklyMinutesWidget.swift
      Info.plist  RestTimerWidget.entitlements  PrivacyInfo.xcprivacy
    FitnessWatch Watch App/ watchOS app: SwiftUI UI, WatchConnectivity, HKWorkoutSession
      FitnessWatchApp.swift  ContentView.swift
      WatchConnectivityManager.swift  WatchWorkoutManager.swift
      Info.plist  FitnessWatch.entitlements  Assets.xcassets/
    FitnessWatchWidgets/    watchOS complication (weekly-minutes ring)
      FitnessWatchWidgets.swift  Info.plist  FitnessWatchWidgets.entitlements
```

Deployment targets: **iOS 17.0 / watchOS 10.0** (interactive Live Activity
and widget buttons need iOS 17; ActivityKit alone is 16.1+).

## Placeholders to replace

Pick a real reverse-domain ID you own/control, e.g. `ca.albertahierarchy.fitness`,
then replace consistently:

| Placeholder | Where | Notes |
|---|---|---|
| `com.example.sameerfitness` | capacitor.config.ts, watch Info.plist | iPhone app bundle ID; register in Apple Developer portal |
| `group.com.example.sameerfitness` | all `.entitlements`, `Shared/RestTimerStateStore.swift`, watch widget | App Group; must match character-for-character everywhere |
| `iCloud.com.example.sameerfitness` | `App.entitlements`, `CloudSyncManager.swift` | CloudKit container |
| `com.example.sameerfitness.RestTimerWidget` | Xcode target setting | widget extension bundle ID |
| `com.example.sameerfitness.watchkitapp` | Xcode target setting | watch app bundle ID (must be `<app ID>.watchkitapp`) |
| `com.example.sameerfitness.watchkitapp.FitnessWatchWidgets` | Xcode target setting | watch complication bundle ID |
| `com.example.sameerfitness.pro.*` | `StoreKitManager.swift` | StoreKit product IDs; create in App Store Connect |

Also decide the public app name before creating the App Store Connect record
("Sameer Fitness" is personal — see the checklist).

## Build steps (Mac + Xcode)

Prerequisites: macOS with current Xcode, Node 20+, CocoaPods
(`sudo gem install cocoapods` or `brew install cocoapods`), Apple Developer
account signed in to Xcode (Settings > Accounts).

```bash
cd sameer-fitness-app/native
npm install

# IMPORTANT: `cap add ios` refuses to run while ios/ exists, and this
# skeleton ships ios/ as reference files. Move it aside first, generate
# the real project, then copy the skeleton files into it.
mv ios ios-skeleton
npm run add:ios        # copies web app to www/, runs `cap add ios`
```

Then in Xcode (`npm run open:ios`, opens `ios/App/App.xcworkspace` —
always the **.xcworkspace**, never the .xcodeproj, once pods exist):

1. **Copy skeleton files in.** Drag from `ios-skeleton/App/` into the
   project navigator, matching folders: `App/Managers`, `App/Plugins`,
   `App/MainViewController.swift`, `Shared/`. Choose "Copy items if needed".
2. **Merge, don't overwrite, generated files:**
   - `Info.plist`: add `NSSupportsLiveActivities = YES`,
     `NSHealthShareUsageDescription`, `NSHealthUpdateUsageDescription`,
     `UIBackgroundModes = [remote-notification]` from the skeleton plist.
   - `Main.storyboard`: set the view controller Custom Class to
     `MainViewController` (Module: App) so local plugins register.
   - `AppDelegate.swift`: merge the notification-delegate,
     `PhoneWatchConnectivityManager.shared.activate()`, and StoreKit
     listener lines into the generated file.
   - `Podfile`: the generated one should already match the skeleton
     (platform 17.0 may need bumping). After any Podfile/package.json
     change run `npm run sync`.
   - Add `PrivacyInfo.xcprivacy` to the App target; add the 1024×1024
     no-alpha `AppIcon-1024.png` to the asset catalog.
3. **Signing & Capabilities (App target):** select your Team, set the real
   bundle ID, then add capabilities: **HealthKit**, **App Groups**
   (your group), **iCloud** (CloudKit + your container; tick Key-value
   storage if using settings sync), **Push Notifications**,
   **Background Modes** (Remote notifications). Xcode writes the real
   `.entitlements` file — compare it with the skeleton one.
4. **Widget extension target:** File > New > Target > **Widget Extension**,
   name `RestTimerWidget`, tick **Include Live Activity**. Replace the
   generated Swift with `RestTimerWidget/*.swift` from the skeleton, add
   its `PrivacyInfo.xcprivacy`, set bundle ID, add **App Groups**
   capability (same group). In Build Settings add
   `WIDGET_EXTENSION` to **Swift Active Compilation Conditions**
   (`SWIFT_ACTIVE_COMPILATION_CONDITIONS`) — this compiles the app-only
   notification code out of the extension.
5. **Target membership (critical):** select each file in `Shared/` and, in
   the File Inspector, tick **both App and RestTimerWidget**. Managers and
   Plugins: App only. Widget views: RestTimerWidget only.
6. **Watch app target:** File > New > Target > watchOS > **App**, name
   `FitnessWatch`, companion = App. Replace generated Swift with
   `FitnessWatch Watch App/*.swift`, merge its Info.plist keys
   (`WKCompanionAppBundleIdentifier` = real app ID,
   `WKBackgroundModes = workout-processing`, NSHealth* strings), add
   **HealthKit** + **App Groups** capabilities, add the app icon.
7. **Watch complication:** File > New > Target > watchOS > **Widget
   Extension**, name `FitnessWatchWidgets`, embed in FitnessWatch; use the
   skeleton Swift/plist/entitlements. One line still needed in
   `WatchConnectivityManager.apply(...)`: mirror `weeklyMinutes` into
   `UserDefaults(suiteName:)` group defaults + `WidgetCenter` reload so
   the complication updates (marked in the file header).
8. **Run on a real iPhone** (Dynamic Island needs iPhone 14 Pro or newer;
   the simulator's iPhone 15/16 Pro shows it too). HealthKit and Watch
   flows need real devices for meaningful testing.
9. Delete `ios-skeleton/` once everything is copied and building, or keep
   it out of the app bundle. Never commit `www/`, `Pods/`, `node_modules/`
   (see `.gitignore`).

### Capabilities summary

| Target | Capabilities |
|---|---|
| App | HealthKit, App Groups, iCloud (CloudKit + KV), Push Notifications, Background Modes (remote notifications) |
| RestTimerWidget | App Groups |
| FitnessWatch | HealthKit, App Groups |
| FitnessWatchWidgets | App Groups |

Never link Capacitor/pods into the widget, watch, or complication targets.

### Privacy strings (Info.plist — already in skeleton plists)

| Key | Target | Text (keep specific; vague strings get rejected) |
|---|---|---|
| `NSHealthShareUsageDescription` | App | Reads Apple Watch workouts + body weight so they appear in history/weight graph without manual entry |
| `NSHealthUpdateUsageDescription` | App | Saves workouts/weigh-ins you log to Apple Health for Activity rings |
| `NSHealthShareUsageDescription` | Watch | Reads heart rate/active energy during workouts |
| `NSHealthUpdateUsageDescription` | Watch | Saves watch-recorded workouts to Apple Health |
| `NSSupportsLiveActivities` | App | `YES` — required or `Activity.request` always fails |

No camera/photo/location/contacts strings: the app doesn't use them, and
unused privacy strings invite App Review questions. Add
`NSMotionUsageDescription` only if step/motion detection is added later.

## Service setup (before TestFlight makes sense)

- **CloudKit:** run the app once signed in to iCloud so the development
  schema is created, then in the [CloudKit Console](https://icloud.developer.apple.com)
  verify record type `FitnessBackup` (fields `payloadAsset`, `updatedAt`,
  `schemaVersion`, `deviceName`) and **Deploy Schema to Production**.
  Skipping the deploy is the classic "sync works in TestFlight dev, fails
  for real users" bug. Conflict policy: last-write-wins; the manager
  throws a conflict if the server copy is newer, so the UI can ask first.
- **StoreKit:** App Store Connect > Subscriptions/In-App Purchases: create
  the Pro monthly/yearly/lifetime products with IDs matching
  `StoreKitManager.productIDs`; sign the Paid Applications agreement and
  finish banking/tax or products return empty. Add a StoreKit
  Configuration file in Xcode for local paywall testing. Paywall must show
  price, period, Restore Purchases, and Terms/Privacy links (3.1.2).
- **HealthKit:** no portal setup beyond the capability. Remember read
  denial is invisible to the app (looks like "no data") — design empty
  states for it. Health data must never go to analytics/ads.
- **Push:** only needed for CloudKit silent pushes (and future Live
  Activity push updates). No APNs server is included; a 60-second rest
  timer does not need one — the countdown is rendered by iOS from the
  absolute end time, and the rest-done alert is a local notification.

## Wiring the web app (later, deliberate edit to index.html)

Not done in this skeleton. When ready:

```html
<script src="native-bridge.js"></script> <!-- before the app script -->
```

```js
// Inside startRest(label), after the existing web timer starts:
if (window.SameerNative && SameerNative.isNative()) {
  SameerNative.startRest({
    seconds: 60,
    workoutName: currentWorkoutName(),   // e.g. "Workout A"
    exerciseName: label,
    setLabel: currentSetLabel(),         // e.g. "Set 2 of 2"
  });
}
// Pause / +15 / end buttons: SameerNative.pauseRest() /
// SameerNative.addRestTime(15) / SameerNative.endRest().
// After logging minutes: SameerNative.updateWidgetData({...}) and
// SameerNative.watchSendState({...}).
// Watch setDone events: SameerNative.onEvent(e => { ... }).
```

Watch out for double alerts: the web timer beeps/notifies and the native
side schedules a rest-done local notification. Once wired, let native own
the alert when `isNative()` and keep the web path for the PWA. Also keep
the saved-end-time web timer as the fallback when Live Activities are
disabled (`startRest` resolves `started: false` in that case).

## Testing checklist (device)

- [ ] Check off a set → Live Activity appears; lock phone → countdown
      correct; Dynamic Island compact/expanded/minimal all render.
- [ ] Pause / +15s / Done from Dynamic Island and Lock Screen work with
      the app killed; rest-done notification fires at the adjusted time.
- [ ] Live Activities disabled in Settings → notification-only fallback,
      no crash, web timer still correct.
- [ ] HealthKit: grant → save workout/weight → visible in Apple Health;
      deny read → app shows graceful empty state; Watch workout imports.
- [ ] Watch: state arrives, Set done / +15 / Done reach the phone
      (including queued while unreachable), wrist buzz at rest end,
      workout session records heart rate and saves to Health.
- [ ] Widgets: weekly minutes update after logging; Lock Screen
      accessories render; Start button opens app to next workout.
- [ ] CloudKit: save on phone A, load on phone B; newer-server conflict
      prompts instead of overwriting; signed-out iCloud shows a clear
      message, app fully usable offline.
- [ ] StoreKit (sandbox): products load, purchase unlocks Pro, restore
      works, cancelled/pending handled, renewal/refund via listener.
- [ ] VoiceOver + largest Dynamic Type on native surfaces; dark mode.

## App Store submission reminders

Full list in `../APP-STORE-CHECKLIST.md`. Native-specific: privacy policy
URL + App Privacy label (health/fitness data, on-device/private iCloud),
privacy manifests in every target, 1024 icon, 6.9"/6.5" screenshots,
support URL, age rating, export-compliance (standard encryption only),
TestFlight beta first, and enough native value to clear Guideline 4.2
(Live Activity + HealthKit + Watch + widgets is exactly that). No medical
diagnosis/treatment claims; keep the form-guide disclaimer. If accounts
are ever added, account deletion (5.1.1(v)) and Sign in with Apple rules
apply — neither is in this skeleton.

## Troubleshooting

| Symptom | Likely cause |
|---|---|
| `Activity.request` throws / `started: false` | `NSSupportsLiveActivities` missing, or user disabled Live Activities for the app |
| JS plugin undefined | Main.storyboard custom class not `MainViewController`, or bridge script loaded after app script |
| Widget shows zeros | App Group ID mismatch between entitlements and `RestTimerStateStore.swift`, or `updateWidgetData` never called |
| Interactive buttons do nothing | `Shared/` files not in both targets, or `WIDGET_EXTENSION` condition missing (build error) / set on App target by mistake |
| HealthKit permission sheet crash | Missing `NSHealth*UsageDescription` in that target's Info.plist |
| HealthKit reads always empty | Read permission denied (invisible by design) or no data in Apple Health |
| StoreKit products empty | Product IDs mismatch, Paid Apps agreement unsigned, or products not yet propagated |
| CloudKit works in dev, fails in production | Schema not deployed to Production in CloudKit Console |
| Watch app not installing | Watch bundle ID not `<app ID>.watchkitapp`, or companion ID mismatch |
| Pods / build errors after plugin changes | Run `npm run sync` from `native/`; open `.xcworkspace`, not `.xcodeproj` |

## What is NOT included

Xcode project (generated by `cap add ios` + target creation above), app
icon artwork, screenshots/metadata, privacy policy page, onboarding or
editable plans for other users, user accounts/Sign in with Apple, APNs
push server, Android shell, and any change to the web app. Each is a
separate step; the checklist file orders them.
