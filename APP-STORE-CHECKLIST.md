# Sameer Fitness — App Store readiness (v30 built 2026-12-29)

## v30 built
Onboarding (new users only; existing entries skip it), Settings (lb/kg, km/mi, rest length, sound, haptics, text size, contrast, motion), editable A/B/C plans + custom exercises, VoiceOver labels/pressed states/focus/reduced-motion, privacy/support/disclaimer pages, icon set in `icons/`, screenshot mockups + metadata in `app-store/`, Capacitor + ActivityKit Dynamic Island + HealthKit/Watch/iCloud/StoreKit/widgets native skeleton in `native/`, TestFlight checklist. Remaining only Sameer/Apple: Developer Program $99/yr, Mac/Xcode build & signing, final public name, support email, bundle ID, price/IAP, real-device screenshots, TestFlight, submit. Binary PNG icons/screenshots are in workspace; GitHub connector pushes text only, so they are not in the repo snapshot.


## What the app already has (keep all of it)
A/B/C plans (2 sets, 60s rest), Quick log, 209 searchable extra exercises with
specific START/FINISH form-guide photos + instructions, weekly minutes with
Sunday 11:59pm reset + previous-weeks history from Dec 21 2026, weight bar
graph, discreet Put In/Out with amount slider, offline PWA, daily 11:59pm
auto-backup snapshots (14 days), single-file export/import, entry recovery,
dark mode. **v29 adds:** lock/background-proof rest timer (saved end time),
rest-done notifications (opt-in), haptics, wake-lock, install/data guidance.

## The Dynamic Island answer
A home-screen web app **cannot** use Dynamic Island or Live Activities.
That needs a native iPhone app (SwiftUI, or Capacitor wrapper + ActivityKit
widget). Skeleton code + plan are in the repo: `ios-live-activity/`
(compact/expanded/minimal Dynamic Island, Lock Screen banner, pause/+15,
system-rendered countdown that stays correct while locked).
Capacitor route keeps the entire current app and is the recommended next step.

## What's missing for the App Store (gap list)
### Must-have before submitting
1. **Apple Developer Program** membership ($99/yr) + Mac with Xcode (or CI).
2. **Native shell** (Capacitor or SwiftUI) — a pure web wrapper with no native
   features risks rejection under Guideline 4.2 (minimum functionality);
   Live Activity + notifications + HealthKit make it clearly native-value.
3. **Privacy policy URL** (public page) + App Privacy "nutrition label" in
   App Store Connect. Current on-device-only data is a selling point — say so.
4. **Health claims care** (Guideline 1.4.1 / 5.2): no medical diagnosis or
   treatment claims; form guides need "not medical advice, stop if pain"
   disclaimer (already in guides — keep + add in onboarding/settings).
   Put In/Out tracking: keep discreet naming, no diagnostic language.
5. **App icon** 1024×1024 (no alpha), launch screen, screenshots
   (6.9" + 6.5" iPhone, maybe iPad), name/subtitle/keywords/description,
   support URL, age rating questionnaire.
6. **Data export + delete** in-app: export exists; native version needs
   account deletion if accounts are added (Guideline 5.1.1(v)).
7. **Accessibility**: VoiceOver labels (partially present), Dynamic Type,
   contrast check, reduced-motion. Test with largest text size.
8. **Onboarding**: 3–4 screens (goal, days/week, equipment, notifications,
   HealthKit permission) instead of Sameer-specific defaults; make plans
   editable (exercises, sets, rest length) for other users.
9. **Crash/analytics** (privacy-respecting): e.g. Sentry/TelemetryDeck;
   no health data in analytics, ever.
10. **TestFlight beta** with a few real users before public release.

### Should-have (differentiators)
- **HealthKit**: read/write workouts + weight, sync Apple Watch automatically
  (replaces manual sync-file import).
- **Apple Watch app**: set check-off, rest haptics, heart rate.
- **Widgets**: weekly minutes, streak, next workout (Home + Lock Screen).
- **Notifications**: workout reminders, weekly summary Sunday night,
  rest-done (done on web v29; native is reliable in background).
- **Cloud sync / account** (Sign in with Apple + iCloud/CloudKit preferred —
  no server cost, private): multi-device, survives lost phone.
- **Subscriptions** (StoreKit 2) if monetizing: free core logging, paid
  guides/programs/cloud. Needs restore-purchases + terms/EULA links.
- **Programs library**: beginner/back-friendly (Hanaa version proves demand),
  progressive overload suggestions, PR tracking, streaks/badges.
- **Units/settings**: lb/kg, km/mi, rest duration per exercise, theme.
- **Localization** later (start English; structure strings early).

### Risks / decisions for Sameer
- Name: "Sameer Fitness" is personal — pick a public brand name before launch
  (check App Store + trademark). Keep personal build as-is meanwhile.
- Guide images: generated renders are fine commercially, but keep generation
  records; a few poses are imperfect — fix weakest before charging money.
- Public GitHub repo: code is visible; for a paid app move to a private repo
  (needs GitHub plan decision) before adding anything proprietary.
- Put tab: powerful differentiator, keep discreet; ensure marketing never
  exposes it in screenshots without intent.

## Recommended order
1. Keep iterating web v29+ with real daily use (now).
2. Capacitor wrap + Live Activity rest timer + local notifications → TestFlight.
3. HealthKit + widgets + onboarding + editable plans.
4. Privacy policy, icon/screenshots/metadata, brand name → App Store submit.
5. Watch app + subscriptions + programs after v1.0 feedback.
