# Wave design spec

Wave is a calm, low-effort hydration tracker. The core idea: **tap once per
checkpoint, not once per sip.** This document is the source of truth for the
milestone model, the screens and the visual tokens. Code lives in
`lib/utils/milestones.dart`, `lib/state/app_state.dart`, `lib/screens/` and
`lib/theme/`.

## 1. Milestone model

- The daily goal (`goalOz`) is split into **N equal checkpoints**, N ∈ {2, 3, 4},
  default 4 (e.g. 4 × 32 oz at a 128 oz goal).
- **Sizes and rounding.** One step is `goal / N` rounded to a whole ounce.
  Thresholds are cumulative (`step × k`); the **last threshold is always exactly
  the goal**, so finishing every checkpoint == reaching the goal. When the goal
  doesn't divide evenly the last step makes up the difference (100 in three is
  33, 33, 34), and Today always shows the size of the step you're on.
- **Only the user changes the goal.** Synced steps and weight never move the
  goal, the checkpoints or the streak. With *Activity & workouts* on, today's
  steps show as extra water next to the goal ("+4 oz for 1,000 steps today",
  4 oz per full 1,000 steps). With *Body weight* on, Setup suggests half the
  weight in pounds as a goal, applied only when the user taps it and saves. A
  day counts as complete at the user's goal, without the extra.
- **Progress is derived from total intake**, not from a tap counter. A checkpoint
  is "done" when the day's hydration total reaches its threshold (tolerant of
  float error). Therefore **exact logs count** toward checkpoints.
- **Logging a checkpoint** adds one Water entry (source `Milestone`) sized to the
  next checkpoint's step. No-op when all are done.
- **Undo** removes today's most recent `Milestone` entry only; exact logs are
  never undone by it.
- **Target times.** With *Spread across my day* on (default), targets are evenly
  spaced between wake and sleep — `wake + span × k / (N + 1)` — **snapped to
  15 minutes**. A sleep time at/before wake is treated as after midnight. With
  spreading off, fixed defaults are used (2: 1 PM, 7 PM · 3: 11 AM, 3 PM, 7 PM ·
  4: 10 AM, 1 PM, 4 PM, 7 PM).
- **Behind.** The next checkpoint is "behind" once its target time has passed.
  This is shown on Today only; there are no notifications.
- **Every-drink mode.** `LoggingMode.everyDrink` restores per-drink logging on
  Today (quick-add sizes). Checkpoint UI is hidden on Today.
- **Health Connect.** When connected, **each checkpoint saves as one water
  entry**; exact logs save as they are.
- **Health Connect access.** Turning on the switch (setup or Settings) opens one
  request that covers every permission; the user picks there. Declining turns the
  switch back off, and access already granted is never asked for again.
  "Connected" always means at least one permission is granted and on. iOS does
  not say whether read access was granted, so read permissions stay on there.
- **Notifications are not sent in this version.** UI must never imply otherwise.
- **Trends data.** `weeklyMilestonesHit` (per day, oldest first, today last) and
  `usualMilestoneMinutes` (average hit time per checkpoint over 7 days) use the
  current goal and N for every day, since past goals are not stored. Streak = days
  with every checkpoint hit (total ≥ goal).
- All values are computed from real state. No data → honest empty states
  (`—`, `0/28`), never invented numbers. Volumes display in oz.

## 2. Screens

### Onboarding (`onboarding_screen.dart`)
"Ride your hydration wave." / "Tap once at each big checkpoint. No need to log
every sip." Daily goal stepper (± 4 oz, with a cups estimate and the guidance
"Most adults land between 75 and 125 oz. Go higher if you're active or it's
hot."), a 2× / 3× / 4× checkpoint selector showing `N × size oz`, the optional
Health Connect switch (asks when turned on), the Privacy Policy link and
**Dive in**. Scrolls on short screens. Settings → Replay setup shows it again.

### Setup (`setup_screen.dart`)
Full-screen route (`'setup'`, no bottom nav), opened from the goal chip on
Today. Daily goal field (32–200 oz) and four radio options with sizes computed
from the goal: Quarters (recommended), Thirds, Halves, Every drink. **Save**
applies the goal (only if edited), the count and the logging mode, then returns
to Today. Extra water for steps and a goal suggested by weight show under the
goal field when there are any.

