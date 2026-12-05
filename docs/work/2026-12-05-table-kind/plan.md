# Plan: A table element: columns with help, rows of text, check boxes and buttons
Brief: [brief.md](brief.md). Status: accepted

## Files that change
- `Kinds.lua`: `kinds.Table` (Expand into one `TableHeader` and a `TableRow` per row, the header's `Key` from the sort and the titles), `kinds.TableHeader` (Build `TableHeaderRow`, Height 34, `Search = { Columns = true }`), `kinds.TableRow` (Build `TableRow`, Height 28, `Names` = the row's `Name`, `Cells` = the cells' options, `Search = { UnderColumns = true }`); minor 1 to 2.
- `RowFrames.lua`: `build.TableHeaderRow`, `build.TableRow` (a mouse-enabled row with its hover; the cells made on first need by the mixin); minor 1 to 2.
- `RowMixins.lua`: `TableHeaderRow` (titles as buttons placed by the columns' widths from the name edge, the sort arrow, the hover's help, the click's `OnSort` then `ReloadSection`), `TableRow` (per cell: a text with icon and grey sub text, a check box, or an icon button; clicks set the option and report it through `OnOptionChanged`, an execute with `Confirm` asks through `AskConfirm` first; the hover reports the column's help or the cell's option), the contract header's `Table` line and the execute option's `Confirm`; minor 1 to 2.
- `Tests/headless/suites/Bugs.lua` or a new `Table.lua` suite in `run.lua`'s list; `Structure.lua` S1 (mixins, builders), S2 (search snapshot), S3 (signature); `ContractAndErrors.lua` 1-7 (the word `Table`).
- `Tests/Krowi_OptionsTests/Tests/Fixtures.lua` (a table on the events section, its options in `SectionOptions`), `Steps.lua` (a `table` step; `libraryAtlases` if an atlas is new), `Scenarios.lua` if a headless scenario fits.
- `CLAUDE.md` (versioning table), `_Packaging/Changelog.md` (`## 2.2`, undated, `### Added`).

### Krowi's additions after the table's look gate (2026-12-05: wide view on by default, Overview's cards fill it)
- `WindowMixin.lua` (`Init`: wide unless `WideView == false`, and only with the check box), `Krowi_Options.lua` (the header's `WideView` line); both raised for 2.2 already.
- `RowMixins.lua` (`CardsPerRow`, `CardWidth(rowWidth, columns)`, `CardRowHeight` and `CardRow:Init` reading the row's `Columns`, cards made on first need), `Kinds.lua` (`Flatten(elements, known, window)`, `Expand(element, list, window)`, `Cards` counting once and keying `<count>:<names>`); both raised for 2.2 already.
- `WindowPage.lua`: `ReadPage` hands the window to `Flatten`; minor 0 to 1.
- Tests: suite `WideView` (W1-W8) in `run.lua`; the harness's window stand-in 1300 wide; Structure S3 (overview keys) and S6 (`CardsPerRow`); the test addon's `overview-cards*` steps count the cards per row, `overview-cards-wide` and `-normal` new, `resize` and `Restore` keep the view.
- Two copies: an older `RowMixins.lua` without `CardsPerRow` keeps three to a row (W7); a row from an older `Kinds.lua` without `Columns` draws three (W8); a window without the check box stays normal (W1).
- KAF: its `options` scenario counts Overview's rows with `CardColumns` (still 3), not the drawn rows; its window opens wide by default now. Told to the parent session, which owns KAF.
- Look gate: the test addon's Overview in both views, five against four through a temporary switch that is never committed.
- Done (2026-12-05): Krowi chose five and asked for a gap before the scroll bar, which the cards now keep in both views (12 px); headless 213/0 (suite `WideView` W1-W9, `Table` T16); in game at 7c6372c with every loaded copy this checkout's (`Deploy-TestAddon.ps1 -Consumers`): Retail 12.1.7 `all` 142 passed, 0 failed, 1 skipped (library-globals, by design after the window is made), Mists 5.5.4 `all` 143 passed, 0 failed; no Lua error of the library in BugGrabber.
- Code review (high): a table's execute cell without an atlas or texture kept a pooled button's art (fixed, T16); the Wide view check box squeezed the reload bar in long locales with the wide view off and the pane collapsed (fixed as Krowi asked: "IF it's too long, wrap and put it on a 2nd line and move the 1st line up too. if it's not too long, keep it as is"; `WindowMixin:FitReloadText` in `WindowPage.lua`, headless W10, in-game step `reload-bar-fit` with the game's German text).
- Final runs at fc1689a (every loaded copy this checkout's): headless 214/0; Retail 12.1.7 `all` 144 passed, 0 failed, 1 skipped (by design); Mists 5.5.4 `all` 145 passed, 0 failed; no Lua error of the library.

## Order of work
1. The kind, builders and mixins, the contract header; syntax check.
2. Headless checks, then `Tests\headless\run.lua` green.
3. The fixture and the step; `Deploy-TestAddon.ps1 -WhatIf`, deploy, `Run-GameTests.ps1 all` on Retail and Mists (asked of Krowi first).
4. KAF's branch builds the Data Manager on it (KAF's work item); fixes found there come back here.
5. `/code-review`; PR, merged; if the profiles change merged first, cut again from `main` and raise only the minors it did not.
6. Release 2.2 on Krowi's go.

## Risks
- **Pooled rows across tables:** a row built for one table is reused for another with fewer or more columns; every `Init` hides the cells it does not use and makes the ones it lacks.
- **Two copies:** an older `RowFrames.lua` with a newer `RowMixins.lua` (or the reverse) must not error; the three files raise together, and a mixin method checks for the children it needs.
- **Width:** columns that add up past the page (635, or 619 with the navigation's scroll bar) overflow; the step checks the fixture's table fits, and the contract says the widths are the consumer's.

## Proof
- `& "E:\World of Warcraft Addon Development\Krowi_ClaudeKit\tools\lua51\lua.exe" Tests\headless\run.lua`: every suite passes.
- `Run-GameTests.ps1 all -Client Retail` and `-Client Classic`: green, the `table` step included.

## Follow-ups
Check after: 2026-12-12 | Done when 6 | the 2.2 tag on GitHub and its upload | proven 2026-12-05: tag 2.2 (release commit 84e0889), uploaded as alpha to Wago, CurseForge and GitHub after the two-copy gate passed on Retail, Mists, Forever, Era and Anniversary
