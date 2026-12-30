# Brief: A colour option, picked in the game's colour picker
Asked by Krowi (maintainer). Source: Krowi_ExtendedVendorUI's move to this library; its colour of the mark on collected items has no control here.
Status: done (2026-12-30; checked and signed by the agent 2026-12-27, the look approved by Krowi with the game's size and the greying kept)

## What you want and why
Krowi_ExtendedVendorUI moves its settings into the options window, and one of them is a colour (the mark on collected items). An option row can draw a check box, a slider, a dropdown, a button, a text box or key buttons, but no colour. The outcome: a row with a small square in the option's colour; a click opens the game's own colour picker, the addon shows the colour while the player drags, Okay keeps it and Cancel puts the old one back.

## Done when
1. **The contract.** `RowMixins.lua`'s header names the option type `"color"` and `ContractAndErrors` 1-7 requires it:
   - `Get()` returns the colour as `{ r, g, b }`, three numbers from 0 to 1 by position, the shape a table cell's `Color` has. The library reads it at once and never keeps or changes that table.
   - `Set(color)` gets a new `{ r, g, b }` on every call, also while the player drags, so the addon may keep it.
   - `IsChanged` compares the three numbers, not the tables. `GetDefault` returns true and a colour of the same shape.
   - Further positions in the table are ignored and `Set` never gives any. No transparency.
2. **Headless,** every suite green, with a new suite `ColorOption` for:
   - the row: the square shows the colour, greys out with the option, still explains it while greyed, and is hidden on a recycled row of another type; a row without the square (built by an older `RowFrames.lua`) draws no control and raises nothing;
   - a colour that is missing or not three numbers draws white, and numbers outside 0 to 1 are held to them;
   - opening sets nothing, though the game calls back while it opens the picker; Okay without a change sets nothing;
   - every change in the picker reaches `Set` and `window:OnOptionChanged` once, the same colour again reaches neither;
   - Cancel sets the colour from before the picker opened, in both orders the clients use (Retail calls back, then hides; Classic hides, then calls back), and sets nothing when nothing was picked;
   - decisions 2 to 5 below, each case;
   - an error in the addon's `Set` goes to the error handler and the picker still closes;
   - while searching, a pick refreshes the rows without searching again, as a slider's drag does;
   - the help pane's Default line shows a small square in the default colour and its hex code, or the option's own `FormatValue` where it has one.
3. **In game, Retail and Mists.** The fixture tab has a colour option and one greyed out; a new step opens the real picker, picks, cancels, picks and keeps, resets, and closes the window with the picker open. `Run-GameTests.ps1 all` green on both.
4. **Krowi approves the look** on Retail before the full runs.
5. **Versioning.** Every changed file raises its minor, the new file starts at 0, and `CLAUDE.md`'s table and an undated `## 2.3` changelog entry say so.
6. **Reviews.** `/code-review` on the diff and `krowi:taint-reviewer`, which is asked by name about the game's gamepad interface (the picker's show and hide switch gamepad bindings).

## Decisions
No question for Krowi before the look gate (Done when 4).

