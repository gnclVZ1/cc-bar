# Local changes

This copy is based on cc-bar v1.1.85 (`de556f2`). Where this file and the other docs disagree, this file wins.

- **Used instead of remaining.** The menu bar, popover, floating window and imported Codex accounts show the
  percentage already used (`QuotaWindow.displayedUsedPercent`), and bars fill up as quota is spent. Status colours,
  alerts and the Statistics window still work on the remaining percentage.
- **Weekly quota is prominent.** For Claude Code and Codex the weekly quota has its own large number and a full-size
  bar (`ServiceBlockView.weeklyRow`), with the weekly cost next to it. Labels are `5H USED` / `WEEK USED`.
- **OpenCode.** `MenuBar/OpenCodeUsageSection.swift` adds a popover block (today, this week, 30 days) and today's cost
  in the menu bar. It reads only the local usage cc-bar already collects from
  `~/.local/share/opencode/opencode.db`; no new network requests or credentials. The menu bar part can be turned off in
  Settings → Display → Menu Bar; the popover block follows OpenCode's statistics switch.
- **Popover on every desktop.** The menu bar popover opens on the desktop you are using instead of the one it was first
  shown on, and stays put during "Show Desktop" (`PopoverWindowProbe.followActiveSpace`).
- **No in-app updates.** `AppUpdater.inAppUpdatesEnabled` is `false`, so the official release cannot overwrite this copy.
  The project's Sparkle key stays because it also verifies the downloaded pricing rules.

Build and sign: `scripts/build-local.sh` (output in `build-local/`, nothing is installed).
