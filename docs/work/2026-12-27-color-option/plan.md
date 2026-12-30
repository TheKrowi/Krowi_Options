# Plan: A colour option, picked in the game's colour picker
Brief: [brief.md](brief.md). Status: done, merged in [#24](https://github.com/TheKrowi/Krowi_Options/pull/24); in 2.3, not released yet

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
- Result, 2026-12-28 (aaf1e79): headless 242 passed; Retail 12.1.7 154 passed, 0 failed, 1 skipped; Mists 5.5.4 155 passed, 0 failed, 0 skipped; no error naming the library in BugGrabber. The skip is `toggle-reset-clipped`, whose hover Retail does not serve; it was skipped there on 2026-12-05 too, before this work, and passes on Mists.
- Again on 2026-12-28 after the square took the size of the game's own (5a19cea): headless 242 passed; Retail 154 passed, 0 failed, the same skip; Mists 155 passed, 0 failed. Krowi_ExtendedVendorUI was off on Retail for this run, since its installed copy held the larger square at the same minors.

## Follow-ups
None.

## Review findings
| Finding | Fixed in | Lesson |
|---|---|---|
| Code review: after Okay, an addon that moves the picker's colour the old way (GW2_UI, LibUIDropDownMenu) set the option | `ColorPicker.lua`: a hidden or taken picker ends the pick; C9b | none: a detail of this file, in its comment |
| Taint: in the gamepad interface the picker's show and hide taint the game's bindings until a reload | `CanPickColor`, the square greyed; C15b | `CLAUDE.md`, *Taint-sensitive areas* |
| Taint: the first switch to the gamepad interface after a pick reads our `opacityFunc` | accepted (brief, *Areas of concern*) | none: true of every addon's pick |
| Taint review: Classic's game menu button hides the picker without its Cancel, so the pick stays | accepted (brief, decision 11) | none: needs a hook |