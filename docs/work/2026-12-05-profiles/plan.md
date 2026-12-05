# Plan: a Profiles page and a question before a button runs
Brief: [brief.md](brief.md). Status: merged in #19 (`3906a93`), exported to CurseForge; the 2.2 release waits for the table kind (D2)

## Files that change
- `RowMixins.lua`: the contract header (an execute's `Confirm()`; the `Profiles` kind in the list of kinds); `OnLoad`: the row's button and the dropdown's button run their option through one local `RunExecute`, which asks through `window:AskConfirm` when the option has `Confirm`; minor 1 to 2.
- `Kinds.lua`: `kinds.Profiles`, an `Expand` that adds the five option rows of `element.Profiles`, made once per set (a weak-keyed cache, so the page's signature and the hovered help see the same options on every read); the options' texts from `lib.L` at call time, the questions' `{current}` and `{profile}` replaced with `gsub` and a table (a profile name with `%` stays as it is); the header comment; minor 1 to 2.
- `Localization/*.lua` (11 files), below the marker, sorted: Current profile, New profile, Copy From, Choose a profile, Delete a Profile, Reset Profile, Reset (KAF's translations), and the three questions of D1 (translated here).
- `Tests/headless/suites/Bugs.lua`: `B32` (an execute with `Confirm`: the row's button, a check box's button, a dropdown's button; No and Yes) and `B33` (the `Profiles` kind: its rows, their values, which ask, what Yes calls).
- `Tests/headless/suites/Structure.lua`: the snapshots that change with the fixture (search, signature) and the minors, only where they record them.
- `Tests/Krowi_OptionsTests/Tests/Fixtures.lua`: a profile set kept in memory, with its calls recorded, drawn by a `Profiles` element in the fixture tab's Profiles section; an execute with `Confirm` there. `Steps.lua`: live steps `execute-confirm` and `profiles`.
- `Krowi_Options.toc` `## Version: 2.2`; `_Packaging/Changelog.md` `## 2.2` (no date, D2); `CLAUDE.md` (the minors table, the contract's kinds).

## Order of work
1. **Test first.** `B32` and `B33` with `Recorded` as the code behaves today (a click runs at once; the kind draws nothing); headless green. Commit `test: an execute that asks, and a Profiles element (B32, B33)`.
2. **The change.** `RowMixins.lua`, `Kinds.lua`, the minors; `Recorded` set to `Target`; headless green. Commit `feat: an execute option can ask first, and a Profiles element draws a profile set`.
3. **The phrases** in the 11 locale files. Commit `locale: the Profiles page's phrases`.
4. **The test addon:** the fixture and the two live steps; the Structure snapshots. Commit.
5. **The look** (Needs you 3): `Send-GameInput.ps1 -State`; deploy the test addon to Retail, open the fixture's Profiles section, choose a profile in Copy From so the question shows, screenshot, publish it on an Artifact page, ask Krowi.
6. **The test set:** `Run-GameTests.ps1 all` on Retail and Mists; `Read-GameErrors.ps1`.
7. **Reviews:** `Find-DeprecatedApi.ps1` on the changed files, `krowi:taint-reviewer`, `/code-review`; fixes committed.
8. Changelog, TOC version, `CLAUDE.md`; PR; merge; the CurseForge export.

## Risks
- **An option table made on every read** would change the page's signature on each refresh and redraw the page; the cache per set guards it, and `B33` reads the rows twice and compares.
- **The question's Yes runs later**, after the page may have changed: `RunExecute` keeps the option and the window, not the row, which the list may hand to another element.
- **A translator's text without `{current}` or `{profile}`** shows without the name; the `gsub` leaves any other text alone.
- **Two copies:** an older `Kinds.lua` draws nothing for `Profiles`, an older `RowMixins.lua` runs an execute without asking; both minors rise, so a newer copy wins.

## Proof
- Done when 1, 2, 3: `B32`, `B33` in the headless run; the live steps in `Run-GameTests.ps1 all` on Retail and Mists.
- Done when 4: the Structure search snapshot.
- Done when 5: the locale files; after the merge, the export's two lines.
- Done when 6: Structure's two-copy mixes; the release's two-copy gate.
- Done when 7: the headless run's last line and the two `Run-GameTests.ps1` exits.
- Done when 8: Krowi's answer to the look.

## Departures and review outcomes
- **In game, the dropdowns' arrows** are greyed while Copy From and Delete a Profile show their placeholder, so the profiles step picks the first choice through the dropdown's `Pick`, as a click in the list does (first Retail run, 2026-12-05: 22 passed, 2 failed on that; the second 24 passed).
- **Taint review** (2026-12-05): no taint or secret-value finding. Two other points:
  - Current profile repaired at draw: a set whose `List()` leaves out the current profile would have switched the profile while the row was drawn (`SelectShown`). `B33d` reproduced it; the Current profile dropdown now adds the current profile to its choices, as KAF's store lists it.
  - An execute's `Confirm()` is called without `Protected`, as a select's `Confirm(value)` already is: an addon's error there ends the click. Kept as it is, the same for both; listed in the PR.
- **`Find-DeprecatedApi.ps1`** against live and classic: no uses. **`/code-review`** (low): no findings.
- **The first full Retail run** (130 passed, 1 failed): the page walk calls `Get` on every option, and Reset Profile's had none. `B33e` checks the whole option interface on the profile rows; the fix gives `ProfileOption` a `Get`.

## Results
- Look: Krowi approved the Profiles page and its question in Retail, 2026-12-05 ([the screenshot page](https://claude.ai/artifact/8jxEUSY7xmXceBhbTnqdtz)).
- Headless: 186 passed, 0 failed.
- In game, `Run-GameTests.ps1 all`: Retail 12.1.7, 131 passed, 0 failed (11:09); Mists 5.5.4, 131 passed, 0 failed (11:14); no Lua error naming Krowi_Options on either.

## Follow-ups
The CurseForge export ran after the merge (2026-12-05: "CurseForge now has every enUS phrase", 10 added; every language "has them all").
- Check after: 2026-12-19 | Done when 6 | the 2.2 release's two-copy gate on all five clients, once the Data Manager split's table kind has merged (D2); the brief is done after it
