# App Store metadata — Sameer Fitness (draft, 2026-12-29)

Working draft for App Store Connect. **Before submitting:** confirm the public
app name (trademark + App Store search), replace every `[TO CONFIRM]`
placeholder, and re-check character counts in App Store Connect (limits below).

- Primary category: **Health & Fitness**
- Secondary category: **Lifestyle**
- Price: Free `[TO CONFIRM — no in-app purchases in v1]`
- Privacy policy URL: `https://sameermalik9.github.io/sameer-fitness-app/privacy.html`
- Support URL: `https://sameermalik9.github.io/sameer-fitness-app/support.html`
- Marketing URL (optional): `https://sameermalik9.github.io/sameer-fitness-app/`
- Copyright: `© 2026 [LEGAL NAME TO CONFIRM]`
- Support email: `[SUPPORT EMAIL TO CONFIRM]`

---

## App name options (max 30 characters)

"Sameer Fitness" is personal; a public brand name is recommended before launch.
Check each candidate in App Store search + trademark before committing.

| Option | Chars | Notes |
| --- | ---: | --- |
| Sameer Fitness | 14 | Current working name; personal, fine for TestFlight/family |
| Steady Strength | 15 | Calm, beginner-friendly, matches 2-set approach |
| Two Sets Fitness | 16 | Describes the core method (2 sets, done) |
| Simple Strength Log | 19 | Clear, searchable, no hype |
| Calm Gym Log | 12 | Short, memorable, anti-intimidation angle |
| Private Fitness Log | 19 | Leads with the on-device privacy differentiator |
| Thirty Minute Strength | 22 | Matches the 30-minute session design |

Recommendation: **Steady Strength** or **Private Fitness Log** for public
release; keep "Sameer Fitness" for the personal/TestFlight build.

## Subtitle (max 30 characters)

Primary: `Simple, private workout log` (27 chars)

Alternates:
- `2-set workouts, on your phone` (29)
- `Log lifts. No account. Offline` (30)
- `Calm strength & weight tracker` (30)

## Keywords (max 100 characters, comma-separated, no spaces needed)

```
workout,log,gym,strength,weights,tracker,fitness,exercise,rest,timer,offline,private,sets,reps
```

(94 characters. Do not repeat words already in the app name/subtitle — Apple
indexes those separately. No competitor names, no "free", no medical terms
like "therapy" or "rehab" as keywords.)

## Promotional text (max 170 characters, editable without review)

```
New: photo form guides for every exercise, a lock-proof 60-second rest timer, and weekly minutes. Your log stays on your phone. No account, no ads, works offline.
```

(162 characters.)

## Description (max 4,000 characters)

```
Stronger, fitter, calmer — in about 30 minutes, two sets at a time.

Steady, simple logging for people who want to train consistently without a
complicated app, an account, or their health data on someone else's server.
Everything you log stays on your phone.

SIMPLE A / B / C WORKOUTS
• Three ready-made strength and stretch days, built around machines and
  joint-friendly movements
• Every lift starts with Set 1 and Set 2, pre-filled from last time
• Tap to mark a set done, tap the card to edit reps and weight
• Automatic 60-second rest timer with pause and +15 seconds
• Planks in seconds, stretches with a single Done button

PHOTO FORM GUIDES
• Start and finish photos for every exercise, with the working muscles
  highlighted
• Plain-language cues: setup, movement, breathing, common mistakes
• Search 200+ extra exercises and activities, from Zone 2 cardio and
  cricket practice to mobility, breathing, and recovery work

QUICK LOG FOR EVERYTHING ELSE
• Walks, cardio, hot tub, physio and other therapy visits, custom activities
• Distance in kilometres, weight in pounds
• Weekly minutes total that resets Sunday night, with previous weeks kept
  in History
• Last 7 days at a glance: active days, minutes, kilometres

WEIGHT, WITHOUT THE NOISE
• Clean bar graph by week, month, 3 months, year, or all time
• Current weight, trend, highest and lowest

PRIVATE BY DESIGN
• No account, no sign-up, no ads, no tracking, no analytics
• Works fully offline after the first open — gym basement friendly
• Automatic on-device backup snapshots (14 days) plus one-tap export of a
  single backup file you control
• A discreet personal In / Out time log, kept only on your device
• Light and dark mode, large tap targets, designed for one-thumb use
  between sets

Log for today or fill in a past day. Delete any entry any time. Your data
is yours: export it, move it to a new phone, or erase it completely.

IMPORTANT: This app is a personal logging tool with general fitness
information. It is not medical advice and does not diagnose, treat, or
prevent any condition. Talk to your doctor before starting a new exercise
program, and stop if you feel pain. Full disclaimer in the app and at the
support link below.
```

## What's New (v1.0)

