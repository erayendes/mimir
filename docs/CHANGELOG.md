🇬🇧 [English](#english) · 🇹🇷 [Türkçe](#türkçe)

---

## English

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

### [3.3.2] - 2026-12-21

#### Fixes

- Mimir no longer closes when it sends a notification. In 3.3.1 it closed each time one went out.

### [3.3.1] - 2026-12-11

#### New

- Updates now download in the background. When one is ready, the popover shows a Restart button. If you don't click it, the update installs the next time Mimir quits.
- After you update, Mimir shows what changed in the new version.

#### Improvements

- Usage statistics now go to Google Analytics for Firebase instead of TelemetryDeck. Crash reports now go to Firebase Crashlytics instead of Sentry.
- One switch in the menu, "Usage and crash reports", turns both off. Crash reports could not be turned off before.

#### Fixes

- A low-quota warning no longer repeats when the provider sends the reset time late.

### [3.3] - 2026-12-03

**Cards say what's wrong.** When a login has ended, the card says what to run in place of its numbers, and a click opens a Terminal window that runs that account's login. When Claude Code can still renew an expired token itself, the card says "Open Claude Code." instead. A spent card says which quota ran out (the five-hour, weekly or 30-day one) and shows in red how long until it refills and when. The widget shows the same.

**A forecast from your first percent.** A weekly window's forecast starts as soon as something is spent: within the first day, what you have used counts as that whole day's use, so a busy morning doesn't read as a week's burn. Before any use, the bubble says there isn't enough use for a forecast yet. Once you stop after a burst, the bar calms back toward the week's average over a few hours.

**Model caps name their window**, as in "Fable · 7d". The popover's header stays in place, and the cards scroll under it.

Antigravity: Gemini 4 Argon counts in Gemini's quota, Claude models stay on the card while the IDE is closed, and an unused model no longer shows a reset in 1970.

### [3.3-beta.6] - 2026-12-02

**The forecast starts with your first percent.** A weekly window's forecast no longer waits a day: inside the first day, what you have spent counts as that whole day's use, so a busy morning doesn't read as a week's burn. Until anything is spent, the bubble says there isn't enough use for a forecast yet, instead of saying that all of your quota would go unused.

The popover's header stays in place, and the cards scroll under it. Antigravity's Claude gets its own panel again, like Gemini.

Sentry 9.32.0 and Sparkle 2.10.1.

### [3.3-beta.5] - 2026-11-28

**Model caps name their window.** Every model chip on a card says which window it counts, as in "Fable · 7d". Antigravity's Claude now sits under Gemini as two chips, "Claude · 5h" and "Claude · 7d", instead of a panel of its own.

A spent card shows its countdown and reset time on one row, as a normal card does; the small widget stacks them under the title.

Antigravity: Gemini 4 Argon now counts in Gemini's quota, as Google reports it, and no longer lingers on the card as a separate row.

### [3.3-beta.4] - 2026-11-27

**A lost login opens in a terminal.** Click a card whose login has ended, in the popover or the widget, and Mimir opens a Terminal window that runs that account's login: Claude Code itself (a second account in its own folder), or `codex login`. When Claude Code still holds what it needs to renew an expired token, the card says "Open Claude Code." instead of asking you to log in again.

A spent card now says which quota ran out: the five-hour one, the weekly one or a 30-day one.

Antigravity: its Claude models no longer disappear from the card and the widget while the IDE is closed.

### [3.3-beta.3] - 2026-11-26

A card whose login has ended says what to run in fewer words ("Run /login in Claude Code.", "Run codex login in Terminal."), on the line where a spent card shows its countdown, in the popover and the widget. A spent window's countdown and reset day are now red.

### [3.3-beta.2] - 2026-11-26

Widget: the note on a card whose login has ended now starts under its icon, so the whole line (what to run) fits instead of being cut off.

### [3.3-beta.1] - 2026-11-26

**Cards say what's wrong.** When a login has ended, the card shows what to run in place of its numbers: `/login` in Claude Code, `codex login` for Codex. A quota spent to 0% shows the time until it refills and the day and hour it does, the weekly or 30-day window first, then the five-hour one. The widget shows the same.

**The pace calms down after a burst.** Heavy use still turns a weekly bar red right away. Once you stop, the last day's burst fades back toward the week's average over a few hours, so the bar turns amber, then green, when what's left will last.

Antigravity: a model that hasn't been used no longer shows a reset in 1970.

### [3.2] - 2026-11-21

**Pace, not just percentage.** Weekly and 30-day bars are coloured by whether your current pace lasts until the reset. A mark in the bar shows where you should be with even use, and red bars say how long you'd go without quota. Click a card to turn it over: the account's e-mail, when the quota runs out at this pace, or how much will go unused. The widget shows the same colours. The idea and the method behind the forecast come from the script [@ilkerutlu](https://github.com/ilkerutlu) shared, thank you.

**Your quota in the terminal.** With Prompt-free Claude tracking on, Claude Code and Antigravity's `agy` show a line with the model's name, a coloured bar per window, the remaining percentage and the time until reset, following Mimir's pace. With Fable selected, the weekly part is Fable's own quota. Codex gets its own five-hour and weekly limit items. If you already had a status line, Mimir asks whether to show both, only its own, or only yours.

**Fewer keychain prompts.** Mimir reads Claude Code's login through macOS's `security` tool, the way Claude Code does, so the keychain password prompt shouldn't come back after each token renewal. Opening Mimir no longer runs `claude doctor` for a grey Claude card.

Also: Claude's renewal credits say what they renew (Weekly or Fable), Claude's $200 plan shows as Ultra, Codex plans show their package (Pro 100, Pro 200). Antigravity quotas show up sooner after the Mac starts, are found when Gemini.app installed it, and a used-up quota shows 0% instead of disappearing. The menu bar icon dims on an inactive display.

### [3.2-beta.8] - 2026-11-19

The keychain password prompt for Claude Code's login should no longer come back. Claude Code rewrites its keychain item each time it renews its token, and macOS dropped Mimir's "Always Allow" with it. Mimir now reads the item through macOS's `security` tool, the way Claude Code itself does, which needs no permission. This covers second Claude accounts too.

If Claude Code or agy already had a status line of yours, turning on Prompt-free Claude tracking asks how to show it: both lines (yours, then Mimir's), only Mimir's, or only yours as before. Earlier installs are asked once on the next launch. Turning it off still brings your line back.

### [3.2-beta.7] - 2026-11-17

The status line in Claude Code and Antigravity's `agy` now draws a coloured 10-cell bar for each window, with the time left until it resets: `Opus 5.5  5h ███████░░░ 70% 2h15m  ·  7d ███░░│░░░░ 25% 3d4h`. The line starts with the selected model's name instead of "Mimir".

The weekly part follows Mimir's own pace: green, amber or red, a red note saying how long you'd go without quota, and a thin white mark where you should be at an even pace (not in the window's first day). In a narrow terminal the countdowns go first, then the bars.

With Fable selected in Claude Code, the 7-day part shows Fable's own weekly quota instead of the all-models one.

Opening Mimir no longer runs `claude doctor` for a grey Claude card. Claude Code renewed its login there and dropped Mimir's keychain access with it, so the macOS keychain password prompt came back several times a day. A grey Claude card now refreshes the next time you use Claude Code.

### [3.2-beta.6] - 2026-11-16

Antigravity's CLI status line now names the selected model, for example "Mimir  Gemini 3.8 Flash  5h 99%  ·  7d 99%". Gemini 4 Argon shows its own quota, and Claude and GPT-OSS models show the shared one.

The agy status line also feeds the Antigravity card: while its data is under 30 minutes old, Mimir doesn't start another agy process. Codex's limit items are added to extra Codex accounts too.

Antigravity: an empty model list no longer shows fake 0% rows; a missing group such as Argon is filled in from another source; an unfinished agy run is stopped after 45 seconds.

Claude: a keychain entry with only an MCP login or an empty token no longer hides the valid login; reset rights are kept when Mimir falls back to another source; Ultra accounts no longer show a stray five-hour bar.

When a reset is pushed later, the "quota renewed" notification moves with it instead of arriving early.

### [3.2-beta.5] - 2026-11-14

The card front is quieter: the bar shows only its percentage, on the left and white over the fill. The arrow and the "short" note are gone, in the widget too.

Click a card to turn it over: it shows the account's e-mail and where the current pace leads, how long the quota lasts and how long you'd be left without it, or how much will go unused. Another click turns it back.

The pace now follows the last day of use once about a day of readings is in, so slowing down also softens the forecast.

The status line of Claude Code now shows the remaining percentage, like the rest of Mimir. Antigravity's CLI (agy) gets the same Mimir line, and Codex's status line gets its own five-hour and weekly limits. All three follow the "Prompt-free Claude tracking" setting.

The menu bar icon now dims on an inactive display like the other icons.

### [3.2-beta.4] - 2026-11-13

Antigravity quotas show up sooner after the Mac starts: in the first five minutes Mimir retries about every minute instead of waiting five.

Antigravity is now found when Gemini.app installed it.

An Antigravity quota that has run out now shows 0% instead of disappearing from the card.

### [3.2-beta.3] - 2026-11-12

Weekly and 30-day quota bars are now colored by whether your current pace will last until the reset, not by the percentage left. (Quotas that would run out only slightly early get leeway of about 2% of the window.)

The arrow inside the bar shows where the quota should be with even use.

Only red bars say how long you'll be without quota, for example, “≈2d short”.

Click the bar to open a bubble with when the quota is expected to run out or how much will be left at the reset. (During the first 24 hours, 36 hours for a 30-day window, it says when the forecast starts instead.)

The widget now shows the same colors and the same arrow.

Five-hour quotas and notifications are unchanged.

Both the idea of forecasting when the quota runs out and the method behind it come from the forecast script [@ilkerutlu](https://github.com/ilkerutlu) shared, thank you for both.

### [3.2-beta.2] - 2026-11-11

The type of Claude's renewal credits (Weekly or Fable) now shows on the card.

### [3.2-beta.1] - 2026-11-11

Notification texts have been streamlined.

Fixes to how Antigravity is shown.

Codex plan names now show the package: Pro → Pro 100, Pro 200 and so on.

Claude's $200 plan now shows as Ultra.

Claude's renewal credits say what they renew: Weekly or Fable.

### [3.1] - 2026-10-27

If you have more than one account for the same model, you now see each one on its own card and widget. That's why every card also shows the model's plan. Click the plan and you'll see which account it belongs to.

Some plans turned out to have no weekly quota. Mimir showed them as full; that's fixed now.

If a card couldn't get its data, it turns grey. When the popover opens, it refreshes the data right away. [Technologiaaaa](https://www.youtube.com/shorts/ZrgFhEojipE)

Claude's Fable and Antigravity's Argon only have a weekly quota, so they show up as a coloured row under the card.

### [3.1-beta.5] - 2026-10-24

When choosing a widget's model, Antigravity's Claude now says Antigravity under it, so it's not confused with Claude Code.

If your Codex plan has an extra quota (like Luna Reserve), the widget and the menu bar show Codex's own quota again, not the extra one.

For a second Claude account used only with `claude -p`, Mimir asks for the keychain password at most once per token when you open it, instead of after every renewal.

### [3.1-beta.4] - 2026-10-22

If you have more than one account for the same model, you now see each one on its own card and widget. That's why every card also shows the model's plan. Click the plan and you'll see which account it belongs to.

Some plans turned out to have no weekly quota. Mimir showed them as full; that's fixed now.

If a card couldn't get its data, it turns grey. When the popover opens, it refreshes the data right away. [Technologiaaaa](https://www.youtube.com/shorts/ZrgFhEojipE)

Claude's Fable and Antigravity's Argon only have a weekly quota, so they show up as a coloured row under the card.

### [3.1-beta.3] - 2026-10-20

If you have more than one account for the same model, you now see each one on its own card and widget. That's why every card also shows the model's plan. Click the plan and you'll see which account it belongs to.

Some plans turned out to have no weekly quota. Mimir showed them as full; that's fixed now.

If a card couldn't get its data, it turns grey. Click it and it refreshes itself. [Technologiaaaa](https://www.youtube.com/shorts/ZrgFhEojipE)

Claude's Fable and Antigravity's Argon only have a weekly quota, so they show up as a coloured row under the card.

The Gemini card looked empty once Argon's quota ran out; that's fixed too.

### [3.1-beta.2] - 2026-10-13

- **No more Google login page after a restart.** Right after boot, before the network was up, Mimir could make Antigravity's CLI open Safari on Google's sign-in page. It now waits until the network is ready.
- Antigravity's second quota reads Claude, not Claude/GPT. GPT is being dropped from Antigravity.
- **An old reading looks old.** A card Mimir can't refresh turns grey instead of showing days-old numbers in green. That includes a Codex login whose token has expired, which used to pass as live.
- **Click a grey card to sign back in.** For Claude and Codex, Mimir has the CLI renew its own expired login, then reads the card again.

### [3.1-beta.1] - 2026-10-10

I hope you managed to get into the Claude Startup program, because this version is all about showing more than one account of the same LLM.

- **More than one account.** If you've set up a second Claude in the CLI, it gets its own card in both the popover and the widget. The same goes for Codex.
- **Plan info.** I added the plan (Claude Team, Codex Plus) next to the name. Click the plan to see which account it is.
- **Weekly limit.** Plans without one no longer show a full weekly bar.
- The Codex card reads Codex, not ChatGPT.

### [3.0] - 2026-10-05

**You loved the widgets. You're going to love this.**

A menu bar app. Reinvented.

Every pixel. Reimagined.

Incredibly beautiful. Incredibly simple. Incredibly Mimir.

The most powerful, most beautiful, most Mimir release we've ever made.

Revolutionary. Once again.

**The most Mimir Mimir ever.**

Design-wise, this is the release I'm happiest with. I redesigned the popover from scratch, and it now speaks the same language as the widgets on your desktop. Same Mimir, it just tells you more at a glance. 😊

#### What users are saying (if only they were real)

> "I didn't know I had a reset. Mimir told me it expired in two days. I used it and saved my week."
— A Mimir user ★★★★★★

> "I thought my Codex quota was gone and the card would sit at 0%. The Luna Reserve panel showed up and I kept working."
— Another Mimir user ★★★★★★

> "Turns out I had two resets and one was expiring tomorrow. I saw it when the chip turned red. Saved the other one for the weekend."
— Yet another Mimir user ★★★★★★

> "Mimir is where I first found out Claude gives me resets. I still can't find where Claude shows them."
— One more Mimir user ★★★★★★

> "My five-hour quota was about to run out and I got a notification. I left the rest for the evening and started fresh in the morning."
— A transformed Mimir user ★★★★★★

- **The popover, redesigned.** Each card fills from the left with your five-hour quota, with your weekly quota right below. What you see on the widget is what you see here.
- **Your resets at a glance.** A small chip tells you how many you have and when the next one expires. If one is about to lapse, it changes colour so you don't miss it. Notifications, too.
  - **Claude's resets are here too.** Mimir reads them from the Claude desktop app's own session.
  - **Codex [Luna Reserve](https://help.openai.com/en/articles/20001499-luna-reserve-in-codex-and-chatgpt-work) gets its own panel.** When your Codex quota runs out and you're moved to the reserve, you see that instead of a card stuck at 0%.
- **A more honest widget.** If Mimir isn't running, the widget dims, so you know the numbers are old.
- **Settings moved to the back of the card.** Tap the gear and the card flips. No more digging through the right-click menu.
- **Lots of little things fixed:** cut-off titles, settings that didn't fit the panel, links without the pointing hand.

Thanks to everyone who tried the betas. If something isn't right, please open an issue. I read every one.

### [3.0-beta.5] - 2026-09-30

- Settings fit the panel: no longer cut off with a single card, no empty space with several

### [3.0-beta.4] - 2026-09-29

The last beta before release. If no problems are reported or found, this will ship as the stable version.

- UI refinements
- Security review
- Code review and cleanup

### [3.0.0-beta.3] - 2026-09-29

- **Luna Reserve shows up.** When Codex moves you to Luna Reserve after the main quota runs out, it gets its own panel on the ChatGPT card, the way an Antigravity family does — instead of the card sitting at 0% while you keep working.
- **The widget no longer shows a frozen reading as live.** A window whose reset has passed reads as refilled, the countdown keeps moving between updates, and if Mimir isn't running the widget dims and a tap opens it.
- Long panel titles shrink to fit instead of being cut off.
- The pointing hand shows on every link in the popover.

### [3.0.0-beta.2] - 2026-09-28

Small improvements.

### [3.0.0-beta.1] - 2026-09-28

**Mimir 3.0. One glance. Everything.**

**The card is the widget.**
The popover now speaks the same language as the widget on your desktop. Your five-hour quota fills the card from the left; your week runs beneath it. One number, one picture.

**Your resets, at a glance.**
One chip shows how many you hold and when the nearest runs out. Its colour follows the urgency, so a reset you lose tomorrow never looks like one with a month to go.

**Claude's usage resets. For the first time.**
The quota resets Claude grants you are now in Mimir. Read with the Claude desktop app's own session — no disguises, just the honest answer.

**Your balance, always in view.**
Money and credit lines never hide behind a disclosure.

### [2.24] - 2026-09-28

#### Added
- **Join the beta, from the menu.** Right-click the menu bar icon and there's a switch for it. Turn it on and Mimir starts offering the beta releases of the next version; leave it off and nothing changes — a beta is never offered to anyone who didn't ask. Joining doesn't strand you either: when the next version ships for real, everyone lands on it together.
- **Codex says when its login has run out.** The card now names the fix — `codex login` — instead of quietly showing numbers that stopped moving.
- **Claude's cloud credit is on the card.** The credit that pays for cloud sessions, with what's left of it and the date it lapses — until now it was only visible inside Claude Code's own usage panel.

#### Changed
- The green dots beside the renewal credits are gone. A credit is either there or it isn't; there was no level for a colour to describe, so they were a column of green that meant nothing.

#### Fixed
- Mimir no longer refreshes Codex's login token or writes to the CLI's own `auth.json`. OpenAI hands out a refresh token that works exactly once, and Codex refreshes often; Mimir doing it in the background could take the token the CLI still held and sign you out of your own terminal. It reads that file now, and nothing more — the same rule the Claude side has always followed.
- A crash on launch that could be reached by pointing `CLAUDE_CONFIG_DIR` somewhere other than `~/.claude`.

### [2.23] - 2026-09-23

#### Added
- **Antigravity quota without the IDE.** If you use only the `agy` CLI, Mimir had no way to see your quota: every source it tried looked for the IDE's separate language-server process or the Cockpit directory, and a CLI-only machine has neither. Mimir now asks the CLI itself, and the Antigravity card appears with the same grouped Gemini and Claude/GPT rows the IDE shows.

#### Changed
- **The menu bar glyph sits tighter.** The icon was drawn inside a square of empty space, leaving it small and adrift between its neighbours. It's now cropped to the glyph itself, so Mimir takes about as much room as the icons beside it — requested by [@ilkerutlu](https://github.com/ilkerutlu).

#### Fixed
- Clicking the menu bar icon while the panel was open reopened it instead of closing it. One click opens, the next closes.
- ⌘, opened a blank settings window. Mimir's settings live in the menu bar icon's right-click menu; the empty window is gone.
- Claude Code's `CLAUDE_CONFIG_DIR` is honoured. If you point Claude Code at a directory other than `~/.claude`, Mimir looks there too — the prompt-free status line hook was being written where Claude Code would never read it, so it silently did nothing.

### [2.22] - 2026-09-21

#### Fixed
- After an update, the widget gallery could keep showing only the sizes the previous version had — the Medium widget from 2.18 never appeared on a Mac that updated in place, until a logout. macOS held on to the old extension's registration. Mimir now re-registers its widget extension whenever its version changes, alongside the process restart it already did. Already stuck on 2.21? Run `pluginkit -a /Applications/Mimir.app/Contents/PlugIns/MimirWidgetExtension.appex && killall NotificationCenter`, or log out and back in.
- Publishing a release is retry-safe: the v2.21 release briefly pointed Sparkle at a download that didn't exist yet, so update checks failed until it was repaired.

### [2.21] - 2026-09-21

#### Fixed
- On the Small widget, a session that reset after midnight showed "Pzt 02:00" beside the number, and the row spilled past the edge — capsule and weekly reset with it. The session clock now shows the time alone; the countdown next to it already says which day.

### [2.20] - 2026-09-20

#### Added
- **The Small widget now tells the whole story.** The same language as Medium, stacked for a square: the face washed from the left by your five-hour quota, the number under the model's name with the reset time and the countdown beside it, and the week along the bottom as a capsule bar with its reset — weekday included. The week used to be invisible on Small; now it's there.
- **Notifications say when they arrived.** Every notification ends with its time — "· 16:42" — so a "back to 100%" from four hours ago no longer reads like it just happened.

#### Changed
- **The menu bar is the Mimir glyph alone.** The column of coloured dots is gone; the widgets carry the colour now, and the dots cost width on every menu bar.
- Widgets show at most 99% — a third digit never fit the Small face, and nobody acts differently on 100 versus 99. The data, the bars, and the notifications keep the real number.

#### Fixed
- On Small, a long weekday ("Cumartesi 11:58") pushed the capsule and the reset time past the edge, and a three-digit number squeezed the rest into "9…%". Weekdays are abbreviated there ("Cmt"), and the number never yields.
- The weekly percent on the capsule was too pale to read on a light face. It's white again in full colour; the cut-out is kept only for the modes that flatten colours.

### [2.19] - 2026-09-19

#### Fixed
- The medium widget's weekly percent vanished on the desktop whenever another app had focus, and with an accent colour set. macOS renders widgets in white in those modes, and the number was painted white on the bar. It's now cut out of the bar instead, so what's behind shows through — in every mode.

### [2.18] - 2026-09-19

#### Added
- **Introducing the Medium widget.** One model's whole story, on one surface. The five-hour window becomes the widget itself: what's left of your quota is how much of the face it covers, from the left. The number sits top right, with the reset time and the countdown beside it — all three on one line, the way they should be. The week runs along the bottom as a capsule bar: its percent inside the fill, its reset just below, weekday included. You know without looking; when you look, it's all there. Right-click, Edit Widget, pick your model.
- **Resets now name the day.** "Friday 19:00" instead of "19:00". A reset three days out no longer looks like this evening's. The Small widget gets this too.

#### Fixed
- Re-opening a running Mimir no longer shows an empty "Settings" window. Mimir lives in the menu bar; there was nothing to open.

### [2.17] - 2026-09-14

#### Fixed
- Widgets went blank after an update. The widget process macOS starts at login kept running the old copy of Mimir against an app bundle that had since been replaced, and every render came back empty — no crash, nothing in the logs. Mimir now notices on launch that its version changed, retires that stale process, and asks macOS for a fresh one, which comes up from the new bundle within seconds.

### [2.16] - 2026-09-14

#### Fixed
- Relaunching Mimir after a restart or a long sleep announced a refill that had come round hours earlier — "your 5-hour session is back to 100%" arrived next to the low warning for that same window sitting at 10%. A refill is now announced only when Mimir learns of it within 15 minutes; a later one is noted silently so the next reset still gets its notice.
- Claude Code drops a rate-limit window from its status line once that window's reset has passed. Mimir treated the remaining window as no reading at all and fell back to an older cache. The window Claude Code still reports is now used as-is, and the one it dropped shows as refilled — which, after a reset, it is.
- Antigravity's quota buckets are now told apart by their own id (`gemini-5h`, `gemini-weekly`, …) rather than a separate field that some responses leave out. Without it, both buckets read as the 5-hour window and one silently replaced the other, so the weekly row could vanish from the card. The old field is still honored when the id says nothing.

### [2.15] - 2026-09-06

#### Fixed
- A "quota running out" warning could arrive several times for the same 5-hour window. ChatGPT's reset time drifts forward while the window is still running, and each drift read as a new window. The warning now waits for that reset to actually come round before it can speak again.
- A quota sitting exactly on its warning threshold said nothing. The warning waited for one point below it — on a monthly window, whose threshold is 5%, that meant no word until 4%.

### [2.14] - 2026-09-05

#### Changed
- The card now reads by its numbers: countdowns, reset clocks, percentages and amounts are bright, while the words naming them step back. Same size and weight — only the tone separates a label from its number.
- Every quota block says which window it is — "5h session" above, "7d session" or "30d session" below. Antigravity puts its family first ("Gemini 5h"), since one card there holds more than one.
- Rows are named for what they hold. Claude's billing row is **Spending**: it shows money spent against your cap, which climbs, where a "credit" reads as something that counts down. Amounts use the currency symbol — `$18.40 / $40`.
- ChatGPT's **renewal credits** are listed one per line under a single heading, each with the date it lapses and how long that is.
- Fresh icons: a timer for the countdown, a plus for the renewal group, and a shared column so every icon and status dot lines up.

### [2.13] - 2026-09-05

#### Changed
- ChatGPT's **reset credits** are listed one per line under a "Renewal credits" heading — the date each one lapses, and how long that is. The old row showed a count with "first expires in …" underneath.
- The ChatGPT card names its blocks by window: "5h session" above, "7d session" or "30d session" below, from whatever length the service reports.
- New colour bands: green from 40%, amber 10–39%, red below 10%. Every low-quota notification now arrives as the reading turns red.

#### Fixed
- The monthly ChatGPT quota announced refills and warnings that had nothing to do with where the month was. Refills now follow the window's own reset time, a reply that omits the percentage no longer reads as 100%, and the warning threshold scales with the window's length.
- A "running out" warning is no longer repeated after every restart.

### [2.12] - 2026-09-04

#### Added
- ChatGPT's **reset credits** now warn you before they lapse: a notification 1 day, 5 hours and 1 hour before the first one expires. A reset credit clears a spent limit window, but it expires on its own if unused — and it is worth most late in a window that won't reset for days. A newly granted credit starts a fresh set of warnings.

#### Fixed
- Claude's card no longer shows a previous run's numbers. A cached reading was judged by age alone, so right after an update the new version could keep showing the old one's figures until the 5-minute window lapsed. The card still fills instantly at launch — it just can't skip its first live refresh any more.
- Switching Claude accounts left the previous account's percentages on the card: the cache showed them until it aged out, and the saved copy could show them for up to a day whenever a live reading failed. Mimir now notices the account changed and drops both. (A switch made purely through Claude Code's CLI is still missed — its token changes on every refresh, so there's no stable identity to compare.)

#### Removed
- The Medium widget is gone; the Small one stays. Usage data showed no one had ever placed a Medium widget, while its fixed four-row layout would have silently dropped a fifth quota row had one ever been added.

### [2.11] - 2026-08-24

#### Added
- The "couldn't fetch" notice at the top of the panel can now be dismissed with the × in its corner. Its menu-bar dots go with it, so nothing is left behind unexplained. Both come back when that provider reports data again, so a later outage is still announced.

#### Fixed
- A quota card restored from its saved copy — after a restart, or while the live source is unreachable — lost track of how long its window was and fell back to assuming a week. On a monthly window that showed the wrong label and counted down to a reset date that window never has.

### [2.10] - 2026-08-16

#### Fixed
- Antigravity's quota could stop updating when more than one Antigravity language server was running — the desktop app and the IDE each start their own, and a server that has just launched answers with an auth error while its sibling is serving fine. Mimir asked only the first one it found and gave up if that one didn't answer. It now tries each running server until one responds, so the card keeps updating.
- Anonymous usage telemetry was being sent to the wrong destination since 2.5.3, so none of it ever arrived. The signals themselves were unchanged — categorical only, no quota values, no account data — they simply went nowhere. Opting out still works exactly as before.

### [2.9] - 2026-08-14

#### Added
- **Extra credit you've bought** is now shown for all three providers, each under its own name — "Usage credit" for Claude, "Credit balance" for ChatGPT, "AI credit" for Antigravity. When there's no credit, the row isn't shown at all.
- ChatGPT also shows your **reset credits**: how many you have and how long before the first one expires. When you have none, the row isn't shown at all.

#### Changed
- Visual improvements throughout: every provider now sits in its own card, so the popover is easier to read.
- The Codex card is now called **ChatGPT** — that's the account the quota belongs to.
- Window and model names now match what each provider calls them, so the rows read the way you're used to seeing them.
- The window badges ("5h", "7d") are gone: the remaining time already says which window you're looking at, and the row is calmer without them.

#### Fixed
- Waking your Mac no longer causes a "rate limited" or "token expired" reading. The refresh that used to fire the instant the lid opened — racing the Wi-Fi reconnect and a token that expired during sleep — now waits a minute, and is skipped entirely after a short nap.
- Claude's spending row uses the API's own severity when it reports one, instead of always inferring "low" from 80% of the cap.

### [2.8] - 2026-08-09

#### Fixed
- Codex quota windows are now labelled with their real length instead of always "7d". Some accounts report a single month-long window where others still get a weekly one, so a month-long quota was being shown as resetting in a week. The badge now reads whatever length the API reports — "30d" for a month, "7d" for a week — taken from the window's full length, not the countdown, so it still says "30d" on day 27.

#### Internal
- The quota window's reported length is carried through to the popover and the widget, so any future window size labels itself correctly without a code change. When a provider reports no length, the plain weekly label is kept rather than a guessed number.

### [2.7] - 2026-07-31

#### Fixed
- Codex now shows the quota window you're actually on. OpenAI removed Codex's 5-hour limit, but the weekly allowance that replaced it was still labelled "5h" — with a countdown reading six days. Mimir now recognises each window by its real length, so you see the limit that actually applies; if the 5-hour window comes back, it appears again on its own.
- When a provider has no 5-hour window, the menu-bar dot and the widget now follow its weekly quota instead of showing a grey "no data" dot and dropping the widget row.
- Widget: the reset countdown is no longer cut off, and longer names like "Claude/GPT" fit without being clipped.

#### Internal
- Every push and pull request now builds the app and the widget and runs the tests on macOS.
- Codex quota windows are now recognised by how far their reset is when the API leaves out the window length, and either spelling of the reset field is accepted — so another change to OpenAI's payload can't quietly bring the mislabelled window back.
- Transient outages from the providers' usage APIs are no longer filed as app errors.

### [2.6] - 2026-07-09

#### Added
- Claude usage now works with the **Claude desktop app**, not just the Claude Code CLI. Mimir reads the desktop app's own session, so your real 5-hour and weekly numbers show up even if you never open the CLI. The first time, grant the one-time "Claude Safe Storage" keychain permission.
- Tap a stale Claude or Codex widget to refresh it right away.

#### Fixed
- Claude's card no longer freezes at 100% when no live source is reachable — you get your real numbers, or a clearly dimmed last-known estimate, instead of a card that vanishes or shows wrong percentages.
- Far fewer macOS keychain prompts: once you allow it, Mimir reads the token silently in the background and won't keep re-asking while it already has fresh data.
- No more false "weekly quota refilled" notifications caused by a momentary blip to 100%.
- Widgets now track the popover and menu bar closely instead of trailing them by several minutes, and per-model rows (like "Fable") and reset countdowns no longer disappear from a stale card.

### [2.5.5] - 2026-07-06

#### Fixed
- Mimir no longer breaks Claude Code's sign-in. It used to refresh Claude's login token itself, and because Anthropic rotates that token on every refresh, this could invalidate Claude Code's own session and force you to log in again. Mimir now only reads your current token and never touches the login — so it can't log you out. (If Claude Code is already asking you to sign in, log in once more; it won't recur.)
- The macOS keychain permission prompt should also appear far less often, since Claude Code no longer keeps getting logged out and rewriting its keychain entry.

### [2.5.4] - 2026-07-04

#### Fixed
- Claude's per-model quota (e.g. the new "Fable" model) shows up again — Anthropic changed how it reports this, and the previous format had quietly stopped updating.
- Claude sign-in is found again when Claude Code stores it under a newer login entry instead of an older leftover one.
- Credential files (Claude, Codex) are now written so they're never briefly world-readable to other apps on this Mac.

#### Internal
- Widget refreshes are throttled for routine percentage changes, so the system's refresh budget isn't spent needlessly.

### [2.5.3] - 2026-06-26

#### Changed
- Sparkle's update sheet now displays release notes with proper formatting — headings, bullet points, and a divider between English and Turkish sections — instead of raw markdown text.

#### Internal
- Usage telemetry expanded: app launches, popover opens, notifications sent (by service and type), and milowda link taps are now tracked anonymously.

### [2.5.2] - 2026-06-25

#### Changed
- The "data unavailable" notice now waits much longer before appearing — about 4.5 hours without fresh data instead of 15 minutes — so briefly closing the app no longer triggers it.

### [2.5.1] - 2026-06-25

#### Added
- New "data unavailable" cue: when a provider's live source can't be reached — for example Antigravity is closed — the widgets, panel, and menu-bar dots now say so clearly and offer to open the app (tap the widget, or the notice in the panel), instead of showing stale numbers or a vanished card. It only appears for apps you actually have installed.

### [2.5] - 2026-06-24

#### Added
- Menu-bar dots now grey out when a model's weekly (7g) quota is spent — matching the widgets and panel, so a full 5-hour session can't read as usable while the week is locked.

#### Changed
- Small widget: the percentage is a touch smaller and sits closer to its bar.
- Claude usage refreshes on its own again, so it stays current between opens (the previous read-only mode could leave Claude data stale on some setups).

#### Fixed
- Claude's 5-hour usage no longer briefly disappears right after its window resets — the live reading is trusted even while the API still reports the just-passed reset time.

### [2.4] - 2026-06-24

#### Added
- A model whose weekly (7g) quota is spent now reads as greyed-out/passive (widget and panel), so a full 5-hour limit can't masquerade as usable while the week is locked.
- Dedicated colour band for the weekly (7g) quota: green ≥50%, amber 10–50%, red below 10% (the 5-hour window keeps its 15% threshold).

#### Changed
- Small widget refresh: larger percentage, slimmer % sign, and the "5s" badge moved back into the header.
- Claude's 5-hour reset now also shows in the widget (falling back to the 5-hour window length when the provider omits it).
- Quota low/refill notifications reworded; messages now include the reset time and remaining duration.

#### Fixed
- Fixed Claude Code login being knocked out. To read Claude usage, Mimir was refreshing Claude Code's OAuth token; that token is single-use and shared with Claude Code, so Mimir's refresh could invalidate Claude Code's copy and drop its session. Mimir now accesses the Claude token read-only — it never refreshes it or writes to the keychain or file. When the token expires it shows the last-known values, and updates automatically once Claude Code refreshes its own token.
- Fixed the percent sign rendering incorrectly in notification text (e.g. "%%100").

### [2.3] - 2026-06-22

**Mimir, beyond the menu bar.**

Why open anything at all?
Not anymore! With Mimir 2.3, your quotas live right on your desktop.

Pick from two widgets — a single bold number or a tidy list of every 5-hour limit. Every percentage and bar glows with its status: green, amber, red. Tell the small one exactly which model to watch. Light mode, dark mode — flawless in both.

The whole picture, without lifting a finger. 😊

> "I put it on my desktop and now I stare at it all day. Am I working or watching quotas? Unclear."
> — **Kenan**, a very close friend of Eray's

> "Updated purely to see the widgets."
> — **Tayfun**, who still owes Eray ₺400

> "Claude was at 9% when I added the widget. I panicked — then thought, what an elegant panic."
> — **Selin**, a LinkedIn connection (they've never met)

> "Completely unbiased: the best widgets in the world."
> — anonymous, **Eray's mother**

> "I get to choose which model it shows? Say no more."
> — **Burak**, who needs something from Eray

#### Added
- macOS desktop widgets, in **two sizes**: a single big number (Small) and a compact list of every 5-hour limit (Medium). Each percentage and bar is coloured by how much you have left — green at 50% or above, amber between 15–50%, red below 15%.
- The Small widget is configurable: long-press → Edit Widget to choose exactly which model it shows. It defaults to whichever is closest to running out.
- Widgets follow the system appearance, in both light and dark mode.
- Right-click the menu-bar icon: toggle anonymous statistics, check for updates, quit Mimir.
- **Anonymous, privacy-first usage statistics**: only categorical info like which providers and widgets you use — your quotas, credits, account, and personal data are never sent. Turn it off anytime from the right-click menu.

### [2.2.2] - 2026-06-22

#### Changed
- The menu-bar dots now show one dot per 5-hour limit instead of one per service, so Antigravity's Gemini and Claude/GPT each get their own dot — you can tell at a glance that one is full while the other is spent. The dots arrange into a compact grid (a 2×2 when there are four).
- The menu-bar icon is a touch larger, filling the full height of the menu bar.

### [2.2.1] - 2026-06-21

#### Fixed
- The menu-bar status dots are back in the same order as the panel (Claude, Codex, Antigravity, top to bottom), so a dot's colour always lines up with the right service. A 2.2 regression could show, for example, a yellow Antigravity dot at the top while its card sat at the bottom of the panel.

### [2.2] - 2026-06-21

#### Fixed
- The menu-bar dots now always match the panel. Every service you're tracking keeps its dot, and a dot turns grey while its 5-hour reading is briefly missing — for example right after the window resets — instead of disappearing. So you'll never again see three services in the panel but only two dots.
- Mimir no longer pops the macOS keychain permission prompt in the background. It reads your Claude login from the credentials file or its own securely cached token, and only reaches for Claude Code's keychain item when you open Mimir yourself — so glancing at Codex or Antigravity never triggers a Claude prompt.

#### Changed
- The menu-bar dots are ordered to match the panel top to bottom, and the grey "no data yet" dot stays legible on both the light and dark menu bar.

### [2.1] - 2026-06-19

#### Fixed
- The macOS keychain no longer keeps asking for permission to read your Claude Code login. Mimir now keeps the token in memory and reads the keychain only at launch and around token expiry, instead of every few minutes.
- The menu-bar icon shows one status dot per service you actually use — no more grey placeholder dots when you track only one or two of Claude, Codex, and Antigravity.

### [2.0] - 2026-06-19

**The best Mimir there has ever been.**

Can a menu bar app really be this beautiful? With Mimir 2.0, yes.

We took everything you love and redesigned it from scratch: the session up front, colours that come alive with status, weekly limits clean and clear — all in a single frosted-glass panel. Flawless in light mode and dark.

The same Mimir; just better in every way. 😊

> "When I first opened it I said 'wow.' My wife heard me, looked, and said 'wow' too."
> — **Kenan**, a very close friend of Eray's

> "There's a light mode now, so I use it during the day too."
> — **Tayfun**, who owes Eray ₺400

> "My quota dropped into the red, the dot lit up, my heart broke — but the design is just so beautiful."
> — **Selin**, a LinkedIn connection (they've never met)

> "I'm completely unbiased: the best app in the world."
> — anonymous, **Eray's mother**

> "Everything in a single panel. I can't imagine anything better."
> — **Burak**, who needs something from Eray

#### Changed
- Redesigned popover. Each service now leads with its 5-hour session as a prominent row — name, a big percentage, and a thin progress bar — with the reset countdown and reset time beneath it. Weekly limits sit below as compact rows, each with a status dot, and any purchased usage credit is shown at the bottom. Antigravity lists its Gemini and Claude/GPT sessions separately.
- Quota level is now colour-coded everywhere (bar, percentage, and weekly dots): green at 50% or above, amber between 15–50%, red below 15%.
- The popover grows to show everything at once — no more inner scrolling — and the whole panel is now real glass: the desktop and windows behind it read through, gently blurred.

#### Added
- Light mode: the popover now follows the system appearance (light or dark).
- The version badge in the footer checks for updates when you click it; hovering it or the milowda link shows the pointer cursor.
- A column of three status dots next to the menu-bar icon shows the 5-hour status of Claude, Codex, and Antigravity at a glance (top to bottom) — green, amber, or red. Built for my brother İlker Utlu ([sigortadanismani.com](https://sigortadanismani.com)).

#### Fixed
- The macOS keychain no longer keeps asking for permission to read your Claude Code login. Mimir now reads it in-process instead of through the `security` command-line tool, so "Always Allow" sticks.

### [1.13] - 2026-06-17

#### Added
- Turkish localization: Mimir now displays in Turkish when macOS is set to Turkish, and in English otherwise — chosen automatically from the system language.

#### Changed
- Usage rows now lead with the remaining time; the reset clock moved to a secondary spot, and weekly windows show just the countdown. Claude's Sonnet weekly window is now always shown.

### [1.12] - 2026-06-16

#### Changed
- Crash reporting no longer flags normal dialogs (the update sheet or the login prompt) as "app not responding".

### [1.11] - 2026-06-15

#### Added
- First launch now offers to open Mimir automatically at login (toggleable later in System Settings › Login Items).

#### Fixed
- Security: OAuth credentials and the Antigravity language-server token are no longer passed as command-line arguments, so other local processes can't read them from the process table.
- The Antigravity info text and status labels are now in English, matching the rest of the app.

### [1.10] - 2026-06-15

#### Fixed
- Release builds are now Developer ID-signed and notarized by Apple, so macOS opens them without Gatekeeper warnings and Sparkle auto-updates install cleanly.

### [1.9] - 2026-06-15

#### Added
- Sparkle auto-update integration: "Check for updates" now uses the native Sparkle sheet instead of a browser redirect. The button moved from a separate line to an inline refresh icon next to the version number in the branding footer.

#### Changed
- Branding footer: "milowda" byline is now a clickable link to milowda.com/apps/mimir.

### [1.7] - 2026-06-15

#### Added
- Credit & billing tracking ([#8](https://github.com/erayendes/mimir/issues/8), [#9](https://github.com/erayendes/mimir/issues/9), [#10](https://github.com/erayendes/mimir/issues/10)): each service card now surfaces its financial layer when there is one — Antigravity shows the Google One AI credit balance, Codex shows the premium credit balance, and Claude shows pay-as-you-go billing usage (spent / monthly limit). All of it is read from data the existing integrations already fetch (no extra login), the row is omitted for accounts without credits/billing, and the menu-bar low badge also lights when a balance is below its threshold. (Antigravity credit expiry/activity and a dedicated Gemini quota card, [#11](https://github.com/erayendes/mimir/issues/11), are deferred — no reachable data source yet.)

### [1.6] - 2026-06-15

#### Added
- Mimir now refreshes Claude's OAuth token itself, the same way it already does for Codex and Antigravity. When the token is expired or within 5 minutes of expiry, it exchanges the stored refresh token for a fresh one and writes the rotated pair back to where it came from (the keychain entry, updated in place, or `~/.claude/.credentials.json`). So Claude usage stays live and correct without depending on Claude Code to refresh first — and because the new token is written back, Claude Code's own login keeps working. On refresh failure it falls back to last-known data and backs off rather than hammering the token endpoint

#### Fixed
- Claude could show a stale reading (or none at all) when its token wasn't being refreshed — e.g. a 5-hour window that had already reset shown as if current. Card data is now trusted by reset time rather than cache age (a window still within its reset shows; one that has reset is blanked), and the last-known reading is persisted, so the card stays correct and never silently vanishes
- App-hang reports on quit: the terminate-time Sentry flush blocked the main thread for up to 2s, tripping Sentry's own 2000 ms app-hang detector (MIMIR-4). The flush timeout is now 1s, safely under the threshold

### [1.5] - 2026-06-14

#### Changed
- Quota notifications reworked around the 5-hour and weekly windows. Live Claude/Codex warn once when the 5h window drops below 20% or the weekly window below 10%; the 5h "refilled" notice fires only after the window fully drains to 0% and resets to 100%, while the weekly "refilled" fires on every reset. Per-model rows no longer notify, and messages are now English with the live percentage and reset countdown
- Antigravity notifications limited to a single reliable event — its weekly refill. Usage/low and 5h alerts are dropped because Antigravity data is only live while the IDE is open; but the weekly reset time is deterministic and the quota can't be spent while the IDE is closed, so "weekly quota refilled" fires exactly when that time passes, even with the IDE closed and even if the quota was never touched

#### Fixed
- A service card could silently vanish on a transient failure. The last-known snapshot pattern (previously Antigravity-only) now covers Claude and Codex too: each service's last live reading is persisted and, when a live fetch fails, shown instead of hidden — fresh windows live-from-cache, reset-passed windows blanked, all-stale as a dimmed "güncel değil" card. Only a service that has never once produced a reading is hidden
- Claude no longer hammers the usage API with a dead token. Mimir reads the token's `expiresAt` and, if it has already expired, skips the API call entirely (this was what escalated to HTTP 429), showing last-known data with a "token expired — open Claude Code" note. Mimir stays read-only — it never refreshes Claude's token (which could rotate Claude Code's own credentials out from under it); live data returns automatically once Claude Code refreshes the keychain
- Added per-service fetch backoff: after an HTTP 429 (honoring `Retry-After`) or an expired token, Mimir parks that service from network polling for a cooldown and serves it from the snapshot, clearing the cooldown on the next live success

### [1.4] - 2026-06-12

#### Changed
- Antigravity now reflects its new grouped quota model. Antigravity moved quota off per-model limits and onto shared group buckets — a **Gemini** group and a **Claude + GPT** group, each with a weekly and a 5-hour window — exposed via the new `RetrieveUserQuotaSummary` language-server RPC. The card now shows four rows (Gemini · 5h, Gemini · Weekly, Claude/GPT · 5h, Claude/GPT · Weekly) sourced from that endpoint, instead of one row per model family from the old per-model `GetUserStatus` (which only ever carried the 5-hour window)

#### Fixed
- Popover height was locked at its 500pt maximum even when fewer cards were shown (e.g. only Codex running), leaving a large empty area below the branding footer. SwiftUI preference updates were being silently dropped inside the `TimelineView`/`ScrollView` hierarchy, so the height listener never saw the measured value. The popover is now sized directly from the measured content, so it shrinks and grows live as services appear, disappear, or expand their info panel

### [1.3] - 2026-06-10

#### Added
- In-app update check ([#20](https://github.com/erayendes/mimir/issues/20)): on launch and once per day, Mimir queries the GitHub Releases API and shows an unobtrusive banner at the top of the popover when a newer version is available; tapping it opens the release page in the browser
- Antigravity quota snapshot: the last live reading is persisted to disk, so quota and reset time stay visible after the IDE/Cockpit closes — until each model's reset time passes, after which the card is marked "güncel değil" instead of showing stale numbers

#### Changed
- Popover empty state ([#18](https://github.com/erayendes/mimir/issues/18)): services with no data are no longer rendered as meaningless "0%" rows; when nothing is running, a centred placeholder is shown, and a spinner appears while refreshing. A stale Antigravity snapshot ("güncel değil") is kept visible (dimmed) rather than hidden, so a closed IDE doesn't make the card silently vanish
- Antigravity card now has an (i) info icon explaining that quota is read from the local language server and that Antigravity must be open to refresh the data (last-seen values are shown while it's closed)

#### Fixed
- Antigravity quota and reset time were not shown even with the IDE open — the `lsof` port lookup was missing the `-a` flag, so the `-iTCP`/`-p` filters were OR'd instead of AND'd, returning every listening port on the system; probing dozens of wrong ports blew the 8-second fetch timeout and produced no data. Added `-a` so only the language server's own ports are probed

### [1.2.2] - 2026-06-10

#### Fixed
- App crashed immediately on launch on macOS 26 (Tahoe) — `UNUserNotificationCenter.getNotificationSettings` callback was called on a background thread while Swift 6 strict concurrency treated the closure as `@MainActor`-isolated, causing `dispatch_assert_queue_fail` → `EXC_BREAKPOINT`; switched to the async `notificationSettings()` API which suspends and resumes correctly

### [1.2] - 2026-06-10

#### Fixed
- Antigravity language server detection was looking for `language_server_macos` but binary is `bin/language_server`
- Antigravity Cockpit cache files older than 6 hours are now skipped — stale cache was showing 100% quota after exhaustion
- Gemini model variants (Flash/Pro, all tiers) merged into a single "Gemini" entry for cleaner display
- Claude model variants and GPT-OSS merged into a single "Claude" entry
- Removed misused `startProfiler`/`stopProfiler` calls; Sentry now flushes properly on app terminate

### [1.1] - 2026-06-10

#### Changed
- Menu bar now uses dedicated `MenuIcon.png` instead of `AppIcon.png` for better visibility
- `AppIcon.png` updated to full-bleed design (no padding/border)

#### Fixed
- Menu bar icon invisible in light theme — `MenuIcon.png` is now a proper template image
- `NSAppearance.currentDrawing()` replaced with correct API for macOS 14+

### [1.0] - 2026-06-10

#### Added
- Sentry crash and error monitoring (SDK 9.16.1) with breadcrumbs on every service refresh
- Automated `.zip` release pipeline via GitHub Actions on `v*` tag push

#### Changed
- Menu bar icon updated to new Mimir/Viking design with RGBA transparent background
- Icon pre-built at startup in two states (normal, low-quota); no disk I/O on 60s refresh ticks
- Low-quota indicator changed from red overlay to a red dot badge on the icon corner
- `--csrf_token` flag parsing now supports both space-separated and `=`-style formats
- Status item switched from `variableLength` to `squareLength` to prevent invisible zero-width button on macOS Sequoia
- Antigravity OAuth credentials now read from local credentials file instead of being hardcoded

#### Fixed
- Menu bar icon failed to appear on macOS Sequoia when SF Symbol loading returned nil silently — replaced with `AppIcon.png` loaded via `Bundle.main`
- Icon rendered with a visible square background artifact — replaced AppIcon.png with RGBA version and added circular `NSBezierPath` clip
- Menu bar icon was blurry on Retina displays due to `lockFocus` creating a 1× bitmap — replaced with deferred `NSImage` drawing handler that renders at native scale
- `contentTintColor` now explicitly reset on each refresh to prevent stale tint state

#### Security
- Fixed command injection in Antigravity language server integration: `csrf_token` read from `ps` output was interpolated directly into a shell string passed to `/bin/zsh -lc`, allowing a malicious process to execute arbitrary commands; replaced with direct `Process` + argument array call to `curl`, bypassing the shell entirely
- PID parsed from `ps` output is now validated as `Int` before use in shell commands
- Removed hardcoded Google OAuth client credentials from source code

### [0.2] - 2026-05-02

#### Added
- Live Codex usage fetching from the ChatGPT usage API using local Codex OAuth auth, with automatic token refresh
- Local Codex session JSONL parsing as a fallback when live usage data is unavailable

#### Changed
- Standardized quota display across all providers to show remaining percentage (`NN% left`)
- Reset countdown is now shown inline in the same row as the percentage

### [0.1] - 2026-04-01

#### Added
- Menu bar app with popover for Claude, Codex, Gemini, and Antigravity
- Claude session and weekly limit tracking via Claude Code OAuth (`~/.claude`)
- Codex premium credit and limit tracking from local session JSONL files
- Gemini Pro and Flash quota tracking via Google Cloud Quota API
- Antigravity model-level tracking via local language server and Cockpit integration
- Reset countdown timers for each service
- macOS light/dark mode support with monochrome menu bar icon
- Build and install script (`script/build_and_run.sh`)
- Automated DMG release pipeline via GitHub Actions

[Unreleased]: https://github.com/erayendes/mimir/compare/v2.1...HEAD
[2.1]: https://github.com/erayendes/mimir/compare/v2.0...v2.1
[2.0]: https://github.com/erayendes/mimir/compare/v1.13...v2.0
[1.13]: https://github.com/erayendes/mimir/compare/v1.12...v1.13
[1.12]: https://github.com/erayendes/mimir/compare/v1.11...v1.12
[1.11]: https://github.com/erayendes/mimir/compare/v1.10...v1.11
[1.10]: https://github.com/erayendes/mimir/compare/v1.9...v1.10
[1.9]: https://github.com/erayendes/mimir/compare/v1.7...v1.9
[1.7]: https://github.com/erayendes/mimir/compare/v1.6...v1.7
[1.6]: https://github.com/erayendes/mimir/compare/v1.5...v1.6
[1.5]: https://github.com/erayendes/mimir/compare/v1.4...v1.5
[1.4]: https://github.com/erayendes/mimir/compare/v1.3...v1.4
[1.3]: https://github.com/erayendes/mimir/compare/v1.2.2...v1.3
[1.2.2]: https://github.com/erayendes/mimir/compare/v1.2...v1.2.2
[1.2]: https://github.com/erayendes/mimir/compare/v1.1...v1.2
[1.1]: https://github.com/erayendes/mimir/compare/v1.0...v1.1
[1.0]: https://github.com/erayendes/mimir/compare/v0.2...v1.0
[0.2]: https://github.com/erayendes/mimir/compare/v0.1...v0.2
[0.1]: https://github.com/erayendes/mimir/releases/tag/v0.1

---

## Türkçe

Bu projedeki tüm önemli değişiklikler bu dosyada belgelenecektir.

Format [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) standardına,
sürümlendirme ise [Semantic Versioning](https://semver.org/spec/v2.0.0.html) kurallarına uygundur.

### [3.3.2] - 2026-12-21

#### Düzeltmeler

- Mimir artık bildirim gösterdiğinde kapanmıyor. 3.3.1'de her bildirimde kapanıyordu.

### [3.3.1] - 2026-12-11

#### Yeni

- Güncellemeler artık arka planda indiriliyor. Hazır olunca popover'da "Yeniden Başlat" düğmesi görünüyor. Düğmeye basılmazsa güncelleme, Mimir bir sonraki kez kapatıldığında kurulur.
- Güncellemeden sonra açılan pencere, yeni sürümde nelerin değiştiğini gösteriyor.

#### İyileştirmeler

- Kullanım istatistikleri artık TelemetryDeck yerine Google Analytics for Firebase'e gönderiliyor. Çökme raporları da Sentry yerine Firebase Crashlytics'e gönderiliyor.
- Menüdeki "Kullanım ve çökme raporları" ayarı ikisini birden kapatıyor. Önceden çökme raporları kapatılamıyordu.

#### Düzeltmeler

- Sağlayıcı sıfırlanma zamanını geç bildirdiğinde düşük kota uyarısı artık üst üste gelmiyor.

### [3.3] - 2026-12-03

**Kartlar sorunu söylüyor.** Giriş süresi dolunca kart, sayıların yerine çalıştırmanız gereken komutu gösteriyor; karta tıklayınca o hesabın girişini çalıştıran bir Terminal penceresi açılıyor. Claude Code süresi dolan token'ı kendisi yenileyebiliyorsa kart "Claude Code'u açın." diyor. Kotası biten kart hangi kotanın bittiğini (5 saatlik, haftalık ya da 30 günlük) söylüyor, dolmasına kalan süreyi ve dolacağı zamanı kırmızıyla gösteriyor. Widget da aynısını gösteriyor.

**Tahmin ilk yüzdeyle başlıyor.** Haftalık pencerenin tahmini bir şey harcanır harcanmaz başlıyor: ilk gün içinde harcadığınız, o günün tamamının kullanımı sayılıyor; böylece yoğun bir sabah haftalık tüketim gibi okunmuyor. Hiç harcama yokken balon, tahmin için henüz yeterli kullanım olmadığını söylüyor. Yoğun kullanımdan sonra bıraktığınızda çubuk birkaç saat içinde haftanın ortalamasına doğru duruluyor.

**Model kotaları penceresini söylüyor**: "Fable · 7g" gibi. Popover'ın başlığı yerinde kalıyor, kartlar altından kayıyor.

Antigravity: Gemini 4 Argon Gemini kotasından sayılıyor, IDE kapalıyken Claude modelleri kartta kalıyor ve hiç kullanılmamış bir model artık 1970'te sıfırlanıyor gibi görünmüyor.

### [3.3-beta.6] - 2026-12-02

**Tahmin ilk yüzdeyle başlıyor.** Haftalık pencerenin tahmini artık bir gün beklemiyor: ilk gün içinde harcadığınız, o günün tamamının kullanımı sayılıyor; böylece yoğun bir sabah haftalık tüketim gibi okunmuyor. Hiç harcama yokken balon, kotanın tamamının kullanılmayacağını söylemek yerine tahmin için henüz yeterli kullanım olmadığını söylüyor.

Popover'ın başlığı yerinde kalıyor, kartlar altından kayıyor. Antigravity'nin Claude'u yeniden Gemini gibi kendi panelinde.

Sentry 9.32.0 ve Sparkle 2.10.1.

### [3.3-beta.5] - 2026-11-28

**Model kotaları penceresini söylüyor.** Karttaki her model çipi hangi pencereyi saydığını gösteriyor: "Fable · 7g" gibi. Antigravity'nin Claude'u artık ayrı bir panel yerine Gemini'nin altında iki çip olarak duruyor: "Claude · 5s" ve "Claude · 7g".

Kotası biten kart, geri sayımı ve sıfırlanma zamanını normal karttaki gibi tek satırda gösteriyor; küçük widget'ta ikisi başlığın altında alt alta.

Antigravity: Gemini 4 Argon artık Google'ın bildirdiği gibi Gemini kotasından sayılıyor ve kartta ayrı bir satır olarak kalmıyor.

### [3.3-beta.4] - 2026-11-27

**Biten giriş terminalde açılıyor.** Girişi biten karta popover'da ya da widget'ta tıkladığınızda Mimir, o hesabın girişini çalıştıran bir Terminal penceresi açıyor: Claude Code'un kendisi (ikinci hesapta kendi klasörüyle) ya da `codex login`. Claude Code süresi dolan token'ı kendisi yenileyebiliyorsa kart yeniden giriş istemek yerine "Claude Code'u açın." diyor.

Kotası biten kart artık hangi kotanın bittiğini söylüyor: 5 saatlik, haftalık ya da 30 günlük.

Antigravity: IDE kapalıyken Claude modelleri karttan ve widget'tan kaybolmuyor.

### [3.3-beta.3] - 2026-11-26

Girişi biten kart ne çalıştırmanız gerektiğini daha kısa söylüyor ("Claude Code'a /login olun.", "Codex'e codex login olun."); not, popover'da ve widget'ta kotası biten kartın geri sayımıyla aynı hizada. Kotası biten pencerenin geri sayımı ve sıfırlanma günü artık kırmızı.

### [3.3-beta.2] - 2026-11-26

Widget: girişi biten kartın notu artık ikonun altından başlıyor; ne çalıştırmanız gerektiği kesilmeden, tamamen görünüyor.

### [3.3-beta.1] - 2026-11-26

**Kartlar sorunu söylüyor.** Giriş süresi dolunca kart, sayıların yerine çalıştırmanız gereken komutu gösteriyor: Claude Code'da `/login`, Codex için `codex login`. Yüzde 0'a inen kota, dolmasına kalan süreyi ve dolacağı gün ile saati gösteriyor; önce haftalık ya da 30 günlük pencere, sonra beş saatlik. Widget da aynısını gösteriyor.

**Tempo yoğun kullanımdan sonra duruluyor.** Yoğun kullanım haftalık çubuğu yine hemen kırmızıya çeviriyor. Kullanmayı bıraktığınızda son günün yoğunluğu birkaç saat içinde haftanın ortalamasına doğru sönüyor; kalan kota yetecekse çubuk önce sarıya, sonra yeşile dönüyor.

Antigravity: hiç kullanılmamış bir model artık 1970'te sıfırlanıyor gibi görünmüyor.

### [3.2] - 2026-11-21

**Yüzde değil, tempo.** Haftalık ve 30 günlük çubuklar artık mevcut temponuzun sıfırlanmaya kadar yetip yetmeyeceğine göre renkleniyor. Çubuktaki işaret, eşit kullanımda olmanız gereken yeri gösteriyor; kırmızı çubuklar ne kadar kotasız kalacağınızı söylüyor. Karta tıklayınca kart dönüyor: hesabın e-postası, bu tempoyla kotanın ne zaman biteceği ya da ne kadarının kullanılmadan kalacağı. Widget da aynı renkleri gösteriyor. Tahmin fikri ve yöntemi [@ilkerutlu](https://github.com/ilkerutlu)'nun paylaştığı betikten geliyor, teşekkürler.

**Kotanız terminalde.** Parolasız Claude takibi açıkken Claude Code'da ve Antigravity'nin `agy`'sinde bir satır çıkıyor: modelin adı, her pencere için renkli bir çubuk, kalan yüzde ve sıfırlanmaya kalan süre, Mimir'in temposuna göre. Fable seçiliyken haftalık kısım Fable'ın kendi kotası. Codex'e kendi beş saatlik ve haftalık limit öğeleri ekleniyor. Önceden bir durum satırınız varsa Mimir ikisini birden mi, yalnızca kendisininkini mi, yalnızca sizinkini mi göstereceğini soruyor.

**Daha az anahtar zinciri penceresi.** Mimir, Claude Code girişini Claude Code gibi macOS'in `security` aracıyla okuyor; böylece her token yenilemesinden sonra parola penceresi geri gelmemeli. Mimir açılınca gri Claude kartı için artık `claude doctor` çalıştırmıyor.

Ayrıca: Claude'un yenileme hakları neyi yenilediğini söylüyor (Haftalık ya da Fable), Claude'un 200 dolarlık planı Ultra olarak görünüyor, Codex planları paketini gösteriyor (Pro 100, Pro 200). Antigravity kotaları Mac açıldıktan sonra daha erken geliyor, Gemini.app'in kurduğu Antigravity de bulunuyor ve biten kota karttan kaybolmak yerine %0 gösteriyor. Menü çubuğu simgesi etkin olmayan ekranda soluklaşıyor.

### [3.2-beta.8] - 2026-11-19

Claude Code girişi için anahtar zinciri parola penceresi artık geri gelmemeli. Claude Code token'ını her yenilediğinde anahtar zinciri kaydını yeniden yazıyor, macOS da Mimir'in "Her Zaman İzin Ver" iznini bununla birlikte siliyordu. Mimir artık kaydı, Claude Code'un kendisi gibi, izin gerektirmeyen macOS `security` aracıyla okuyor. İkinci Claude hesapları da buna dahil.

Claude Code'da ya da agy'de kendi durum satırınız varsa, Parolasız Claude takibini açınca nasıl görüneceği soruluyor: ikisi birden (önce sizinki, altında Mimir'inki), yalnızca Mimir'inki ya da eskisi gibi yalnızca sizinki. Önceden kuranlara bir sonraki açılışta bir kez soruluyor. Takibi kapatınca satırınız yine geri geliyor.

### [3.2-beta.7] - 2026-11-17

Claude Code'un ve Antigravity'nin `agy`'sinin durum satırı artık her pencere için renkli, 10 hücrelik bir çubuk ve sıfırlanmaya kalan süreyi gösteriyor: `Opus 5.5  5h ███████░░░ 70% 2h15m  ·  7d ███░░│░░░░ 25% 3d4h`. Satır "Mimir" yerine seçili modelin adıyla başlıyor.

Haftalık kısım Mimir'in temposuna uyuyor: yeşil, amber ya da kırmızı; kırmızıda ne kadar kotasız kalınacağını söyleyen bir not; eşit tempoda olmanız gereken yerde ince beyaz bir çizgi (pencerenin ilk gününde yok). Dar terminalde önce geri sayımlar, sonra çubuklar kalkıyor.

Claude Code'da Fable seçiliyken 7 günlük kısım, tüm modellerinki yerine Fable'ın kendi haftalık kotasını gösteriyor.

Mimir açılınca gri bir Claude kartı için artık `claude doctor` çalıştırmıyor. Claude Code orada girişini yeniliyor, Mimir'in anahtar zinciri iznini de siliyordu; bu yüzden macOS'in anahtar zinciri parola penceresi günde birkaç kez geri geliyordu. Gri Claude kartı artık Claude Code'u bir sonraki kullanışınızda yenileniyor.

### [3.2-beta.6] - 2026-11-16

Antigravity CLI'ının durum satırı artık seçili modelin adını gösteriyor; örneğin "Mimir  Gemini 3.8 Flash  5h 99%  ·  7d 99%". Gemini 4 Argon kendi kotasını, Claude ve GPT-OSS modelleri ortak kotayı gösteriyor.

agy'nin durum satırı Antigravity kartını da besliyor: verisi 30 dakikadan yeniyken Mimir ayrıca agy çalıştırmıyor. Codex'in limit öğeleri ek Codex hesaplarına da ekleniyor.

Antigravity: boş model listesi artık sahte %0 satırları göstermiyor; Argon gibi eksik bir grup başka kaynaktan tamamlanıyor; bitmeyen bir agy çalışması 45 saniye sonra durduruluyor.

Claude: yalnızca MCP girişi ya da boş token içeren keychain kaydı artık geçerli girişi gizlemiyor; Mimir başka kaynağa geçtiğinde sıfırlama hakları korunuyor; Ultra hesaplarda fazladan beş saatlik çubuk görünmüyor.

Sıfırlama ileri kayarsa "kota yenilendi" bildirimi de onunla birlikte kayıyor, erken gelmiyor.

### [3.2-beta.5] - 2026-11-14

Kartın ön yüzü sadeleşti: çubukta yalnızca yüzde var, solda ve dolgunun üstünde beyaz. Ok ve "kotasız" notu kalktı, widget'ta da.

Karta tıklayınca arka yüzü açılıyor: hesabın e-postası ve mevcut tempoyla kotanın ne kadar süreceği, ardından ne kadar kotasız kalınacağı ya da ne kadarının kullanılmayacağı yazıyor. Bir tıklama daha ön yüze döndürüyor.

Tempo artık yaklaşık bir günlük veri birikince son günün kullanımına göre hesaplanıyor; yavaşlayınca tahmin de yumuşuyor.

Claude Code'un status line'ı artık Mimir'in geri kalanı gibi kalan yüzdeyi gösteriyor. Antigravity'nin CLI'ı (agy) aynı Mimir satırını, Codex'in status line'ı da kendi beş saatlik ve haftalık limitlerini gösteriyor. Üçü de "Parolasız Claude takibi" ayarına bağlı.

Menü çubuğu simgesi, etkin olmayan ekranda diğer simgeler gibi soluklaşıyor.

### [3.2-beta.4] - 2026-11-13

Mac açıldıktan sonra Antigravity kotaları daha erken görünüyor: ilk beş dakikada Mimir beş dakika beklemek yerine yaklaşık her dakika yeniden deniyor.

Gemini.app ile kurulan Antigravity artık bulunuyor.

Biten Antigravity kotası artık karttan kaybolmuyor, %0 olarak görünüyor.

### [3.2-beta.3] - 2026-11-12

Haftalık ve 30 günlük kota çubukları artık kalan yüzdeye göre değil, mevcut kullanım hızıyla kotanın sıfırlanmaya yetip yetmeyeceğine göre renkleniyor. (Az farkla erken bitecek kotalar için pencere süresinin yaklaşık %2'si kadar pay var.)

Çubuğun içindeki ok, dengeli kullanımda kotanın nerede olması gerektiğini gösteriyor.

Yalnızca kırmızı çubuklarda kotasız kalınacak süre yazıyor; örneğin “≈2 gün kotasız”.

Çubuğa tıkladığınızda açılan baloncuk, kotanın tahmini bitiş zamanını veya sıfırlandığında kalacak oranı gösteriyor. (İlk 24 saatte, 30 günlük kotada ilk 36 saatte, bunun yerine tahminin ne zaman başlayacağı yazıyor.)

Widget de artık aynı renkleri ve aynı oku gösteriyor.

Beş saatlik kotalar ve bildirimler değişmedi.

Kotanın ne zaman biteceğini tahmin etme fikri de bunu hesaplama yöntemi de [@ilkerutlu](https://github.com/ilkerutlu)'nun paylaştığı tahmin betiğinden geliyor, ikisi için de teşekkürler.

### [3.2-beta.2] - 2026-11-11

Claude yenileme haklarının türü (Haftalık ya da Fable) artık kartta görünüyor.

### [3.2-beta.1] - 2026-11-11

Bildirim metinleri optimize edildi.

Antigravity gösterimlerinde düzeltmeler yapıldı.

Codex plan isimlerinde paket gösterimi eklendi. Pro → Pro 100, Pro 200 gibi.

Claude'un 200 dolarlık planı artık Ultra adıyla görünüyor.

Claude yenileme haklarında hakkın türü yazıyor: Haftalık ya da Fable.

### [3.1] - 2026-10-27

Aynı modele ait birden fazla hesabınız varsa, artık onları da ayrı kartlarda ve widget'larda görebilirsiniz. Bu yüzden her kartta modelin planı da yazıyor. Hatta plana tıklarsanız hangi hesaba ait olduğunu da görebilirsiniz.

Bazı planlarda haftalık kota yokmuş. Mimir bunları dolu gösteriyordu ama artık düzeldi.

Eğer bir kart veri alamadıysa gri görünüyor. Popover açıldığında hemen bilgileri tazeliyor. [Technologiaaaa](https://www.youtube.com/shorts/ZrgFhEojipE)

Claude'un Fable'ı ve Antigravity'nin Argon'u sadece haftalık kotaları olduğu için kartın altında renkli bir satır olarak görünüyor.

### [3.1-beta.5] - 2026-10-24

Widget'ın modelini seçerken Antigravity'nin Claude'unun altında artık Antigravity yazıyor, Claude Code ile karışmıyor.

Codex planınızda ek bir kota varsa (Luna Reserve gibi), widget ve menü çubuğu yine Codex'in kendi kotasını gösteriyor, ek kotayı değil.

Sadece `claude -p` ile kullanılan ikinci bir Claude hesabı için Mimir, açıldığında anahtar zinciri parolasını her yenilemeden sonra değil, token başına en fazla bir kez soruyor.

### [3.1-beta.4] - 2026-10-22

Aynı modele ait birden fazla hesabınız varsa, artık onları da ayrı kartlarda ve widget'larda görebilirsiniz. Bu yüzden her kartta modelin planı da yazıyor. Hatta plana tıklarsanız hangi hesaba ait olduğunu da görebilirsiniz.

Bazı planlarda haftalık kota yokmuş. Mimir bunları dolu gösteriyordu ama artık düzeldi.

Eğer bir kart veri alamadıysa gri görünüyor. Popover açıldığında hemen bilgileri tazeliyor. [Technologiaaaa](https://www.youtube.com/shorts/ZrgFhEojipE)

Claude'un Fable'ı ve Antigravity'nin Argon'u sadece haftalık kotaları olduğu için kartın altında renkli bir satır olarak görünüyor.

### [3.1-beta.3] - 2026-10-20

Aynı modele ait birden fazla hesabınız varsa, artık onları da ayrı kartlarda ve widget'larda görebilirsiniz. Bu yüzden her kartta modelin planı da yazıyor. Hatta plana tıklarsanız hangi hesaba ait olduğunu da görebilirsiniz.

Bazı planlarda haftalık kota yokmuş. Mimir bunları dolu gösteriyordu ama artık düzeldi.

Eğer bir kart veri alamadıysa gri görünüyor. Üzerine tıklarsanız kendini yeniliyor. [Technologiaaaa](https://www.youtube.com/shorts/ZrgFhEojipE)

Claude'un Fable'ı ve Antigravity'nin Argon'u sadece haftalık kotaları olduğu için kartın altında renkli bir satır olarak görünüyor.

Gemini kartı Argon'un kotası bitince boş görünüyordu, o da düzeldi.

### [3.1-beta.2] - 2026-10-13

- **Yeniden başlatınca Google giriş sayfası açılmıyor.** Mac açılır açılmaz, ağ daha bağlanmadan Mimir, Antigravity CLI'ının Safari'de Google giriş sayfasını açmasına yol açabiliyordu. Artık ağ hazır olana kadar bekliyor.
- Antigravity'nin ikinci kotasında Claude/GPT değil Claude yazıyor. GPT, Antigravity'den kaldırılıyor.
- **Eski veri eski görünüyor.** Mimir'in güncelleyemediği kart, günler önceki sayıları yeşille göstermek yerine griye dönüyor. Süresi dolmuş Codex girişi de buna dahil; önceden canlı gibi görünüyordu.
- **Gri karta tıklayınca oturum yenileniyor.** Claude ve Codex'te Mimir, CLI'ın kendi süresi dolmuş girişini yenilemesini sağlıyor, sonra kartı yeniden okuyor.

### [3.1-beta.1] - 2026-10-10

Umarım Claude Startup programına katılma fırsatını yakalamışsınızdır. Çünkü bu versiyonda birden fazla aynı LLM hesabını göstermek üzerine çalışıyoruz.

- **Birden fazla hesap.** Eğer CLI'da ikinci bir Claude kurduysanız, hem popover'da hem widget'ta kendi kartını alıyor. Bu Codex için de geçerli.
- **Plan bilgisi.** Model adının yanına plan bilgisini (Claude Team, Codex Plus) ekledim. Plana tıklayınca hangi hesabınız olduğu görünüyor.
- **Haftalık limit.** Olmayan planlarda artık dolu bir haftalık çubuk görünmüyor.
- Codex kartında ChatGPT değil Codex yazıyor.

### [3.0] - 2026-10-05

**Widget'ları sevdiniz. Buna bayılacaksınız.**

Bir menü çubuğu uygulaması. Yeniden icat edildi.

Her piksel. Yeniden düşünüldü.

İnanılmaz derecede güzel. İnanılmaz derecede sade. İnanılmaz derecede Mimir.

Şimdiye kadar yaptığımız en güçlü, en güzel, en Mimir sürüm.

Devrim niteliğinde. Bir kez daha.

**Bugüne kadarki en Mimir Mimir.**

Bu, tasarım açısından içime en çok sinen sürüm oldu. Popover'ı baştan tasarladım; artık masaüstündeki widget'larla aynı dili konuşuyor. Aynı Mimir, sadece bir bakışta daha çok şey anlatıyor. 😊

#### Kullanıcılardan gelen yorumlar (keşke gerçek olsa)

> "Bir yenileme hakkım olduğunu bilmiyordum. Mimir söyledi, bitmesine iki gün varmış. Kullandım, haftam kurtuldu."
— Bir Mimir kullanıcısı ★★★★★★

> "Codex kotam bitti sandım, kart %0'da kalacak diye bekledim. Luna Reserve paneli açıldı, çalışmaya devam ettim."
— Bir başka Mimir kullanıcısı ★★★★★★

> "İki yenileme hakkım varmış, biri yarın bitiyormuş. Çip kırmızıya dönünce gördüm. Öbürünü hafta sonuna sakladım."
— Bir Mimir kullanıcısı daha ★★★★★★

> "Claude'da sıfırlama hakkım olduğunu ilk kez Mimir'den öğrendim. claude'de nerede yazdığını hâlâ bulamadım."
— Daha başka bir Mimir kullanıcısı ★★★★★★

> "Beş saatlik kotam bitmek üzereymiş, bildirim geldi. Kalan işi akşama bıraktım, sabah tertemiz başladım."
— Başkalaşmış bir Mimir kullanıcısı ★★★★★★

- **Popover baştan tasarlandı.** Her kart beş saatlik kotanızla soldan doluyor, haftalık kotanız hemen altında. Widget'ta nasıl görüyorsanız burada da öyle.
- **Yenileme haklarınız bir bakışta.** Küçük bir çip kaç hakkınız olduğunu ve sıradakinin ne zaman biteceğini söylüyor. Bitmek üzere olan varsa rengi değişiyor, kaçırmıyorsunuz. Bildirimler de cabası.
  - **Claude'un yenileme hakları da geldi.** Mimir bunları Claude masaüstü uygulamasının kendi oturumundan okuyor.
  - **Codex [Luna Reserve](https://help.openai.com/en/articles/20001499-luna-reserve-in-codex-and-chatgpt-work)'ün kendi paneli var.** Codex kotanız bitip sizi yedeğe geçirdiğinde, %0'da takılı bir kart yerine onu görüyorsunuz.
- **Widget daha dürüst.** Mimir çalışmıyorsa widget soluklaşıyor; sayıların eski olduğunu bilin.
- **Ayarlar kartın arkasına taşındı.** Dişliye basın, kart dönsün. Sağ tık menüsünde aramanıza gerek kalmadı.
- **Bir sürü küçük şey düzeltildi,** kesilen başlıklar, panele sığmayan ayarlar, el imleci çıkmayan bağlantılar.

Betaları deneyen herkese teşekkürler. Olmaması gereken bir şey olursa lütfen issue açın, hepsini okuyorum.

### [3.0-beta.5] - 2026-09-30

- Ayarlar panele tam oturuyor: tek kartta kesilmiyor, çok kartta altında boşluk kalmıyor

### [3.0-beta.4] - 2026-09-29

Yayın öncesi son beta sürümü. Sorun bildirimi gelmez ya da herhangi bir sorunla karşılaşılmazsa bu sürüm kararlı sürüm olarak yayınlanacak.

- UI düzenlemeleri
- Güvenlik testleri
- Code review ve temizlik

### [3.0.0-beta.3] - 2026-09-29

- **Luna Reserve görünüyor.** Ana kota bitince Codex seni Luna Reserve'e geçirdiğinde, ChatGPT kartında ona ait ayrı bir panel çıkıyor — Antigravity ailelerindeki gibi. Kart artık sen çalışmaya devam ederken %0'da takılı kalmıyor.
- **Widget donmuş bir okumayı artık canlı gibi göstermiyor.** Reset'i geçmiş pencere dolmuş sayılıyor, geri sayım güncellemeler arasında da ilerliyor; Mimir çalışmıyorsa widget soluklaşıyor ve dokununca Mimir açılıyor.
- Uzun panel başlıkları kesilmek yerine küçülerek sığıyor.
- Popover'daki her bağlantıda el imleci görünüyor.

### [3.0.0-beta.2] - 2026-09-28

Küçük iyileştirmeler.

### [3.0.0-beta.1] - 2026-09-28

**Mimir 3.0. Tek bakış. Her şey.**

**Kart, widget'ın ta kendisi.**
Popover artık masaüstündeki widget'la aynı dili konuşuyor. Beş saatlik kota kartı soldan dolduruyor, haftalık kota altında akıyor. Tek bir sayı, tek bir resim.

**Yenileme hakların, bir bakışta.**
Kaç hakkın olduğunu ve en yakınının ne zaman bittiğini tek bir çip gösteriyor. Rengi aciliyete göre değişiyor. Yarın bitecek hak, bir ay süresi olan hakla aynı görünmüyor.

**Claude'un sıfırlama hakları, ilk kez.**
Claude'un tanıdığı kota sıfırlamaları artık Mimir'de. Claude masaüstü uygulamasının kendi oturumuyla okunuyor; kılık değiştirmeden, dürüstçe.

**Bakiyen hep gözünün önünde.**
Para ve kredi satırları hiçbir açılır menünün arkasına saklanmıyor.

### [2.24] - 2026-09-28

#### Eklendi
- **Menüden beta'ya katıl.** Menü çubuğu simgesine sağ tıkla, orada bir anahtar var. Açarsan Mimir bir sonraki sürümün beta'larını sunmaya başlar; kapalı bırakırsan hiçbir şey değişmez — beta, istemeyen hiç kimseye önerilmez. Katılmak seni yalnız da bırakmaz: sonraki sürüm gerçekten çıktığında herkes aynı yerde buluşur.
- **Codex oturumu bittiğinde söylüyor.** Kart artık çözümü de yazıyor — `codex login` — donmuş sayıları sessizce göstermek yerine.
- **Claude'un bulut kredisi kartta.** Bulut oturumlarını karşılayan kredi, kalanı ve biteceği tarihle birlikte — şimdiye kadar yalnızca Claude Code'un kendi kullanım panelinde görünüyordu.

#### Değiştirildi
- Yenileme haklarının yanındaki yeşil noktalar kaldırıldı. Bir hak ya vardır ya yoktur; rengin anlatacağı bir seviye yoktu, sadece anlamsız bir yeşil sütundu.

#### Düzeltildi
- Mimir artık Codex'in oturum jetonunu yenilemiyor ve CLI'ın kendi `auth.json` dosyasına yazmıyor. OpenAI'ın verdiği yenileme jetonu tam bir kez çalışıyor ve Codex sık sık yeniliyor; Mimir'in arka planda aynı şeyi yapması, CLI'ın elindeki jetonu tüketip seni kendi terminalinden çıkarabiliyordu. Artık o dosyayı yalnızca okuyor — Claude tarafının baştan beri uyduğu kuralın aynısı.
- `CLAUDE_CONFIG_DIR` değişkenini `~/.claude` dışına yönlendirenlerde açılışta çökmeye yol açabilen bir hata.

### [2.23] - 2026-09-23

#### Eklendi
- **IDE olmadan Antigravity kotası.** Yalnız `agy` komut satırını kullanıyorsanız Mimir kotanızı hiç göremiyordu: denediği her kaynak ya IDE'nin ayrı dil sunucusu sürecini ya da Cockpit dizinini arıyordu, komut satırı kullanıcısında ikisi de yok. Mimir artık doğrudan komut satırına soruyor; Antigravity kartı, IDE'dekiyle aynı Gemini ve Claude/GPT satırlarıyla geliyor.

#### Değiştirildi
- **Menü çubuğundaki simge daha derli toplu.** Simge boş bir karenin içine çiziliyordu; hem küçük kalıyor hem komşularının arasında savruk duruyordu. Artık simgenin kendi sınırlarına kırpılıyor, Mimir yanındaki simgeler kadar yer kaplıyor — [@ilkerutlu](https://github.com/ilkerutlu)'nun isteği üzerine.

#### Düzeltildi
- Panel açıkken menü çubuğu simgesine tıklamak paneli kapatmak yerine yeniden açıyordu. Artık bir tık açıyor, sonraki kapatıyor.
- ⌘, boş bir ayarlar penceresi açıyordu. Mimir'in ayarları menü çubuğu simgesine sağ tıkta; boş pencere kaldırıldı.
- Claude Code'un `CLAUDE_CONFIG_DIR` değişkeni artık dikkate alınıyor. Claude Code'u `~/.claude` dışında bir dizine yönlendirdiyseniz Mimir de oraya bakıyor — istemsiz durum satırı kancası Claude Code'un hiç okumayacağı bir yere yazılıyor, yani sessizce hiçbir şey yapmıyordu.

### [2.22] - 2026-09-21

#### Düzeltildi
- Güncelleme sonrası widget galerisi yalnız önceki sürümün boyutlarını göstermeye devam edebiliyordu — 2.18'deki Medium widget, yerinde güncellenen bir Mac'te oturum kapatılana kadar hiç görünmedi. macOS eski uzantının kaydını tutuyordu. Mimir artık sürümü her değiştiğinde widget uzantısını yeniden kaydettiriyor; zaten yaptığı süreç yenilemesinin yanında. 2.21'de takılı kaldıysanız: `pluginkit -a /Applications/Mimir.app/Contents/PlugIns/MimirWidgetExtension.appex && killall NotificationCenter`, ya da oturumu kapatıp açın.
- Sürüm yayınlama artık yeniden denemeye dayanıklı: v2.21 kısa bir süre Sparkle'ı henüz var olmayan bir indirmeye yönlendirdi, onarılana kadar güncelleme denetimleri başarısız oldu.

### [2.21] - 2026-09-21

#### Düzeltildi
- Small widget'ta gece yarısından sonra sıfırlanan seans sayının yanında "Pzt 02:00" gösteriyor, satır kenardan taşıyordu — kapsül ve haftalık sıfırlanma da onunla. Seans saati artık yalnız saati gösteriyor; yanındaki geri sayım hangi gün olduğunu zaten söylüyor.

### [2.20] - 2026-09-20

#### Eklendi
- **Small widget artık bütün hikâyeyi anlatıyor.** Medium'la aynı dil, kareye göre üst üste: yüzey soldan beş saatlik kotanızla yıkanmış, sayı modelin adının altında, yanında sıfırlanma saati ve geri sayım, hafta ise altta kapsül bar olarak, sıfırlanmasıyla — gün adı dahil. Hafta Small'da görünmezdi; artık orada.
- **Bildirimler ne zaman geldiğini söylüyor.** Her bildirim saatiyle bitiyor — "· 16:42" — dört saat önceki "%100 oldu" artık az önce olmuş gibi okunmuyor.

#### Değişti
- **Menü çubuğunda yalnız Mimir simgesi.** Renkli nokta sütunu kalktı; rengi artık widget'lar taşıyor, noktalar da her menü çubuğunda yer yiyordu.
- Widget'lar en fazla %99 gösteriyor — üçüncü hane Small yüzeyine sığmıyordu, %100 ile %99 arasında da kimse farklı davranmıyor. Veri, barlar ve bildirimler gerçek sayıyı tutuyor.

#### Düzeltildi
- Small'da uzun gün adı ("Cumartesi 11:58") kapsülü ve sıfırlanma saatini kenarın dışına itiyor, üç haneli sayı kalanı "9…%" diye sıkıştırıyordu. Gün adları orada kısaltılıyor ("Cmt"), sayı asla yer vermiyor.
- Kapsüldeki haftalık yüzde açık yüzeyde okunamayacak kadar soluktu. Tam renkte yeniden beyaz; kesik yalnız renkleri düzleştiren modlarda.

### [2.19] - 2026-09-19

#### Düzeltildi
- Orta boy widget'ın haftalık yüzdesi, başka bir uygulama öndeyken ve vurgu rengi seçiliyken masaüstünde kayboluyordu. macOS bu modlarda widget'ı beyaz çiziyor, sayı da barın üstüne beyaz basılıydı. Artık barın içinden kesiliyor; arkası her modda görünüyor.

### [2.18] - 2026-09-19

#### Eklendi
- **Tanışın: Orta boy widget.** Tek bir modelin bütün hikâyesi, tek bir yüzeyde. Beş saatlik pencere widget'ın kendisine dönüşüyor: kalan kota, yüzeyi soldan ne kadar kaplıyorsa o kadar. Sayı sağ üstte, yanında saat ve kalan süre — üçü aynı çizgide, tam olması gerektiği gibi. Hafta ise altta, bir kapsül bar olarak: yüzdesi dolgunun içinde, sıfırlanması hemen altında, gün adıyla. Bakmadan bilirsiniz; baktığınızda her şey oradadır. Sağ tık, Widget'ı Düzenle, modelinizi seçin.
- **Sıfırlanma artık gün söylüyor.** "19:00" yerine "Cuma 19:00". Üç gün sonraki bir sıfırlanma, bu akşamınki gibi görünmüyor. Small widget da bundan yararlanıyor.

#### Düzeltildi
- Çalışan Mimir'i yeniden açınca beliren boş "Ayarlar" penceresi artık belirmiyor. Mimir menü çubuğunda yaşar; açılacak bir penceresi yok.

### [2.17] - 2026-09-14

#### Düzeltildi
- Güncelleme sonrası widget'lar boş kalıyordu. macOS'in oturum açılışında başlattığı widget süreci, sonradan değiştirilmiş uygulama paketine karşı Mimir'in eski kopyasını çalıştırmaya devam ediyor ve her çizim boş dönüyordu — çökme yok, logda iz yok. Mimir artık açılışta sürümünün değiştiğini fark ediyor, o bayat süreci kapatıyor ve macOS'ten yenisini istiyor; yenisi saniyeler içinde yeni paketten kalkıyor.

### [2.16] - 2026-09-14

#### Düzeltildi
- Yeniden başlatma ya da uzun uyku sonrası Mimir açıldığında saatler önce gelmiş bir sıfırlanma duyuruluyordu — "5 saatlik seansın %100'e döndü" bildirimi, aynı pencerenin %10'da duran düşük uyarısının yanına düşüyordu. Sıfırlanma artık yalnızca Mimir 15 dakika içinde öğrenirse duyuruluyor; geç kalanı sessizce not ediliyor ki bir sonraki sıfırlanma bildirimini alsın.
- Claude Code, sıfırlanması geçmiş bir pencereyi durum satırından düşürüyor. Mimir kalan tek pencereyi hiç okuma yokmuş gibi sayıp eski önbelleğe düşüyordu. Artık Claude Code'un hâlâ bildirdiği pencere olduğu gibi kullanılıyor, düşürdüğü ise dolmuş görünüyor — sıfırlanma sonrası öyle zaten.
- Antigravity kota kovaları artık bazı yanıtların boş bıraktığı ayrı bir alandan değil, kendi kimliğinden (`gemini-5h`, `gemini-weekly`, …) ayırt ediliyor. Bu olmadan iki kova da 5 saatlik pencere olarak okunuyor ve biri diğerinin yerine geçiyordu; haftalık satır karttan kaybolabiliyordu. Kimlik bir şey söylemediğinde eski alan hâlâ dikkate alınıyor.

### [2.15] - 2026-09-06

#### Düzeltildi
- Aynı 5 saatlik pencere için "kota bitiyor" uyarısı birkaç kez gelebiliyordu. ChatGPT'nin sıfırlanma zamanı pencere sürerken ileri kayıyor ve her kayış yeni bir pencere gibi okunuyordu. Uyarı artık o sıfırlanma gerçekten gelene kadar tekrar konuşmuyor.
- Tam eşikte duran bir kota hiçbir şey söylemiyordu. Uyarı bir puan altını bekliyordu — eşiği %5 olan aylık pencerede bu, %4'e inmeden ses çıkmaması demekti.

### [2.14] - 2026-09-05

#### Değiştirildi
- Kart artık sayılarıyla okunuyor: geri sayımlar, sıfırlanma saatleri, yüzdeler ve tutarlar parlak; onları adlandıran kelimeler geri çekildi. Boyut ve ağırlık aynı — etiketi sayısından yalnızca ton ayırıyor.
- Her kota bloğu hangi pencere olduğunu söylüyor: üstte "5s oturum", altta "7g oturum" ya da "30g oturum". Antigravity'de aile adı önde ("Gemini 5s"), çünkü orada tek kartta birden fazla aile var.
- Satırlar taşıdıkları şeyin adını aldı. Claude'un fatura satırı artık **Harcama**: tavanına doğru artan bir tutarı gösteriyor, oysa "kredi" azalan bir şey gibi okunuyordu. Tutarlar para birimi simgesiyle — `$18.40 / $40`.
- ChatGPT'nin **yenileme hakları** tek başlık altında tek tek listeleniyor; her satırda yandığı tarih ve ne kadar kaldığı yazıyor.
- Yeni ikonlar: geri sayım için timer, yenileme grubu için artı; ayrıca ortak bir sütun sayesinde bütün ikonlar ve durum noktaları hizalı.

### [2.13] - 2026-09-05

#### Değiştirildi
- ChatGPT'nin **yenileme hakları** "Yenileme hakları" başlığı altında tek tek listeleniyor — her hakkın yandığı tarih ve ne kadar kaldığı. Eski satır adet gösterip altına "ilki … sonra doluyor" yazıyordu.
- ChatGPT kartı bloklarını penceresine göre adlandırıyor: üstte "5s oturum", altta servisin bildirdiği uzunluğa göre "7g oturum" ya da "30g oturum".
- Yeni renk aralıkları: %40'tan itibaren yeşil, %10–39 amber, %10 altı kırmızı. Bütün "kota tükeniyor" bildirimleri artık okuma kırmızıya dönerken geliyor.

#### Düzeltildi
- Aylık ChatGPT kotası, ayın neresinde olduğuyla ilgisi olmayan yenilenme ve tükenme bildirimleri gönderiyordu. Yenilenme artık pencerenin kendi sıfırlanma saatinden duyuruluyor, yüzdeyi bildirmeyen cevap %100 sayılmıyor ve uyarı eşiği pencerenin uzunluğuna göre ölçekleniyor.
- "Kota tükeniyor" uyarısı her açılışta tekrar gelmiyor.

### [2.12] - 2026-09-04

#### Eklendi
- ChatGPT'nin **sıfırlama hakları** artık yanmadan önce haber veriyor: ilkinin süresi dolmasına 1 gün, 5 saat ve 1 saat kala birer bildirim. Sıfırlama hakkı tükenmiş bir kota penceresini temizler, ama kullanılmazsa kendiliğinden yanar — ve en çok, günlerce sıfırlanmayacak bir pencerenin sonunda işe yarar. Yeni bir hak geldiğinde uyarılar baştan başlar.

#### Düzeltildi
- Claude kartı artık önceki çalıştırmanın sayılarını göstermiyor. Önbellekteki okuma yalnızca yaşına göre değerlendiriliyordu; bu yüzden güncellemeden hemen sonra yeni sürüm, 5 dakikalık pencere dolana kadar eski sürümün rakamlarını gösterebiliyordu. Kart açılışta yine anında doluyor — sadece ilk canlı yenilemeyi artık atlayamıyor.
- Claude hesabı değiştirildiğinde kartta önceki hesabın yüzdeleri kalıyordu: önbellek onları eskiyene kadar, kayıtlı kopya ise canlı okuma her başarısız olduğunda bir güne kadar gösterebiliyordu. Mimir artık hesabın değiştiğini fark edip ikisini de siliyor. (Yalnızca Claude Code komut satırından yapılan hesap değişikliği hâlâ yakalanmıyor — token her yenilemede değiştiği için karşılaştırılacak sabit bir kimlik yok.)

#### Kaldırıldı
- Medium widget kaldırıldı, Small kalmaya devam ediyor. Kullanım verisi kimsenin Medium widget eklememiş olduğunu gösterdi; üstelik dört satırla sınırlı düzeni, beşinci bir kota satırı eklenseydi onu sessizce düşürecekti.

### [2.11] - 2026-08-24

#### Eklendi
- Panelin üstündeki "veri alınamadı" uyarısı artık köşesindeki × ile kapatılabiliyor. Menü çubuğundaki noktaları da onunla birlikte gidiyor, geride açıklamasız bir şey kalmıyor. O sağlayıcı tekrar veri verince ikisi de geri geliyor; sonraki bir kesinti yine bildiriliyor.

#### Düzeltildi
- Kayıtlı kopyasından geri yüklenen bir kota kartı — yeniden başlatmadan sonra ya da canlı kaynağa ulaşılamazken — penceresinin ne kadar uzun olduğunu unutup bir hafta varsayıyordu. Aylık bir pencerede bu, yanlış etiket ve o pencerenin hiç görmediği bir sıfırlanma tarihine geri sayım demekti.

### [2.10] - 2026-08-16

#### Düzeltildi
- Birden fazla Antigravity dil sunucusu çalışırken Antigravity kotası güncellenmeyi bırakabiliyordu — masaüstü uygulaması ve IDE ayrı ayrı kendi sunucusunu başlatıyor, yeni başlamış olan bir kimlik doğrulama hatası döndürürken diğeri sorunsuz cevap verebiliyor. Mimir yalnızca bulduğu ilkine soruyor, o cevap vermeyince pes ediyordu. Artık cevap alana kadar çalışan tüm sunucuları sırayla deniyor; kart güncellenmeye devam ediyor.
- Anonim kullanım telemetrisi 2.5.3'ten beri yanlış hedefe gönderiliyordu, dolayısıyla hiçbiri ulaşmadı. Gönderilen sinyaller değişmedi — yalnızca kategorik, kota değeri veya hesap bilgisi içermiyor — sadece hiçbir yere gitmiyorlardı. Kapatma tercihi eskisi gibi çalışıyor.

### [2.9] - 2026-08-14

#### Eklendi
- Satın alınan **ekstra kredi** artık üç sağlayıcı için de gösteriliyor; her biri kendi adıyla — Claude'da "Kullanım kredisi", ChatGPT'de "Kredi bakiyesi", Antigravity'de "AI kredisi". Kredi yoksa satır hiç gösterilmiyor.
- ChatGPT için ayrıca **sıfırlama hakkı** geldi: kaç hakkın olduğu ve ilkinin ne kadar süre sonra dolacağı yazıyor. Hak yoksa satır hiç gösterilmiyor.

#### Değişti
- Görünümde iyileştirmeler yapıldı: artık her sağlayıcı kendi kartında, popover'ı okumak daha kolay.
- Codex kartının adı artık **ChatGPT** — kota o hesaba ait.
- Pencere ve model isimleri sağlayıcıların kendi kullandığı, alışık olduğunuz isimlere çevrildi.
- Pencere rozetleri ("5s", "7g") kaldırıldı: hangi pencereye baktığınız zaten kalan süreden belli, rozetsiz satır daha sakin.

#### Düzeltildi
- Mac uykudan uyanınca artık "kota aşıldı" ya da "token süresi doldu" okuması gelmiyor. Kapak açılır açılmaz tetiklenen — Wi-Fi'ın yeniden bağlanmasıyla ve uykuda süresi dolmuş bir token'la yarışan — yenileme artık bir dakika bekliyor, kısa şekerlemelerden sonra ise hiç çalışmıyor.
- Claude'un harcama satırı, API kendi önem derecesini bildirdiğinde onu kullanıyor; her seferinde limitin %80'inden "düşük" çıkarımı yapmıyor.

### [2.8] - 2026-08-09

#### Düzeltildi
- Codex kota pencereleri artık hep "7g" değil, gerçek uzunluğuyla etiketleniyor. Bazı hesaplarda tek bir aylık pencere görülüyor, bazılarında haftalık pencere duruyor; aylık kota bir hafta içinde sıfırlanacakmış gibi gösteriliyordu. Rozet artık API hangi uzunluğu bildiriyorsa onu yazıyor — aylıksa "30g", haftalıksa "7g" — üstelik geri sayımdan değil pencerenin tam uzunluğundan geldiği için 27. günde bile "30g" diyor.

#### İçeride
- Kota penceresinin bildirilen uzunluğu popover'a ve widget'a kadar taşınıyor; böylece ileride çıkacak herhangi bir pencere boyutu kod değişikliği olmadan doğru etiketleniyor. Sağlayıcı uzunluk bildirmiyorsa tahmini bir sayı yerine düz haftalık etiketi korunuyor.

### [2.7] - 2026-07-31

#### Düzeltildi
- Codex artık gerçekte hangi kota penceresindeysen onu gösteriyor. OpenAI Codex'in 5 saatlik limitini kaldırdı, ama yerine geçen haftalık hak hâlâ "5s" diye etiketleniyor ve altında altı günlük bir sayaç görünüyordu. Mimir artık her pencereyi gerçek uzunluğundan tanıyor; böylece geçerli olan limiti görüyorsun. 5 saatlik pencere geri gelirse kendiliğinden yeniden beliriyor.
- Bir sağlayıcının 5 saatlik penceresi yoksa, menü çubuğu noktası ve widget artık onun haftalık kotasını izliyor — gri "veri yok" noktası gösterip widget satırını düşürmek yerine.
- Widget: sıfırlanma sayacı artık kesilmiyor ve "Claude/GPT" gibi uzun adlar kırpılmadan sığıyor.

#### Dahili
- Her push ve pull request'te uygulama ve widget macOS'ta derlenip testler çalıştırılıyor.
- Codex kota pencereleri, API pencere uzunluğunu göndermediğinde sıfırlanma uzaklığından tanınıyor ve sıfırlanma alanının iki yazımı da kabul ediliyor — böylece OpenAI'nin verisindeki yeni bir değişiklik yanlış etiketlenen pencereyi sessizce geri getiremiyor.
- Sağlayıcıların kullanım API'lerindeki geçici kesintiler artık uygulama hatası olarak kaydedilmiyor.

### [2.6] - 2026-07-09

#### Eklendi
- Claude kullanımı artık **Claude masaüstü uygulamasıyla** da çalışıyor, yalnızca Claude Code CLI ile değil. Mimir masaüstü uygulamasının kendi oturumunu okur; böylece CLI'ı hiç açmasan bile gerçek 5 saatlik ve haftalık sayıların görünür. İlk seferde tek seferlik "Claude Safe Storage" keychain iznini ver.
- Bayat bir Claude veya Codex widget'ına dokunarak onu anında yenile.

#### Düzeltildi
- Claude kartı, canlı bir kaynağa ulaşamadığında artık %100'de donmuyor — kart kaybolmadan ya da yanlış yüzde göstermeden gerçek sayılarını, ya da net biçimde soluklaştırılmış son bilinen tahmini gösteriyor.
- Çok daha az macOS keychain uyarısı: bir kez izin verdikten sonra Mimir token'ı arka planda sessizce okur ve elinde taze veri varken tekrar tekrar sormaz.
- Anlık bir %100 sıçramasından kaynaklanan sahte "haftalık kota yenilendi" bildirimleri kalktı.
- Widget'lar artık popover ve menü çubuğunu birkaç dakika geriden takip etmek yerine yakından izliyor; model bazlı satırlar (örn. "Fable") ve sıfırlanma sayaçları bayat bir kartta artık kaybolmuyor.

### [2.5.5] - 2026-07-06

#### Düzeltildi
- Mimir artık Claude Code'un oturumunu bozmuyor. Önceden Claude'un giriş token'ını kendisi yeniliyordu; Anthropic bu token'ı her yenilemede değiştirdiği (rotasyona soktuğu) için bu, Claude Code'un kendi oturumunu geçersiz kılıp seni yeniden giriş yapmaya zorlayabiliyordu. Mimir artık yalnızca mevcut token'ı okuyor, girişe hiç dokunmuyor — yani seni çıkış yaptıramaz. (Claude Code şu an giriş istiyorsa bir kez daha giriş yap; bir daha tekrarlamaz.)
- macOS keychain izin uyarısı da çok daha seyrek çıkacak, çünkü Claude Code artık sürekli çıkış yapıp keychain kaydını yeniden yazmıyor.

### [2.5.4] - 2026-07-04

#### Düzeltildi
- Claude'un model bazlı kotası (örn. yeni "Fable" modeli) tekrar görünüyor — Anthropic bunu bildirme şeklini değiştirmişti ve eski format sessizce güncellenmemeye başlamıştı.
- Claude Code girişini daha yeni bir kayıtta tuttuğunda Mimir artık onu buluyor, eski bir kayıtta takılı kalmıyor.
- Kimlik bilgisi dosyaları (Claude, Codex) artık bu Mac'teki başka uygulamalar tarafından kısa süreliğine bile okunabilir olmayacak şekilde yazılıyor.

#### Dahili
- Widget yenilemeleri, rutin yüzde değişiklikleri için sınırlandırıldı, böylece sistemin yenileme bütçesi gereksiz harcanmıyor.

### [2.5.3] - 2026-06-26

#### Değiştirildi
- Sparkle'ın güncelleme ekranı artık sürüm notlarını düzgün biçimlendirmeyle gösteriyor — başlıklar, madde işaretleri ve Türkçe/İngilizce arasında ayraç — ham markdown metni yerine.

### [2.5.2] - 2026-06-25

#### Değiştirildi
- "Veri alınamadı" uyarısı artık görünmeden önce çok daha uzun bekliyor — 15 dakika yerine yaklaşık 4,5 saat taze veri olmadan — böylece uygulamayı kısa süreliğine kapatmak onu tetiklemiyor.

### [2.5.1] - 2026-06-25

#### Eklendi
- Yeni "veri alınamadı" durumu: bir sağlayıcının canlı kaynağına ulaşılamadığında — örneğin Antigravity kapalıyken — widget'lar, panel ve menü çubuğu noktaları artık bunu net gösteriyor ve uygulamayı açmayı öneriyor (widget'a ya da paneldeki uyarıya dokun); eski sayıları veya kaybolan kartı göstermek yerine. Yalnızca kurulu uygulamalar için görünür.

### [2.5] - 2026-06-24

#### Eklendi
- Menü çubuğu noktaları, bir modelin haftalık (7g) kotası bitince griye dönüyor — widget ve panelle aynı; haftalık kilitliyken dolu bir 5 saatlik seans "kullanılabilir" görünmüyor.

#### Değiştirildi
- Small widget: yüzde biraz küçüldü ve barına yaklaştı.
- Claude kullanımı tekrar kendi kendine yenileniyor, böylece açışlar arası güncel kalıyor (önceki salt-okur mod bazı kurulumlarda Claude verisini bayat bırakabiliyordu).

#### Düzeltildi
- Claude'un 5 saatlik kullanımı, penceresi sıfırlandıktan hemen sonra kısa süreliğine kaybolmuyor — canlı okuma, API hâlâ geçmiş reset zamanını döndürse bile artık doğru kabul ediliyor.

### [2.4] - 2026-06-24

#### Eklendi
- Haftalık (7g) kotası tükenen model artık gri/pasif gösteriliyor (widget ve panel). Böylece 5 saatlik limit dolu görünse bile o modeli kullanamayacağın belli olur.
- Haftalık (7g) kotasına özel renk eşiği: %50 ve üzeri yeşil, %10–50 arası amber, %10 altı kırmızı (5 saatlik pencere %15 eşiğinde kalmaya devam eder).

#### Değiştirildi
- Small widget tazelendi: yüzde rakamı büyütüldü, % işareti inceltildi, "5s" rozeti başlığa taşındı.
- Claude'un 5 saatlik yenilenme bilgisi artık widget'ta da görünüyor (sağlayıcı süre vermediğinde 5 saatlik pencereye düşülerek).
- Kota uyarı ve yenilenme bildirimleri yeniden yazıldı; mesajlara yenilenme saati ve kalan süre eklendi.

#### Düzeltildi
- **Claude Code oturumunun bozulması giderildi.** Mimir, Claude kotasını okumak için Claude Code'un OAuth erişim anahtarını (token) yeniliyordu. Bu anahtar tek kullanımlık ve Claude Code ile ortak olduğundan, Mimir'in yenilemesi Claude Code'un elindeki kopyayı geçersiz kılıp oturumunu düşürebiliyordu. Mimir artık Claude anahtarına **yalnızca salt-okur** erişiyor; onu asla yenilemez, keychain'e ya da dosyaya yazmaz. Anahtarın süresi dolduğunda son bilinen değerleri gösterir; Claude Code kendi anahtarını tazeleyince Mimir otomatik olarak güncellenir.
- Bildirim metinlerinde yüzde işaretinin yanlış görünmesi (ör. "%%100") düzeltildi.

### [2.3] - 2026-06-22

**Mimir, menü çubuğunun ötesinde.**

Hiçbir şey açmana gerek var mı?
Artık yok! Mimir 2.3 ile kotaların doğrudan masaüstünde.

İki widget arasından seç — tek cesur bir yüzde ya da tüm 5 saatlik limitlerin derli toplu listesi. Her yüzde ve çubuk durumuna göre parlıyor: yeşil, amber, kırmızı. Küçük olanın hangi modeli izleyeceğini sen söyle. Açık mod, koyu mod — ikisinde de kusursuz.

Parmağını kıpırdatmadan tüm tablo. 😊

> "Masaüstüne koydum, gün boyu oraya bakıyorum. İş mi yapıyorum, kota mı izliyorum belli değil."
> — **Kenan**, Eray'ın çok yakın arkadaşı

> "Sırf widget'ları görmek için güncelledim."
> — **Tayfun**, Eray'a hâlâ 400 TL borcu olan biri

> "Widget'ı eklerken Claude %9 çıktı, panikledim — sonra 'ne kadar şık bir panik' dedim."
> — **Selin**, LinkedIn bağlantısı (hiç tanışmadılar)

> "Tamamen tarafsızım: dünyanın en iyi widget'ları."
> — anonim, **Eray'ın annesi**

> "Hangi modeli göstereceğini ben mi seçiyorum? Başka söze gerek yok."
> — **Burak**, Eray'a işi düşmüş biri

#### Eklendi
- macOS masaüstü widget'ları, **iki boyutta**: tek büyük yüzde (Small) ve tüm 5 saatlik limitlerin derli toplu listesi (Medium). Her yüzde ve çubuk, kalanına göre renklenir — %50 ve üzeri yeşil, %15–50 arası amber, %15 altı kırmızı.
- Small widget yapılandırılabilir: hangi modeli göstereceğini seçmek için üzerine uzun bas → Widget'ı Düzenle. Varsayılan olarak tükenmeye en yakın olanı gösterir.
- Widget'lar sistem görünümünü takip eder; hem açık hem koyu temada çalışır.
- Menü çubuğu ikonuna **sağ tık**: anonim istatistikleri aç/kapat, güncellemeleri denetle, Mimir'den çık.
- **Anonim, gizlilik-dostu kullanım istatistikleri**: yalnızca hangi sağlayıcıları ve widget'ları kullandığın gibi kategorik bilgi — kotan, kredilerin, hesabın veya kişisel verin asla gönderilmez. İstediğin an sağ-tık menüsünden kapatabilirsin.

### [2.2.2] - 2026-06-22

#### Değiştirildi
- Menü çubuğu noktaları artık servis başına değil, her 5 saatlik limit başına bir nokta gösteriyor; böylece Antigravity'nin Gemini ve Claude/GPT'si ayrı noktalar — biri doluyken diğerinin tükendiğini bir bakışta görürsün. Noktalar kompakt bir grid'e diziliyor (dört taneyse 2×2).
- Menü çubuğu ikonu bir tık büyüdü, çubuğun tüm yüksekliğini dolduruyor.

### [2.2.1] - 2026-06-21

#### Düzeltildi
- Menü çubuğu durum noktaları yine panelle aynı sırada (üstten alta: Claude, Codex, Antigravity), böylece bir noktanın rengi her zaman doğru servisle hizalanıyor. 2.2'deki bir hata, örneğin sarı Antigravity noktasını en üstte gösterirken kartını panelin en altında bırakabiliyordu.

### [2.2] - 2026-06-21

#### Düzeltildi
- Menü çubuğu noktaları artık panelle her zaman aynı. Takip ettiğin her servis noktasını koruyor; 5 saatlik okuması kısa süre eksikken — örneğin pencere yeni sıfırlandığında — nokta kaybolmak yerine grileşiyor. Yani panelde üç servis varken iki nokta görmeyeceksin.
- Mimir arka planda artık macOS anahtar zinciri izin penceresini açmıyor. Claude girişini kimlik dosyasından ya da kendi güvenli önbelleğindeki token'dan okuyor ve Claude Code'un anahtar zinciri öğesine yalnızca sen Mimir'i açtığında erişiyor — böylece Codex veya Antigravity'ye göz atmak asla Claude istemi tetiklemiyor.

#### Değiştirildi
- Menü çubuğu noktaları panelle aynı sırada (üstten alta) diziliyor ve gri "henüz veri yok" noktası hem açık hem koyu menü çubuğunda okunaklı kalıyor.

### [2.1] - 2026-06-19

#### Düzeltildi
- macOS anahtar zinciri, Claude Code girişini okumak için artık sürekli izin sormuyor. Mimir token'ı bellekte tutuyor ve keychain'i her birkaç dakikada bir değil, yalnızca açılışta ve token süresi dolarken okuyor.
- Menü çubuğu ikonu artık gerçekten kullandığın her servis için tek bir durum noktası gösteriyor — Claude, Codex ve Antigravity'den yalnızca birini ya da ikisini takip ederken gri placeholder noktalar çıkmıyor.

### [2.0] - 2026-06-19

**Bugüne kadar gelmiş geçmiş en güzel Mimir.**

Bir menü çubuğu uygulaması bu kadar mı güzel olur? Mimir 2.0 ile, evet.

Sevdiğin her şeyi aldık ve baştan tasarladık: öne çıkan oturum, durumuna göre canlanan renkler, sade ve net haftalıklar — hepsi tek bir buzlu cam panelde. Açık modda da koyu modda da kusursuz.

Aynı Mimir; sadece her şeyiyle daha iyisi. 😊

> "İlk açtığımda 'vay be' dedim. Eşim duydu, o da baktı, o da 'vay be' dedi."
> — **Kenan**, Eray'ın çok yakın arkadaşı

> "Açık mod gelmiş, artık gündüz de kullanıyorum."
> — **Tayfun**, Eray'a 400 TL borcu olan biri

> "Kotam kırmızıya düştü, nokta yandı, kalbim kırıldı — ama tasarım o kadar güzel ki."
> — **Selin**, LinkedIn bağlantısı (hiç tanışmadılar)

> "Tamamen tarafsızım: dünyanın en iyi uygulaması."
> — anonim, **Eray'ın annesi**

> "Tek panelde her şey. Daha iyisini düşünemiyorum."
> — **Burak**, Eray'a işi düşmüş biri

#### Değişti
- Popover yeniden tasarlandı. Her servis artık önce 5 saatlik oturumunu öne çıkan bir satır olarak gösteriyor — isim, büyük bir yüzde ve ince bir ilerleme çubuğu — altında geri sayım ve sıfırlanma saati. Haftalık limitler aşağıda kompakt satırlar olarak, her biri bir durum noktasıyla; satın alınan kullanım kredisi en altta. Antigravity, Gemini ve Claude/GPT oturumlarını ayrı ayrı listeliyor.
- Kota seviyesi artık her yerde (çubuk, yüzde ve haftalık noktalar) renk kodlu: %50 ve üzeri yeşil, %15–50 arası amber, %15 altı kırmızı.
- Popover her şeyi tek seferde gösterecek kadar büyüyor — iç kaydırma yok — ve panelin tamamı artık gerçek bir cam: arkasındaki masaüstü ve pencereler hafif bulanık şekilde camın ardından görünüyor.

#### Eklendi
- Açık mod: popover artık sistem görünümünü (açık veya koyu) takip ediyor.
- Footer'daki sürüm rozetine tıklayınca güncelleme kontrolü yapılıyor; rozetin veya milowda bağlantısının üzerine gelince işaretçi imleci görünüyor.
- Menü çubuğu ikonunun yanında üç dikey durum noktası: üstten Claude, Codex ve Antigravity'nin 5 saatlik durumunu tek bakışta yeşil/amber/kırmızı gösteriyor. Bu özelliği abim İlker Utlu ([sigortadanismani.com](https://sigortadanismani.com)) için yaptım.

#### Düzeltildi
- macOS anahtar zinciri, Claude Code girişini okumak için artık sürekli izin sormuyor. Mimir bunu `security` komut satırı aracı yerine uygulama içinden okuyor; böylece "Her Zaman İzin Ver" kalıcı oluyor.

### [1.13] - 2026-06-17

#### Eklendi
- Türkçe dil desteği: macOS Türkçe olduğunda Mimir Türkçe, değilse İngilizce görünür — sistem dilinden otomatik seçilir.

#### Değişti
- Kullanım satırları artık önce kalan süreyi gösteriyor; sıfırlanma saati ikincil konuma alındı ve haftalık pencereler yalnızca geri sayımı gösteriyor. Claude'un Sonnet haftalık penceresi artık her zaman görünüyor.

### [1.12] - 2026-06-16

#### Değişti
- Hata raporlama, normal dialog'ları (güncelleme penceresi veya giriş sorusu) artık "uygulama yanıt vermiyor" olarak işaretlemiyor.

### [1.11] - 2026-06-15

#### Eklendi
- İlk açılışta Mimir'i girişte otomatik başlatma seçeneği sunuluyor (sonradan System Settings › Login Items'tan değiştirilebilir).

#### Düzeltildi
- Güvenlik: OAuth kimlik bilgileri ve Antigravity dil-sunucusu token'ı artık komut satırı argümanı olarak geçirilmiyor; böylece sistemdeki başka süreçler bunları process table'dan okuyamıyor.
- Antigravity bilgi metni ve durum etiketleri artık İngilizce (uygulamanın geri kalanıyla uyumlu).

### [1.10] - 2026-06-15

#### Düzeltildi
- Release derlemeleri artık Developer ID ile imzalanıp Apple tarafından notarize ediliyor; macOS Gatekeeper uyarısı vermeden açıyor ve Sparkle otomatik güncellemeleri sorunsuz kuruluyor.

### [1.9] - 2026-06-15

#### Eklendi
- Sparkle otomatik güncelleme entegrasyonu: "Check for updates" artık tarayıcıya yönlendirmek yerine native Sparkle sheet'ini açıyor. Buton, branding footer'da ayrı bir satırdan versiyon numarasının yanındaki inline yenile ikonuna taşındı.

#### Değişti
- Branding footer: "milowda" yazısı milowda.com/apps/mimir'e tıklanabilir link oldu.

### [1.7] - 2026-06-15

#### Eklendi
- Kredi & fatura takibi ([#8](https://github.com/erayendes/mimir/issues/8), [#9](https://github.com/erayendes/mimir/issues/9), [#10](https://github.com/erayendes/mimir/issues/10)): her servis kartı, varsa finansal katmanını da gösteriyor — Antigravity Google One AI kredi bakiyesini, Codex premium kredi bakiyesini, Claude ise kullandıkça-öde fatura kullanımını (harcanan / aylık limit). Hepsi mevcut entegrasyonların zaten çektiği veriden okunuyor (ek giriş yok); kredi/fatura olmayan hesaplarda satır gizleniyor ve menü çubuğu düşük rozeti bakiye eşiğin altına düşünce de yanıyor. (Antigravity kredi son-kullanma/aktivitesi ve ayrı bir Gemini kota kartı, [#11](https://github.com/erayendes/mimir/issues/11), erişilebilir kaynak olmadığı için ertelendi.)

### [1.6] - 2026-06-15

#### Eklendi
- Mimir artık Claude'un OAuth token'ını da kendi yeniliyor — tıpkı Codex ve Antigravity'de yaptığı gibi. Token dolmuşsa ya da dolmasına 5 dakikadan az kalmışsa, saklı refresh token'ı yenisiyle değişip rotate edilen çifti geldiği yere geri yazıyor (keychain girdisi yerinde güncelleniyor, ya da `~/.claude/.credentials.json`). Böylece Claude kullanımı, Claude Code'un önce tazelemesine bağlı kalmadan canlı ve doğru kalıyor; yeni token geri yazıldığı için Claude Code'un kendi girişi de bozulmuyor. Refresh başarısız olursa son-bilinen veriye düşüp token endpoint'ini dövmek yerine geri çekiliyor

#### Düzeltildi
- Token tazelenmediğinde Claude bayat (ya da hiç) değer gösterebiliyordu — örn. çoktan resetlenmiş 5 saatlik pencere güncelmiş gibi. Kart verisi artık cache yaşına değil reset zamanına göre güveniliyor (reseti gelmemiş pencere gösteriliyor, resetlenmiş pencere boşaltılıyor) ve son-bilinen okuma saklanıyor; böylece kart doğru kalıyor ve asla sessizce kaybolmuyor
- Çıkışta app-hang raporu: kapanış anındaki Sentry flush'ı ana thread'i 2 saniyeye kadar bloke edip Sentry'nin kendi 2000 ms app-hang dedektörünü tetikliyordu (MIMIR-4). Flush timeout'u artık 1 saniye, eşiğin güvenle altında

### [1.5] - 2026-06-14

#### Değişti
- Kota bildirimleri 5 saatlik ve haftalık pencereler etrafında yeniden kurgulandı. Canlı Claude/Codex, 5h penceresi %20'nin veya haftalık pencere %10'un altına düşünce bir kez uyarıyor; 5h "yenilendi" bildirimi yalnızca pencere tamamen %0'a inip %100'e dönünce, haftalık "yenilendi" ise her reset'te geliyor. Model bazlı satırlar artık bildirim üretmiyor ve mesajlar canlı yüzde + reset geri sayımıyla İngilizce
- Antigravity bildirimleri tek güvenilir olaya indirildi — haftalık yenilenme. Kullanım/düşük ve 5h uyarıları kaldırıldı çünkü Antigravity verisi yalnızca IDE açıkken canlı; ama haftalık reset zamanı deterministik ve IDE kapalıyken kota harcanamadığı için "haftalık kota yenilendi", o zaman geldiğinde IDE kapalı olsa ve kota hiç kullanılmamış olsa bile gönderiliyor

#### Düzeltildi
- Bir servis kartı geçici bir hatada sessizce kaybolabiliyordu. Son-bilinen snapshot deseni (önceden yalnızca Antigravity'de) artık Claude ve Codex'i de kapsıyor: her servisin son canlı okuması diske kaydediliyor ve canlı çekim başarısız olunca gizlenmek yerine gösteriliyor — taze pencereler cache'ten canlı, reseti geçmiş pencereler boş, hepsi bayatsa soluk "güncel değil" kartı. Yalnızca hiç okuma üretmemiş bir servis gizleniyor
- Claude artık ölü token'la usage API'sini dövmüyor. Mimir token'ın `expiresAt`'ini okuyor ve süresi dolmuşsa API çağrısını hiç yapmıyor (429'a tırmanan şey buydu); son-bilinen veriyi "token expired — open Claude Code" notuyla gösteriyor. Mimir read-only kalıyor — Claude token'ını asla yenilemiyor (Claude Code'un kendi kimlik bilgilerini rotate edebilir); Claude Code keychain'i tazeleyince canlı veri otomatik dönüyor
- Servis-bazlı çekim backoff'u eklendi: bir HTTP 429'dan (`Retry-After`'a uyarak) ya da süresi dolmuş token'dan sonra Mimir o servisi bir cooldown boyunca ağ taramasından alıkoyup snapshot'tan besliyor; sonraki canlı başarıda cooldown temizleniyor

### [1.4] - 2026-06-12

#### Değişti
- Antigravity, yeni gruplu kota modeline uyarlandı. Antigravity kotayı model bazlı limitlerden çıkarıp paylaşılan grup kovalarına taşıdı — bir **Gemini** grubu ve bir **Claude + GPT** grubu, her birinde haftalık ve 5 saatlik birer pencere — bunlar yeni `RetrieveUserQuotaSummary` dil-sunucusu RPC'sinden geliyor. Kart artık model ailesi başına tek satır yerine bu endpoint'ten dört satır gösteriyor (Gemini · 5h, Gemini · Weekly, Claude/GPT · 5h, Claude/GPT · Weekly); eski model-bazlı `GetUserStatus` yalnızca 5 saatlik pencereyi taşıyordu

#### Düzeltildi
- Popover yüksekliği, daha az kart gösterildiğinde bile (örn. yalnızca Codex çalışırken) 500pt'lik üst sınırında sabit kalıyor ve branding footer'ın altında büyük bir boşluk bırakıyordu. SwiftUI preference güncellemeleri `TimelineView`/`ScrollView` hiyerarşisi içinde sessizce düşüyor, bu yüzden yükseklik dinleyicisi ölçülen değeri hiç görmüyordu. Popover artık doğrudan ölçülen içeriğe göre boyutlanıyor; böylece servisler göründükçe, kayboldukça veya bilgi panelini açtıkça canlı olarak küçülüp büyüyor

### [1.3] - 2026-06-10

#### Eklendi
- Uygulama içi güncelleme kontrolü ([#20](https://github.com/erayendes/mimir/issues/20)): açılışta ve günde bir kez Mimir, GitHub Releases API'sini sorgular ve daha yeni bir sürüm varsa popover'ın üstünde göze batmayan bir banner gösterir; tıklandığında release sayfası tarayıcıda açılır
- Antigravity kota anlık görüntüsü: son canlı okuma diske kaydedilir, böylece IDE/Cockpit kapandıktan sonra da kota ve reset saati görünür kalır — her modelin reset saati geçene kadar; geçtikten sonra kart eski değer yerine "güncel değil" olarak işaretlenir

#### Değişti
- Popover boş durumu ([#18](https://github.com/erayendes/mimir/issues/18)): verisi olmayan servisler artık anlamsız "%0" satırları olarak gösterilmiyor; hiçbir şey çalışmıyorsa ortalanmış bir placeholder, yenileme sırasında bir spinner gösteriliyor. Eski Antigravity anlık görüntüsü ("güncel değil") gizlenmek yerine soluk şekilde görünür kalıyor — böylece kapalı bir IDE kartın sessizce kaybolmasına yol açmıyor
- Antigravity kartına, kotanın yerel dil sunucusundan okunduğunu ve verinin güncellenmesi için Antigravity'nin açık olması gerektiğini (kapalıyken son görülen değerlerin gösterildiğini) açıklayan bir (i) bilgi ikonu eklendi

#### Düzeltildi
- IDE açık olmasına rağmen Antigravity kotası ve reset saati görünmüyordu — `lsof` port aramasında `-a` bayrağı eksikti, bu yüzden `-iTCP`/`-p` filtreleri AND yerine OR'lanıyor ve sistemdeki tüm dinleyen portlar dönüyordu; onlarca yanlış portu denemek 8 saniyelik zaman aşımını patlatıp veriyi boş bırakıyordu. `-a` eklenerek yalnızca dil sunucusunun kendi portları sorgulanıyor

### [1.2.2] - 2026-06-10

#### Düzeltildi
- macOS 26 (Tahoe) üzerinde uygulama açılışta çöküyordu — `UNUserNotificationCenter.getNotificationSettings` callback'i arka plan thread'inde çağrılıyordu; Swift 6 strict concurrency kapatmayı `@MainActor`-izole sayınca `dispatch_assert_queue_fail` → `EXC_BREAKPOINT` hatasına yol açıyordu; async `notificationSettings()` API'sine geçilerek düzeltildi

### [1.2] - 2026-06-10

#### Düzeltildi
- Antigravity dil sunucusu tespiti `language_server_macos` arıyordu; binary `bin/language_server` olarak düzeltildi
- 6 saatten eski Antigravity Cockpit cache dosyaları artık atlanıyor — eski cache kota bitmesine rağmen %100 gösteriyordu
- Gemini model varyantları (Flash/Pro, tüm katmanlar) tek "Gemini" girdisinde birleştirildi
- Claude model varyantları ve GPT-OSS tek "Claude" girdisinde birleştirildi
- Hatalı `startProfiler`/`stopProfiler` çağrıları kaldırıldı; Sentry uygulama kapanışında artık doğru flush yapıyor

### [1.1] - 2026-06-10

#### Değişti
- Menü çubuğu artık `AppIcon.png` yerine ayrı `MenuIcon.png` kullanıyor — daha iyi görünürlük
- `AppIcon.png` tam kenarlı tasarımla güncellendi (kenar boşluğu/çerçeve yok)

#### Düzeltildi
- Açık temada menü çubuğu ikonu görünmüyordu — `MenuIcon.png` artık doğru template image olarak işaretlendi
- macOS 14+ için `NSAppearance.currentDrawing()` yerine doğru API kullanıldı

### [1.0] - 2026-06-10

#### Eklendi
- Sentry çökme ve hata izleme entegrasyonu (SDK 9.16.1); her servis yenilemesinde breadcrumb kaydı
- `v*` tag push'uyla GitHub Actions üzerinden otomatik `.zip` release pipeline'ı

#### Değişti
- Menü çubuğu ikonu RGBA saydam arka planlı yeni Mimir/Viking tasarımıyla güncellendi
- İkon uygulama açılışında iki durumda (normal, düşük-kota) önceden oluşturuldu; 60 saniyelik yenileme döngülerinde disk I/O yok
- Düşük-kota göstergesi kırmızı örtü yerine ikon köşesindeki kırmızı nokta rozetine dönüştürüldü
- `--csrf_token` bayrak ayrıştırması artık hem boşluklu hem `=` biçimini destekliyor
- macOS Sequoia'da sıfır genişlikli görünmez butonu önlemek için status item `variableLength` yerine `squareLength` olarak değiştirildi
- Antigravity OAuth kimlik bilgileri artık kaynak kodda sabit değil, yerel credentials dosyasından okunuyor

#### Düzeltildi
- macOS Sequoia'da SF Symbol yüklemesi sessizce nil döndürdüğünde menü çubuğu ikonu görünmüyordu — `Bundle.main` üzerinden `AppIcon.png` yüklenerek giderildi
- İkon görünür kare arka planla render ediliyordu — AppIcon.png RGBA sürümüyle değiştirildi ve dairesel `NSBezierPath` kırpması eklendi
- `lockFocus` 1× bitmap oluşturduğundan Retina ekranlarda menü çubuğu ikonu bulanık görünüyordu — yerel ölçekte render eden ertelenmiş `NSImage` çizim işleyicisiyle değiştirildi
- `contentTintColor` her yenilemede artık açıkça sıfırlanıyor, eski renk kirliliği engellendi

#### Güvenlik
- Antigravity dil sunucusu entegrasyonundaki komut enjeksiyonu açığı giderildi: `ps` çıktısından okunan `csrf_token` doğrudan `/bin/zsh -lc` shell dizgisine ekleniyor ve keyfi komut çalıştırmaya izin veriyordu; `runShell` yerine argümanları dizi olarak geçen doğrudan `Process` + `curl` çağrısı kullanıldı, shell devreye girmiyor
- `ps` çıktısından alınan PID, shell komutlarında kullanılmadan önce `Int` olarak doğrulanıyor
- Kaynak koddan hardcoded Google OAuth client credentials kaldırıldı

### [0.2] - 2026-05-02

#### Eklendi
- Yerel Codex OAuth kimlik doğrulaması kullanılarak ChatGPT kullanım API'sinden canlı Codex kullanım verisi çekme ve otomatik token yenileme
- Canlı veri alınamadığında yedek olarak yerel Codex oturum JSONL dosyası ayrıştırma

#### Değişti
- Tüm sağlayıcılarda kota gösterimi kalan yüzde olarak standartlaştırıldı (`%NN kaldı`)
- Yenileme geri sayımı artık yüzdeyle aynı satırda gösteriliyor

### [0.1] - 2026-04-01

#### Eklendi
- Claude, Codex, Gemini ve Antigravity için popover'lı menü çubuğu uygulaması
- Claude Code OAuth aracılığıyla Claude oturum ve haftalık limit takibi (`~/.claude`)
- Yerel oturum JSONL dosyalarından Codex premium kredi ve limit takibi
- Google Cloud Quota API ile Gemini Pro ve Flash kota takibi
- Yerel dil sunucusu ve Cockpit entegrasyonu ile Antigravity model bazlı takip
- Her servis için yenileme geri sayım sayacı
- Monokrom menü çubuğu ikonu ile macOS açık/koyu tema desteği
- Derleme ve kurulum scripti (`script/build_and_run.sh`)
- GitHub Actions üzerinden otomatik DMG release pipeline'ı

[Yayımlanmadı]: https://github.com/erayendes/mimir/compare/v2.0...HEAD
[2.0]: https://github.com/erayendes/mimir/compare/v1.13...v2.0
[1.13]: https://github.com/erayendes/mimir/compare/v1.12...v1.13
[1.12]: https://github.com/erayendes/mimir/compare/v1.11...v1.12
[1.11]: https://github.com/erayendes/mimir/compare/v1.10...v1.11
[1.10]: https://github.com/erayendes/mimir/compare/v1.9...v1.10
[1.9]: https://github.com/erayendes/mimir/compare/v1.7...v1.9
[1.7]: https://github.com/erayendes/mimir/compare/v1.6...v1.7
[1.6]: https://github.com/erayendes/mimir/compare/v1.5...v1.6
[1.5]: https://github.com/erayendes/mimir/compare/v1.4...v1.5
[1.4]: https://github.com/erayendes/mimir/compare/v1.3...v1.4
[1.3]: https://github.com/erayendes/mimir/compare/v1.2.2...v1.3
[1.2.2]: https://github.com/erayendes/mimir/compare/v1.2...v1.2.2
[1.2]: https://github.com/erayendes/mimir/compare/v1.1...v1.2
[1.1]: https://github.com/erayendes/mimir/compare/v1.0...v1.1
[1.0]: https://github.com/erayendes/mimir/compare/v0.2...v1.0
[0.2]: https://github.com/erayendes/mimir/compare/v0.1...v0.2
[0.1]: https://github.com/erayendes/mimir/releases/tag/v0.1
