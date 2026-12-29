# Dynamic Island / Lock Screen rest timer — native plan

## Honest limit (read first)
The current app is a **PWA (home-screen web app)**. A PWA **cannot** use
Dynamic Island, Live Activities, Lock Screen widgets, HealthKit, Apple Watch,
or true background timers. No web trick changes that — Apple reserves those
for native apps. What v29 does on the web: the rest timer saves its absolute
end time, so locking the phone / switching apps / reopening keeps the correct
countdown, plus optional notifications, haptics, and screen wake-lock while open.

To get the real Dynamic Island rest timer you need a native shell. Two routes:

## Route A — Capacitor wrapper (fastest, keeps 100% of current app)
1. `npm i @capacitor/core @capacitor/ios`, wrap the existing web app as-is.
2. Open in Xcode, add a **Widget Extension** target (Live Activity).
3. Add the 3 Swift files in this folder (Attributes file → both targets).
4. Write a tiny Capacitor plugin `RestTimer` exposing `start/pause/add/end`
   to JS; call it from `startRest()` in index.html alongside the web timer.
5. Info.plist: `NSSupportsLiveActivities = YES`.
6. Ship via TestFlight → App Store. The web version keeps working unchanged.

## Route B — Full SwiftUI rewrite (best long-term, most work)
Rebuild screens natively, SwiftData/Core Data storage, HealthKit + Watch app.
Only worth it once the product is validated with real users.

## How the Live Activity behaves (already coded in this folder)
- Set checked off → Live Activity starts: **Dynamic Island compact** shows
  timer icon + live countdown; **expanded** (tap/long-press) shows workout,
  exercise, set, countdown; **Lock Screen** banner shows all of it big.
- Countdown is rendered by iOS from the absolute `endsAt` date
  (`Text(timerInterval:countsDown:)`) — correct while locked, zero battery
  wake-ups, no server needed.
- Pause / +15s update the activity; finishing ends it after a short linger.
- Live Activities are **silent**: pair with a local notification at `endsAt`
  for sound/haptic "rest done" (already in RestTimerManager notes).
- If the user turned Live Activities off, fall back to the notification only.
- Optional later: APNs push updates (`pushType: .token`) — not needed for a
  60-second rest timer; local updates are enough.

## Ideas worth adding in the native version
- **Workout Live Activity** (whole session): elapsed time, current exercise,
  sets done x/y in Dynamic Island; rest countdown takes over between sets.
- **Interactive buttons** (iOS 17+ App Intents): Pause / +15 / Done right in
  the Dynamic Island and Lock Screen without opening the app.
- **StandBy mode** full-screen rest clock when charging sideways.
- **Apple Watch**: rest countdown + haptic tap on wrist, set check-off from
  watch, heart-rate zones during workout.
- **Home Screen / Lock Screen widgets**: this week's minutes, streak, next workout.
- **Siri / Shortcuts**: "Start Workout A", "Log 190 lb".
