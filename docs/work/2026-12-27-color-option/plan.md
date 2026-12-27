# Plan: A colour option, picked in the game's colour picker
Brief: [brief.md](brief.md). Status: accepted

## Files that change
- `ColorPicker.lua` (new, submodule `ColorPicker`, minor 0) and `Krowi_Options.xml`: the pick and a colour's reading and text.
- `RowMixins.lua` (3): the contract header, the `color` type, the square's place, click and hover.
- `RowFrames.lua` (3): `build.ColorSwatch`, the row's `Swatch`.
- `WindowHelp.lua` (1): the Default line of a colour. `WindowPage.lua` (2): the search does not run again on a pick; a section ends the pick. `WindowMixin.lua` (2): a tab and the window's close end it.
- Tests: suite `ColorOption`, `ContractAndErrors` 1-7, `Structure` S1, S3, S4, S6; the test addon's `Fixtures.lua` and `Steps.lua` (`color`, `color-cancel`, `color-keep`, `color-close`).
- `CLAUDE.md` (load order, minors, taint-sensitive areas), `_Packaging/Changelog.md` (`## 2.3`).

## Order of work
1. The code and its headless suite, on a stand-in for the picker in both orders of calling back.
2. The fixture's options and the in-game steps.
3. The look gate on Retail, then `/kotest all` on Retail and Mists.
4. Reviews, pull request, merge.

## Risks
- The real picker calls back otherwise than read in the source: the in-game steps drive the real one through its own buttons.
- A rounding in the picker marks an untouched option as changed: the colour is compared with what the picker gave right after it opened (C2).

## Proof
- `lua.exe Tests\headless\run.lua`: every check passes.
- `Run-GameTests.ps1 all -Client Retail`, then `-Client Classic`: no FAIL, no error in BugGrabber.

## Follow-ups
None.

## Review findings
| Finding | Fixed in | Lesson |
|---|---|---|