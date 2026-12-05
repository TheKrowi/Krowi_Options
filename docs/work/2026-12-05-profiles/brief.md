# Brief: a Profiles page and a question before a button runs
Asked by Krowi (maintainer). Source: Krowi_AchievementFilter's deep dive, item 1 ([docs/backlog.md](https://github.com/TheKrowi/Krowi_AchievementFilter/blob/main/docs/backlog.md), row 35 of [docs/codebase-analysis.md](https://github.com/TheKrowi/Krowi_AchievementFilter/blob/main/docs/codebase-analysis.md)); Krowi, 2026-12-05: the Profiles page moves into the library "together with the button addition".
Status: signed (Krowi, 2026-12-05)

## What you want and why

Five actions in KAF wipe player data in one click. Two of them are on the Profiles page: **Copy From** replaces the current profile with another, and **Reset Profile** empties it, for the settings profile and the filters profile alike. Only **Delete a Profile** asks first today. Krowi wants the library to own the Profiles page, so every addon on the library gets the same page and the same questions without writing them again, and wants a button row to be able to ask before it runs, which KAF's "Clear all" and "Include all" also need.

What a player sees, on every client the library is for:
- The Profiles page looks as it does in KAF today: the current profile, a new profile, Copy From, Delete a Profile, Reset Profile, for each profile set the addon has.
- Choosing a profile in Copy From, or clicking Reset, asks first in the window's footer, the way Delete a Profile and Defaults already ask: the question, Yes and No. Nothing changes until Yes.
- Nothing else changes; KAF keeps its own page until its paired change (Out of scope).

For addon authors (the contract grows, no new major name):
- **An execute option may have `Confirm()`**, the question the window asks before it runs. This holds for a button row, a check box's button and a dropdown's » button.
- **A new element kind, `Profiles`**: `{ Kind = "Profiles", Profiles = set }`, where the addon's set gives `List()` (the names), `Current()`, `Switch(name)` (a new name makes the profile), `Copy(name)` (into the current one), `Delete(name)`, `Reset()` (the current one), and optionally `NeedsReload` (every action lights the reload bar) and `Id` (the rows' ids). The data stays the addon's; the library draws the rows and asks.

## Done when

1. **An execute option with `Confirm` asks before it runs**, as a row's button, a check box's button and a dropdown's button; without `Confirm` it runs at once, as today. Shown by: a headless scenario per place, and a live `/kotest` step that clicks a fixture button, reads the footer's question, says No (nothing ran), then Yes (it ran).
2. **A `Profiles` element draws the five rows** from a fixture profile set: the current profile chosen in the first dropdown, the others without the current one in Copy From and Delete, the placeholder while nothing is chosen. Shown by: headless scenarios on `Flatten`'s rows, and a live step on the test addon's fixture tab.
3. **Copy From, Delete a Profile and Reset Profile each ask first; Switch and New do not.** No means the fixture set is unchanged; Yes makes the call. Shown by: the live step, which reads the fixture set's calls.
4. **The search finds the profile rows** by their names, as it does for KAF's page today. Shown by: a Structure search snapshot on the fixture.
5. **The phrases are in every locale file the library ships**, with KAF's translations of the six existing ones and the questions translated (D1). Shown by: the locale files in the diff; after the merge, the CurseForge export through `krowi:localization` prints "CurseForge now has every enUS phrase" and "has them all".
6. **Two copies:** an older copy loaded first draws nothing for the `Profiles` kind (as for any kind it does not know), and every changed file has a raised minor. Shown by: Structure's two-copy mixes; at the release, the two-copy gate.
7. **The test set passes** (`docs/sdlc-playbook.md`): every headless suite, and `Run-GameTests.ps1 all` on Retail and Mists, with no new `Read-GameErrors.ps1` row.
8. **Krowi has seen the page and a question** in the Retail client before the full runs (the kit's look-first rule).

## Decisions

**D1. What do the questions say?**
- **A (recommended): full sentences, in the style of the window's own Defaults question** ("Set every option of {section} back to its default?"):
  - Copy From: "Overwrite {current} with a copy of {profile}?"
  - Reset Profile: "Set every setting of {current} back to its default?"
  - Delete a Profile: "Delete the {profile} profile?"

  You notice: the question says what is lost. Cost: three new phrases, which the session translates into the 10 other languages in this change.
- **B: the row's name and the profile**, as KAF's Delete asks today ("Delete a Profile: Main?"): "Copy From: Main?", "Reset Profile: Default?". No new phrases; the question does not say that the current profile is overwritten.
- Without a decision the questions have no text.
- Recommendation A: the point of the work is that the player knows what Yes loses, and A says it in the window's own style.
- **Answer: A** (Krowi, 2026-12-05: "Full sentences").

**D2. When does 2.2 release?**
- **A (recommended): once this merges**, on your go, through `krowi:release`. KAF's paired change (its Profiles page on the element, the questions for Clear all and Include all) can start right after. The Data Manager split's table kind, if you choose it, ships in 2.3.
- **B: wait for the Data Manager split's table kind**, so both ship in 2.2. One release instead of two; KAF's questions wait until the split's direction is chosen and its kind is built.
- Without a decision the release waits.
- Recommendation A: the questions guard players' data now, and the Data Manager's direction is still open.
- **Answer: B** (Krowi, 2026-12-05: "Wait for the table"). This work merges to `main` when it is done; 2.2 releases once the table kind has merged too, and KAF's paired change starts after that release.

**Decided by the session:**
- **The data stays the addon's** (Krowi, 2026-12-05: KAF's settings store stays in KAF; KEVU is out of scope). The element takes six functions, not a database: KAF's store has them, and an AceDB database has the same six (`GetProfiles`, `GetCurrentProfile`, `SetProfile`, `CopyProfile`, `DeleteProfile`, `ResetProfile`), which the 2026-11-04 spike drew through an element of this kind.
- **The kind expands into option rows** (`Expand` in `Kinds.lua`, as a grid or a tab list does), so the search, the help pane, the changed lines and the reload bar work as for any option, and no new row builder is needed.
- **The rows' names come from the library's locale**, moved with KAF's translations: Current profile, New profile, Copy From, Choose a profile, Delete a Profile, Reset Profile, and Reset (the button). The headers ("Settings profile", "Filters profile") and the help stay the addon's: it writes a `Header` element before each `Profiles` element.
- **The questions use the window's footer** (`AskConfirm`), as Delete a Profile and Defaults do: no `StaticPopup`, which would run Blizzard's dialog code with the addon's taint.