```
First release. A / B / C two-set workouts with photo form guides, a
60-second rest timer, Quick log, weekly minutes, weight graph, offline use,
and automatic on-device backups. No account. Your log stays on your phone.
```

For later updates, keep it to 2–4 short, user-facing bullets; never list
internal version numbers or bug-fix jargon alone.

## Age rating questionnaire — suggested answers

Answer honestly in App Store Connect; accept the rating Apple assigns
(expected **4+**, or **9+** if the medical-information answer below applies).
Do not under-declare to chase a lower rating.

| Question | Answer | Why |
| --- | --- | --- |
| Cartoon/fantasy violence | None | — |
| Realistic violence | None | — |
| Sexual content / nudity | None | Guide photos are fully clothed gym attire |
| Profanity / crude humour | None | — |
| Alcohol, tobacco, drugs | None | — |
| Simulated gambling | None | — |
| Horror / fear themes | None | — |
| Medical or treatment information | **Infrequent / Mild** | General exercise form information only; no diagnosis, treatment, or condition content. Disclaimers in-app and on the disclaimer page |
| Unrestricted web access | No | No browser; only fixed privacy/support links |
| User-generated content / social | No | No accounts, chat, feeds, or sharing to other users |
| Contests / loot boxes / IAP | No `[confirm if monetising later]` | — |
| Location sharing | No | No location is collected |

Made for Kids: **No** (general audience; not directed at children).

## App Privacy label answers ("nutrition label")

Valid **only while** the shipped build has no account, no server sync, no
analytics/ads SDKs, and no data leaving the device except user-initiated
export. If any of that changes, redo this section before submitting.

- Data collection: **Data Not Collected**
- Tracking (App Tracking Transparency): **No tracking** — no ATT prompt needed
- Data linked to you: None
- Data used to track you: None
- Third-party SDKs collecting data: None `[re-verify final build]`
- HealthKit (if added later): data read/written stays on device and is never
  used for advertising; declare per Apple's HealthKit rules at that time and
  update the privacy policy first. Health data must never go to analytics.

## App Review notes (paste into "Notes for Review")

```
Thank you for reviewing.

NO ACCOUNT / NO DEMO LOGIN NEEDED: The app works immediately with no
sign-up. All data is stored only on the device; there is no server,
analytics, advertising, or tracking. Privacy policy, support, and health
disclaimer are linked in the app and at the URLs in this listing.

HOW TO TEST IN 2 MINUTES:
1. Open a workout day (A, B, or C). Tap Set 1 on any lift to mark it done;
   the 60-second rest timer starts (pause / +15s available).
2. Tap "Form" on any exercise for the start/finish photo guide.
3. Use Quick log to add a walk; check History and the weekly minutes total.
4. Weight tab: add an entry to see the bar graph.
5. Settings / Offline & backup: export a backup file, then re-import it.

NATIVE FUNCTIONALITY: [LIST WHAT SHIPPED — e.g. Live Activity / Dynamic
Island rest timer, local notifications, haptics, HealthKit, widgets.
Do not submit a bare web wrapper; see APP-STORE-CHECKLIST.md Guideline 4.2.]

HEALTH CONTENT: Form guides are general fitness information with
"not medical advice, stop if pain" disclaimers. The app makes no diagnosis,
treatment, or disease claims. The discreet "In / Out" tab is a private,
user-entered time log only; it performs no analysis or interpretation and
is intentionally not shown in screenshots.

NOTIFICATIONS: Local only, opt-in, for rest-timer completion. No push
server, no marketing notifications.

IN-APP PURCHASES: None in this version. [Update if that changes, with
restore-purchases and terms links.]

CONTACT: [SUPPORT EMAIL TO CONFIRM] — monitored by the developer.
```

## Screenshots

Generated mockups live in `app-store/screenshots/`:

- `6.9-inch/` — 1320×2868 (iPhone 16 Pro Max class), 5 images
- `6.5-inch/` — 1242×2688 (iPhone 11 Pro Max / XS Max class), same 5

Order: 1 Today/A-B-C plan · 2 Form guide · 3 Rest timer · 4 Quick log +
weekly minutes · 5 Weight graph + privacy. **No Put / In / Out screenshot**
(discreet by design). These are PIL mockups for layout/copy approval —
replace with real device captures of the final native build before
submitting, keeping the same headlines and order. No status-bar carrier
names, no fake Apple UI claims, no medical promises in captions.

## Pre-submit metadata checks

- [ ] Name + subtitle + keywords contain no competitor/trademark terms
- [ ] No "free", "#1", "best", or medical claims anywhere in copy
- [ ] Privacy/support URLs load publicly over HTTPS (not localhost)
- [ ] Support email is real and monitored
- [ ] Screenshots match the shipped build's actual UI
- [ ] Age rating + privacy label match the shipped build's behaviour