### Today (`home_screen.dart`, tab label "Today")
Milestone mode: date and "Today" header, goal chip (→ Setup), theme toggle;
a card with a bottle split into N segments filled by checkpoints done, "{drank}
oz of {goal} oz", "{done} of {N} milestones" and a status line; one large
primary button "I finished {size} oz" (disabled as "All milestones hit" when
complete); a CHECKPOINTS list (done rows show a check icon and hit time, the next
shows "Up next · by {target}", the rest "by {target}"); **Undo last** and **Log an
exact amount**. Every-drink mode keeps the previous home screen (wave hero,
quick-add sizes, drink list).

### Log an exact amount (dialog on Today)
Title "Log an exact amount", one "Amount (oz)" field (1 to 200),
**Cancel** and **Log**. Adds one Water entry (source `Exact amount`) that counts
toward the next checkpoint. Tap the drink in the list to change its name or
hydration.

### Reminders (`reminders_screen.dart`)
Honest banner: "Notifications aren't sent in this version. Target times show on
Today, so you can see when you're behind." **CHECKPOINT TARGETS** list
("{threshold} oz — by {time}"), a **Spread across my day** switch, and **WAKE** /
**SLEEP** tiles that open the system time picker. The former per-time reminder
list, interval stepper and adaptive-reminders banner were removed (state methods
remain for stored data compatibility).

### Trends (`trends_screen.dart`)
Four stat tiles: STREAK (days), HIT (x/y this week), AVG (oz/day), BEST (oz).
**CHECKPOINTS HIT**: seven rows (weekday, today bold), N pills per row (full day =
solid accent, partial = lighter, missed = soft), oz total at right.
**USUAL TIME YOU HIT EACH ONE**: per checkpoint, the usual hit time and a tag —
"On time" (within 15 min), "N min late" (amber), "N min early", or "—" with no
tag when never hit. An insight line names the checkpoint that slips most, falling
back to the daily hydration insight.

### Settings (`sync_screen.dart`)
Health Connect card (switch, status, "Each milestone saves as one water entry.
Exact logs save as they are.", last sync + Sync now). **PERMISSIONS** (Read /
Write hydration and the other stored toggles). **AI CONNECTOR**: off by default;
address, sync token, Turn on and publish, or when on: last published time,
Publish now, Turn off and erase (confirm dialog). **DATA & PRIVACY**: Export my
data, Privacy Policy, Replay setup, Delete all data (confirm dialog).

### Privacy (`privacy_screen.dart`)
Same card look: back button, "Notice at Collection" header, one card per policy
section. Legal copy is maintained in `privacy_screen.dart` and `PRIVACY.md`.

## 3. Visual tokens

Source: `lib/theme/app_theme.dart` (light and dark sets), `wave_theme.dart`.

| Token | Light |
| --- | --- |
| bg | `#EEF8FF` |
| surface | `#FFFFFF` |
| surfaceSoft | `#E4F4FB` |
| surfaceTint | `#F0F9FD` |
| text / text2 / text3 | `#0B2B45` / `#34526A` / `#425C72` |
| accent / accent2 / accentDeep | `#12B3C7` / `#0A7180` / `#0A7180` |
| brand gradient | `#116E8A` → `#0B5F86` |
| muted gradient | `#526E85` → `#476982` |
| divider / divider2 | `#EEF4F8` / `#F0F6FA` |
| wave1 / wave2 | `#5CC3EC` / `#7FD4F2` |
| fill | `#5CC3EC` → `#3B9EE0` |
| bar / trackOff | `#BFE6F4` / `#CFE6EC` |
| toast | bg `#0B2B45`, text `#FFFFFF` |
| late tag (Trends) | ink `#7A4A00` on `#FFE8C2` (dark: `#FFD590` on `#4A3510`) |

- **Type:** Fredoka via `waveText(...)`; titles 24–26 / w600, section labels 12 /
  w600 uppercase with 0.5 letter-spacing, body 13–15.
- **Shape:** cards radius 22–28 px on `surface` with the soft `shadow`; inner
  chips/tiles 18–22 px; pills fully rounded.
- **Targets:** every tappable element ≥ 44 px (primary actions and list rows
  48 px+), with a tooltip or semantics label.
- **Contrast:** body text ≥ 4.5:1 on its surface (enforced by
  `theme_contrast_test.dart` and the UI/UX audit). `text3` is the lightest text
  allowed on `surface`; use `accent2`, not `accent`, for text on light surfaces.
  Colour is never the only signal (tags have words, pills have row labels).
- **Dark mode:** every screen reads `AppThemeColors.dark` when `isDarkTheme`; no
  hard-coded light-only colours except the amber tag pair above (which has a dark
  variant).
- **Privacy/legal:** fonts are self-hosted; no analytics or session replay.