## Rollout

1. The branch `feature/2026-12-05-profiles`: test first, then the change, the fixture and live steps, the locale files, the changelog (`## 2.2`), the minors; `Krowi_Options.toc` `## Version: 2.2`.
2. The look: deploy the test addon to Retail, open the fixture's Profiles section with a question showing, and ask you.
3. The test set on Retail and Mists; `krowi:taint-reviewer`; `/code-review`.
4. The pull request, merged by the session.
5. The CurseForge export of the new phrases (standing permission).
6. **Gated:** the 2.2 release through `krowi:release`, on your go, once the Data Manager split's table kind has merged too (D2): the two-copy gate on all five clients, the dry-run zip you validate, the upload as alpha. Until then the changelog's `## 2.2` entry stays without a date.

## Undo

- Before the release: revert the merge; nothing reached players.
- After the release: a 2.2.1 that reverts it. No saved variable changes shape: the library saves nothing new, and the profile data is the addon's.

## Areas of concern

- **Data leaving the machine:** the pull request on the public repo, the CurseForge export of phrases, and the release upload (gated). No secrets.
- **Money, live devices:** none.
- **Anything irreversible:** an upload cannot be deleted through the hosts' API (`WowAddons.md`); that is why the release is gated and the zip validated.
- **Taint and secret values:** the questions stay in the window's own footer; the button's click runs the addon's option as it does today. `krowi:taint-reviewer` on the diff.
- **Every client the TOC claims:** the rows are the existing option rows; Retail and Mists in game, the other three at the release's two-copy gate, Titan from source.
- **Blizzard API changes, other addons on the same frames:** none; no new Blizzard template or frame.
- **Saved variables:** none in the library; the profile data stays in the addon's own store.
- **Every locale:** D1's phrases and the six moved ones, in all 11 locale files.
- **Embedded libraries, two copies:** each changed file raises its minor (`Kinds.lua` 1 to 2, `RowMixins.lua` 1 to 2, any other file touched); an older copy ignores the new kind and an execute's `Confirm`.
- **The contract and its consumers:** it grows (a kind, an optional field); KAF keeps working unchanged until its paired change.
- **Data snapshots, player-facing text:** the questions and the moved names (D1).

### Rules nothing enforces

| Rule | Why nothing enforces it |
|---|---|
| Every changed file raises its minor | The preflight does not compare a file's diff with its minor (`docs/sdlc-playbook.md`). |
| The contract only grows | Nothing compares the element kinds or the option interface. |
| KAF's adoption is a paired KAF work item | Nothing links the two repos' pull requests. |

## Needs you

1. D1 and D2 (answered).
2. Your signature. It covers this worktree and branch, its commits and pushes, deploying the test addon to Retail and Mists, starting and quitting those clients through the kit (asking first when you used the PC in the last 5 minutes), the pull request and its merge, and the CurseForge export.
3. The look on Retail, before the full runs.
4. The go for the 2.2 release, once the table kind has merged too (D2).

## Out of scope

- **KAF's paired change**, a KAF work item after the release: its Profiles page on the element (its `ProfileOptions` in `Options/Window/Source.lua` goes) and the questions for Clear all and Include all.
- The Data Manager split's table kind and Ignore.
- Krowi_ExtendedVendorUI, and moving KAF's settings store into the library.
