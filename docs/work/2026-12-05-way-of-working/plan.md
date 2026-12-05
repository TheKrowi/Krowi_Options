# Plan: Krowi_Options's layer of the way of working
Brief: [brief.md](brief.md). Status: approved with the brief's signature (Krowi, 2026-12-05)

The agent's working file. Harness work: the brief's signature approves it before the build (`WowPlaybook.md`, *Stricter rules*).

## Files that change
- `docs/sdlc-playbook.md` (new): the layer as the brief lists it, D1's answer in *Feedback loop*.
- `CLAUDE.md`:
  - *Taint-sensitive areas*: the line "Run the `krowi:taint-reviewer` agent after changing any of these" becomes a plain lead-in; the rule moves to the playbook.
  - *Testing*: "KAF's suites do not validate the library (Krowi, 2026-11-07)" and the pairing rule move to the playbook; the how-to (pointing a KAF worktree's submodule at the branch, committing the pointer after the release) stays.
  - *Git and release* becomes *Releases*: the lines on `main`, the `gh` writes, `krowi:release` and `--stability alpha` move to the playbook; the changelog and host project lines stay.
  - The opening paragraph names `docs/sdlc-playbook.md` for the way of working.
- `claude-global`, `tools/playbook-repos.txt`: one line under the WoW kit's repos.

## Order of work
1. After the signature: commit the signed brief and this plan (`docs(work): brief for 2026-12-05-way-of-working`).
2. Write the playbook and edit `CLAUDE.md`; commit `docs: the repo's layer of the way of working moves into docs/sdlc-playbook.md`.
3. Run `Test-Playbooks.ps1`'s shape check on the worktree's file (`Get-PlaybookShapeProblems -Filled -AllowAs`); fix until it reports nothing.
4. `/code-review` on the diff; fix or list.
5. Push, open the PR, merge with a merge commit.
6. `claude-global`: branch, the line, commit, push, PR, merge.
7. Proof (Done when 2, 3), then the closing commit on `main` (brief `done`), back to `main`, worktree removed, branches deleted.

## Risks
- A line moved and also left in `CLAUDE.md`: the release preflight fails when the two disagree on `--stability`; step 3 and the review read both files.
- The shape check follows `as WowPlaybook.md` up to the kit's layer: a wrong *Builds on* path fails it (step 3).

## Proof
- Done when 1: the PR diff; `git grep -n "stability" CLAUDE.md docs/sdlc-playbook.md` shows it only in the playbook.
- Done when 2: `pwsh -NoProfile -File C:\git\claude-global\tools\Test-Playbooks.ps1` prints `PASS Krowi_Options`.
- Done when 3: `Check-ReleaseReady.ps1 -ReportOnly` in `Krowi_Libraries\Krowi_Options` prints `Upload stability: alpha (from docs/sdlc-playbook.md)`.

## Follow-ups
None: every check runs right after the merges.