Decided by the session. Where a decision here narrows a Done when check, the decision holds.
1. *A type of option row, not a new element kind.* Name, changed line, undo arrow, Defaults, reload bar, search and help then work unchanged. The value is one table because the interface passes one value everywhere (`Set(value)`, `GetDefault`, `FormatValue(value)`). A colour beside a check box (`With`) or in a table's or grid's cell is not supported: it draws no control and raises nothing.
2. *Only Okay keeps a pick.* The library closes the picker and puts the old colour back, as Cancel does, when the options window closes, when a section or a tab is opened in it (also the same one again), and when a colour's square is clicked while the picker is open (the picker then opens for that square's option, also when it is the same one). On Retail the game itself cancels on any click outside the picker; Classic's stays open, so this makes both behave alike. Hiding the whole interface (Alt+Z) is no close: the picker comes back with the window, and the pick goes on. Typing a search, and scrolling, leave the picker open on Classic; its picks still go to its option; emptying the search opens its section again, which closes the picker. A greyed square takes no click, so it closes nothing. The library ends only its own pick: a picker another addon has open is only taken over by a click on a square, as the game does for any caller. Two addons' tabs in this window share the library, so between them this decision holds, not 5.
3. *Something else changed the option while the picker was open* (its undo arrow, Defaults, the addon): Cancel, or the closing of decision 2, then leaves the newer colour. Told by comparing the option's colour now with what it held right after the last pick. A new pick after it sets the option again, and Cancel then goes back to the colour from before the picker opened. This also goes before 4. Okay sets only a colour not read from the picker before, so Okay after an undo leaves the undone colour.
4. *The option greys out or hides while the picker is open:* further picks are ignored until it is back; Cancel still puts the old colour back.
5. *Another addon takes over the game's picker:* what was picked so far stays, and the library neither hides that picker nor sets anything any more. The same holds after a pick ended in any other way: a late call from the picker sets nothing.
6. *The library sets nothing on Blizzard's frame itself.* It calls `ColorPickerFrame:SetupColorPickerAndShow`, the game's own way in on all six clients, and `Hide`. No strata, level or place: the picker is a DIALOG frame, above the window's HIGH.
7. *The square is the library's own textures,* in the look and the measures of the game's colour swatch (white edge, gold under the mouse; 14 wide, centred under the check boxes as in the game's options, `SettingsColorSwatchTemplate`), not `ColorSwatchTemplate`: its hover scripts and mouse settings are its own, and Titan Reforged cannot be tested here.
8. *A pick on an option that needs a reload lights the reload bar,* and a Cancel after it leaves the bar lit, as a slider moved and moved back does. Putting a colour back is a change like a pick: `Set` with what the row showed before (white for a colour that was none), then `window:OnOptionChanged` while the window shows, also when it equals the last pick, and also when `Set` raised.
9. *The picker's code is a new file,* `ColorPicker.lua` (submodule `ColorPicker`, loaded before `RowMixins.lua`), under `lib.Internal`: `PickColor`, `EndColorPick`, `ColorRGB` and `ColorText`. The hex code is written `#FF8000`; with a `FormatValue` its text stands alone. What `IsChanged` says of a broken saved value is the addon's.

10. *Not in the gamepad interface* (Retail and WoW Forever; the taint review's finding, 2026-12-27). There the picker's show and hide switch the game's shared gamepad bindings; from addon code that taints them until a reload, and in combat the game then blocks its own. So the square is greyed out and opens nothing while that interface is on. Mouse and keyboard players notice nothing.
11. *Accepted:* on Classic the game's menu button hides every special window without calling the picker's Cancel, so a colour being dragged then stays, though Okay was not pressed. Telling that from Okay needs a hook on the picker.

Brief check: 2026-12-27, Sonnet, 61 cases, 6 conflicts, 12 gaps: the conflicts were exceptions the decisions make, now said so (decisions 2, 3, 5 and their first line); each gap answered in decisions 1 to 5, 8 and 9, the reviewer's outcome left to the review

## Rollout
1. Branch `feature/2026-12-27-color-option`; build; headless suites.
2. Deploy the test addon to Retail, Krowi looks; then `/kotest all` on Retail and Mists.
3. Reviews, PR, merge by the session. Tell the Krowi_ExtendedVendorUI work.
4. **Gated:** the 2.3 release, on Krowi's go. Krowi_ExtendedVendorUI cannot ship its colour option before it.

## Undo
Revert the merge commit before the release. After it the type stays (the contract only grows); a fix ships as 2.3.1.

## Areas of concern
- **Data leaving the machine, money, live devices, anything irreversible:** none; the library stores no colour.
- **Blizzard hooks, protected actions:** no hook. `ColorPickerFrame` is not protected, so it may show and hide in combat.
- **Two copies and the minors:** an older `RowMixins.lua` with the newer `RowFrames.lua` never shows the square, which is built hidden; the reverse is in Done when 2. An older copy alone draws the row without a control.
- **The frozen contract and its consumers:** grows by one type; Krowi_AchievementFilter uses none of it and needs no change.
- **The six clients:** Titan argued from source: the same picker code as Anniversary.
- **Taint-sensitive areas:** the picker keeps the library's functions as the callbacks of its last use, as with every addon that opens it. On Retail the first switch to the gamepad interface after a pick, without a reload between, reads one of them (`opacityFunc`); no addon code can prevent that. In combat the picker opens and hides freely with mouse and keyboard.
- **Locale:** no new phrase.

### Rules nothing enforces
- Every changed file raises its minor.
- The contract only grows.

## Needs you
- A look at the square and the picker on Retail (Done when 4).
- The go for the 2.3 release.

## Out of scope
- Transparency; a colour as a `With`; presets or class colours.
- Moving Krowi_ExtendedVendorUI's settings.