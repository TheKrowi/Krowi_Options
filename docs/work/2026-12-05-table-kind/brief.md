# Brief: A table element: columns with help, rows of text, check boxes and buttons
Asked by Krowi (maintainer). Source: Krowi_AchievementFilter's docs/work/2026-12-05-data-manager (decision 1A: the Data Manager becomes a section of the options window).
Status: done (2026-12-05: merged in TheKrowi/Krowi_Options#20 and #21, released as 2.2 on Krowi's go); signed (Krowi, 2026-12-05, in Krowi_AchievementFilter's `docs/work/2026-12-05-data-manager/brief.md`, whose signature covers this branch, work folder and PR)

## What you want and why
KAF's Data Manager leaves its own window and becomes a section of the options window: a table with a row per character, column titles that sort, a check box per tooltip flag, and Export and Delete buttons per row ([mockups](https://claude.ai/artifact/Aok1En3oBwBQ9HkuF9LK22), approved by Krowi 2026-12-05). No element kind can draw it: a Grid is a 180 px label and five check boxes of 72 px (`RowMixins.lua:694-760`). The outcome: a public `Table` element any consumer can use, drawn as rows in the page's own list, so the window's scrolling, height resize, search and help pane work on it as on every other row.

## Done when
1. **The contract.** `RowMixins.lua`'s header names the kind, and `ContractAndErrors` 1-7 requires it:

   `Table { Columns = { { Title, Width, Align, Help, Sorted } }, Rows = { { Key, Name, Cells } }, OnSort }`
   - A column: `Title` (one or two lines), `Width` in px (columns run left to right from the row's name edge), `Align` (`"LEFT"`, `"CENTER"` or `"RIGHT"`; default `"LEFT"`), `Help` (what the help pane shows for the column: anything with `GetLabel`, optionally `GetDescription`), `Sorted` (`"ASC"` or `"DESC"` draws an arrow after the title).
   - `OnSort(column)`, when given, runs on a click on a column's title; the window then reads the section again.
   - A row: `Key` (unique in the table; the page's signature reads it), `Name` (what the search finds the row by), `Cells`, one per column, nil for an empty one.
   - A cell is text, `{ Text, Sub, Color, Icon }` (a grey `Sub` after the text, `Color` `{ r, g, b }`, `Icon` an atlas or texture with an optional `IconSize`), or an option, `{ Option, Atlas }`: a toggle draws a check box, an execute an icon button showing `Atlas`. An execute option's optional `Confirm()` returns the question the window asks before it runs.
   - Under the mouse a title or a text cell shows its column's `Help`, an option cell its option's help.
2. **Headless.** Every suite passes, with checks for: the kind's expansion and signatures (a changed sort or row order redraws the page, a changed check box only refreshes it), the search (a row found by `Name`, bringing the titles), the cells' clicks (a check box sets its option and reports it, an execute runs, or asks first when it has `Confirm`), a title click calling `OnSort` and reading the section again, the hover reporting the right help, and Structure S1/S2/S3/S6 recording the new builders, mixins and snapshots.
3. **In game, Retail and Mists.** The test addon's fixture section has a table (a text column with an icon and a sub text, a toggle column, an execute column with `Confirm`, a sorted column); a new step hovers, clicks and sorts it and checks the help pane, the option and the question; `Run-GameTests.ps1 all` green on both clients; no row wider than the page (635, or 619 with the navigation's scroll bar).
4. **Versioning.** `Kinds.lua`, `RowFrames.lua` and `RowMixins.lua` raise their minors for 2.2 (once, with the profiles change if it lands first); `CLAUDE.md`'s versioning table and the `## 2.2` changelog entry (undated, shared with the profiles change) say so.
5. **Reviews.** `/code-review` on the diff; `krowi:taint-reviewer` only if a taint-sensitive area changes (`CLAUDE.md`).
6. **Released as 2.2** on Krowi's go, after the profiles change merged too (Krowi, 2026-12-05, "Wait for the table"). *After the merge.*

## Decisions
No decision for Krowi: the signed KAF brief decided the element exists, and its shape is the session's (that brief, "Decided by the session").

**Added by Krowi at KAF's look gate, 2026-12-05: a wide view.** The Data Manager's table looked cramped on the 635 px page; Krowi: "add a setting to the options window (krowi_options work) to have a wide view option that affects the entire options screen and not a single window ... use the talent frame's width for the 'wide' setting". So this item also adds:
- a Wide view check box in the window's footer, before Search descriptions, kept for every addon's tab like the pane's state (`WideView` in the shared `Window` block);
- with it on, the window as wide as Retail's talent frame with the pane open (`PlayerSpellsFrame`, 1618 px, `Blizzard_PlayerSpellsFrame.xml:11`; `lib.Internal.Geometry.WideWidth`), 1268 with the pane collapsed, the page taking the 318 px added (635 to 953) and the pane keeping its width;
- a table's columns grown in proportion to fill a page wider than they add up to, never shrunk.

Decided by the session: 1618 is the whole window's width with the pane open (it still fits a 1920 px screen); a second look gate judges it. Done when 3 gains the wide-view step, and the `sizes` and pane steps expect the wide widths while it is on.

**Added by Krowi after approving the table's look, 2026-12-05:** "make wide the default", and "overview should adopt to the wider size so the image blocks are 4 or 5 instead of 3 stretched". So this item also:
- opens the window in the wide view unless the player turned it off (a saved `WideView = false`); a block without the key, from 2.0 or 2.1 or never ticked, opens wide;
- puts as many Overview cards in a row as keep a card about its width on the game's page (204): three there, five on the wide view's 953 px page (181 each). Done when 2 gains the headless checks of both (suite `WideView`), and 3 the `overview-cards-wide` and `overview-cards-normal` steps and the `resize` step in either view.

Decided by the session:
- *The count follows the page's width*, not the view's flag (`lib.Internal.CardsPerRow`, a card's least width 170 px): it is counted once as the page's rows are made and kept on each row, so a row's height and its cards' width agree, and both page widths of a view (with and without the navigation's scroll bar) give the same count.
- *Five, not four:* both are about 11 % from the normal card's width; five shows more cards per row. Krowi saw both at the look gate (a temporary switch in the test addon, never committed) and the least width changes to 190 for four. **Answer (Krowi, 2026-12-05, at the look gate in Retail, KAF's and the test addon's Overview):** "Five, approved", which also approves the wide view as the default. With it one remark: "right side is rly close to the scrollbar, also with the original 3"; so the cards keep a 12 px gap (the gap between cards) before the page's scroll bar in both views, cards 200 px wide on the game's page and 179 in the wide view, still three and five a row.
- *A window from an older `WindowFrame.lua`*, without the check box, stays in the normal view: a player could not turn the wide view off there.

**Decided by the session:**
- *A kind drawn as rows in the page's list* (`Table` expands into `TableHeader` and one `TableRow` per row, as `Grid` does), not a frame the addon draws itself: the window's scrolling, resize, search, help and signature then work unchanged.
- *The library does not sort.* The consumer orders its rows and marks the sorted column; a title click only tells it which column. Data and sort order stay the consumer's.
- *Cell children are made on first need* and kept: rows are pooled per kind across every table of every tab, so a row can meet tables of different widths.
- *The question before a button runs* uses the window's own question bar (`AskConfirm`), through the same `Confirm` the profiles change gives execute rows, so a consumer learns one contract.

## Rollout
1. This branch `feature/2026-12-05-table-kind`, worktree `feature-2026-12-05-table-kind`, from `main` a2d11ec.
2. The kind, its builders and mixins, the contract header; the headless checks; the fixture and the in-game step.
3. Headless suites, then `/kotest all` on Retail and Mists (each run asked of Krowi first while the kit's idle check is unreliable).
4. `/code-review`; PR into `main`, merged by the session. If the profiles change merged first, this branch is cut again from `main` after it.
5. KAF's branch points its `Libs/Krowi_Options` at this branch to build and test the Data Manager section (KAF's work item proves the pairing).
6. **Gated:** the 2.2 release on Krowi's go, after both changes merged.

## Undo
Revert the merge commit before the release: no consumer uses the kind until KAF's Data Manager merges after 2.2. After the release the kind stays (the contract only grows); a fix ships as 2.2.1.

## Areas of concern
- **Data leaving the machine, money, live devices, anything irreversible:** none; the library stores nothing for the kind.
- **Two copies and the minors:** the three files raise together (`Kinds.lua:25-26`); an older copy that lacks the kind draws nothing for it ("A kind the window does not know draws nothing"), and the newest copy of each file wins.
- **The frozen contract:** it grows by one kind and one optional field on execute options (`Confirm`, shared with the profiles change).
- **Clients:** plain frames, font strings, textures and the library's own check box; every atlas used goes into the test addon's `libraryAtlases` list, checked per client.
- **Taint-sensitive areas:** none expected (rows of the library's own frames); checked against `CLAUDE.md`'s list.
- **Locale:** no new library phrase expected (the titles and texts are the consumer's).

### Rules nothing enforces
- Every changed file raises its minor.
- The contract only grows.
- The KAF change that uses the kind is paired (KAF's docs/work/2026-12-05-data-manager).

## Needs you
- The in-game runs, asked first while the idle check is unreliable.
- The go for the 2.2 release.

## Out of scope
- The Profiles element and the question on execute rows elsewhere (docs/work/2026-12-05-profiles).
- What KAF puts in its table.
