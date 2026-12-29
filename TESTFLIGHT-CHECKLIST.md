# TestFlight checklist — Sameer Fitness

Path from the current web app (v29) to a TestFlight beta, then App Store.
Companion docs: `APP-STORE-CHECKLIST.md` (gap analysis),
`app-store/metadata.md` (listing copy), `privacy.html` / `support.html` /
`disclaimer.html` (public pages), `icons/` + `app-store/screenshots/`.

**Golden rule: never lose a tester's logged data.** Every build must preserve
existing entries, weights, In/Out records, drafts, and workout minutes, and
export/import must round-trip before any tester updates.

---

## 1. Accounts and decisions (before building)

- [ ] Apple Developer Program membership active ($99/yr) — individual vs.
      organisation decided (organisation needs a D-U-N-S number; start early)
- [ ] Public app name chosen + checked in App Store search and trademark
      (see options in `app-store/metadata.md`); personal build may keep
      "Sameer Fitness" for internal TestFlight
- [ ] Bundle ID chosen and registered, e.g. `com.[yourdomain].fitness`
      `[TO CONFIRM — cannot be changed after first upload]`
- [ ] Support email created and monitored; replace `[SUPPORT EMAIL TO
      CONFIRM]` in privacy/support/disclaimer pages and metadata
- [ ] Privacy + support URLs live over HTTPS and loading publicly
- [ ] Decide v1 scope: free, no IAP, no account (recommended). Any change
      reopens privacy label, age rating, and review notes

## 2. Native shell (Capacitor recommended)

- [ ] Mac with current Xcode, or a CI service that can build/sign iOS
- [ ] Capacitor wrapper around the existing app; web assets bundled, not
      loaded from a remote URL (offline-first, Guideline 4.2 safety)
- [ ] Native value shipped, not promised: Live Activity / Dynamic Island
      rest timer (skeleton in `ios-live-activity/`), local notifications,
      haptics, wake-lock equivalent
- [ ] App icon set wired from `icons/` (1024×1024, no alpha) + launch screen
      in cream/teal; check icon on light/dark Home Screen, no text in icon
- [ ] Safe areas, Dynamic Type largest size, VoiceOver labels on set buttons,
      timer, tabs; contrast check light + dark; reduced-motion respected
- [ ] In-app links to privacy, support, and disclaimer pages
- [ ] Data layer: on-device storage survives app updates; migration tested
      from a real exported PWA backup (import on first native launch)
- [ ] Export/import + delete-all-data work in native build (share sheet)
- [ ] No analytics/ads SDKs. If crash reporting is added: privacy-respecting
      only, no health/entry data in reports, privacy label updated first
- [ ] `PrivacyInfo.xcprivacy` privacy manifest included; required-reason APIs
      declared; third-party SDK manifests checked

## 3. Permissions (ask late, explain plainly)

- [ ] Notifications: requested only when user enables rest alerts, with
      in-app explanation first; denial leaves app fully usable
- [ ] HealthKit (only if in scope): separate read/write toggles, plain
      purpose strings, data stays on device, never for ads/analytics
- [ ] No location, contacts, camera, microphone, or photo permissions in v1
- [ ] No App Tracking Transparency prompt (no tracking — keep it that way)

## 4. Build and upload

- [ ] Version + build numbers set (e.g. 1.0.0 / build 1); increment build
      for every upload, never reuse
- [ ] Archive in Xcode → validate → upload to App Store Connect
- [ ] Export-compliance answer ready (standard HTTPS only → typically exempt)
- [ ] Processing complete, no missing-icon / privacy-manifest warnings
- [ ] Internal testers added (up to 100, no Beta Review needed); install via
      TestFlight app on a real iPhone, not only Simulator

## 5. Beta test plan (internal, then external)

Test on the oldest iPhone/iOS version you will support plus a current model.

- [ ] Fresh install: first launch, onboarding/defaults, log a full A workout
- [ ] Upgrade install: previous build's data intact (entries, weight, In/Out,
      minutes, drafts); backup snapshots still restorable
- [ ] PWA → native: export from web app, import into native, counts match
- [ ] Rest timer: lock phone mid-rest, background app, kill app — countdown
      and alert still correct (Live Activity if shipped)
- [ ] Offline: airplane mode for a full workout incl. form guides
- [ ] Notifications denied / Focus mode on: graceful, no nagging
- [ ] Past-date logging, edit/delete entries, weekly reset Sunday 11:59 pm,
      previous-weeks history
- [ ] Weight graph ranges (W/M/3M/Y/All); In/Out add/edit/undo (discreet,
      no diagnostic language anywhere)
- [ ] Dark mode, largest Dynamic Type, VoiceOver pass, one-thumb use
- [ ] Low storage / interrupted import: no silent data loss, clear errors
- [ ] Feedback channel open (TestFlight feedback + support email); crash
      reports reviewed after each build

External testers (up to 10,000) need **Beta App Review** first:

- [ ] Beta description, feedback email, and review notes filled in
      (reuse App Review notes in `app-store/metadata.md`; no demo account)
- [ ] TestFlight builds expire after 90 days — calendar reminder to refresh
      before testers are locked out

## 6. App Store submission (after beta feedback)

- [ ] Listing copy pasted from `app-store/metadata.md`; placeholders replaced
- [ ] Screenshots replaced with real captures of final build at
      1320×2868 (6.9") and 1242×2688 (6.5"); same 5-shot order, no Put tab
- [ ] Age rating questionnaire answered as drafted; accept Apple's rating
- [ ] App Privacy label: Data Not Collected (re-verify final build first)
- [ ] Review notes pasted; native features listed accurately (Guideline 4.2)
- [ ] Health claims sweep: no diagnosis/treatment/cure language in app,
      listing, screenshots, or guide text (Guidelines 1.4.1 / 5.2)
- [ ] Release option chosen (manual release recommended for v1); phased
      release considered for updates
- [ ] Post-launch: monitor reviews/support email, keep weekly backup habit
      in support replies, plan v1.1 from real feedback (HealthKit, widgets,
      Watch app, editable plans)

## Risks to keep in view

- Bare web wrapper → Guideline 4.2 rejection. Ship real native features.
- Guide images are generated renders: keep generation records; fix weakest
  poses before charging money.
- Public GitHub repo exposes code; move to private before adding anything
  proprietary or paid.
- Put / In / Out stays discreet: never in screenshots or marketing without
  explicit intent, never with diagnostic framing.
