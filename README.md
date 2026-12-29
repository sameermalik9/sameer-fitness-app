# Sameer Fitness

A polished, mobile-first workout app with A, B, and C plans plus a Quick log.

## Included

- Date bar with back and forward arrows (Today, Yesterday, or the weekday; never past today)
- A, B, C, and Quick log tabs, each day tab showing done count and a checkmark when finished
- Opens on today's plan on Tue, Thu, or Sat, otherwise on Quick log
- A, B, and C strength and stretch plans
- Search above Cardio and recovery in Quick log, and a search box above Strength in each Workout A, B and C section: every Quick log activity, Other library exercise, A/B/C strength exercise and stretch, Weight, In, Out, history and backup actions are searchable (with synonyms like walk, jog, physio, upper/lower body); tapping a result in A/B/C opens it as an extra exercise in that workout ready to log, elsewhere it opens ready to log
- Quick log for cardio (including indoor walk and outdoor walk), hot tub, strength, therapy (physio, TMJ, chiro), and custom activities
- Other category library of 209 extra exercises/activities for Sameer's goals (stronger, fitter, more muscle, less stress/anxiety): machine and free-weight chest, back, shoulders, arms, grip, legs, glutes, calves, core/posture, cardio/conditioning including Zone 2 and cricket practice, mobility/recovery, meditation/breathing/relaxation, functional/band work with form cues and search synonyms; collapsed by default, search and tap to open ready to log, or Show all
- Anatomical form guide infographics (Version 26): every A/B/C exercise and stretch, Quick log item, extra exercise and search result has a **📖 Form** button opening an offline in-app guide with a original generated two-panel anatomical SVG illustration (start / finish) with grey anatomy, red target muscles and equipment, the exercise's own form cue, muscles worked, setup steps, movement steps, breathing and common mistakes. Diagrams are drawn in code (no copyrighted images or videos, nothing to download) and work fully offline. Guides cover squat, hinge, press, row, pulldown, shoulder, arms, legs, glutes, core, plank, stretch/mobility, cardio, swim, sport/cricket, recovery categories; hot tub, physio, TMJ, chiro and similar therapy items have no guide with specific overrides for main exercises
- Every lift starts with Set 1 and Set 2, tap to mark done or undo, "+ Set" adds more
- Tap a lift card to edit reps and weight in lb, pre-filled from last time
- Planks use seconds, stretches use a single Done button
- Progress bar, "X of Y done", and a Day done banner
- Distance in kilometres, weight in pounds
- Workout minutes card sits side by side (parallel) with the A/B/C progress (e.g. 0 of 8) and Quick log logged-count card: enter/update total minutes per workout per day
- This week total combines A + B + C + Quick log minutes plus logged activity minutes, resets Sunday 11:59pm (Mon-Sun week); previous weeks archived in History with a dropdown, starting week of Dec 21, 2026
- Last 7 days summary: active days, total minutes, total km
- Full history grouped by day, newest first, with delete on every entry
- Log for past dates with the date arrows
- Automatic 60-second rest timer with pause, +15 seconds, sound, and vibration
- Separate Weight tab with current weight, W/M/3M/Y/All graph, daily rate, trend, highest/lowest, and weight history
- Separate Put tab with compact side-by-side In and Out cards with small buttons visible without scrolling, optional In note with a parallel Out amount slider (>10%, 25%, 50%, 75%, 100%) saved on each Out entry and shown in history, collapsed add-earlier-time, today and history lists, manual add for an earlier date/time, edit any saved time/note, today counts and times, undo/delete, and daily history counts with expandable times; In and Out are included in export/import backup (older Put backup data imports as Out)
- Warm cream and teal design, rounded cards, emoji icon tiles, light and dark mode
- Installable PWA support when hosted over HTTPS: full app shell cached for offline use, offline indicator, persistent-storage request
- Automatic on-phone backup (IndexedDB with localStorage fallback) once a day at end of day (11:59pm), one per day kept 14 days, with restore points, internal pre-import/pre-restore/pre-clear safety points, share backup file to Files/iCloud, and import. Existing entries, weights, In/Out, drafts and workout minutes are preserved across versions and included in backup/export/import. Version 20 one-time recovery merges on-phone backup snapshots, legacy entries and seeded weights back in without overwriting current data

## Saving

Entries save on the device (browser storage) and survive closing the app. The installed app works fully offline after it has been opened once online. Auto backup is saved on the phone once a day at 11:59pm; restore them from **Offline & backup** in the app. Those snapshots protect against accidental deletes or bad edits, not a lost or wiped phone, so use **Share backup to Files / iCloud** about once a week for an off-phone copy. There is no account or cloud auto-upload. Each entry stores date, exercise name, type (lift, hold, stretch, cardio, tub, therapy, other), the day plan if it came from one, and sets, reps, weight, seconds, minutes, distance, or note depending on type.

GitHub Pages is a free static host with no account backend, so entries do not sync across devices automatically. Use **Export backup** in the app to save a backup file and **Import backup** on another device to move entries over.

## Open the app

Live app: https://sameermalik9.github.io/sameer-fitness-app/

On iPhone, open the live link in Safari, then choose **Share > Add to Home Screen** to install it like a normal app.

## Download and use offline

Use GitHub's **Code > Download ZIP** button, unzip the folder, and open `index.html` in a browser.

## Apple Health and Apple Watch

Start a workout on Apple Watch as usual. Tell Muse "sync my watch workout"; Muse reads Apple Health and sends a private sync file. Import it with **Import Apple Health sync** in the app. Watch minutes/km go to Quick log and History; RENPHO weight synced through Apple Health goes to the Weight tab. Health data is never committed to this public repository.
