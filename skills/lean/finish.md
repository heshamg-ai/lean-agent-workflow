# Finish the feature (step 7)

Claude: do the six points in this order. Add a line to `work/<feature>/status.md` when a point is done: its number (`7.1` to `7.6`), the result, and the commit it ran on. In points 2 to 4 add one after each call too (`7.2 review`, `7.2 checked`, `7.3 ios`), so that a new session repeats nothing. After a later fix, an older look or slow check counts only if the fix touched nothing it covers. The outside review is never repeated: the verifier reads every fix.

## Fixes

What still needs fixing now goes into one last package, `<feature>-out`. Make it when the first fix comes up: a row in `plan.md`, its folder, a `status.md`, and a `brief.md` that lists, for each fix, the findings to fix, the file they are in, and the base commit. **A fix** here always goes like this, with a line in the package's `status.md` after each call:
- `lean-fixer` on those findings, with a new name for its answer (`fix-1-response.md`, `fix-2-response.md` …, in this package's folder), then the gate (step 3 of `SKILL.md`; a risk file is noted for the report, and the rounds stay as they are here), then `lean-verifier` on them and the fix delta. The verifier does every round of this package and writes the next `R<n>.md`.
- Blocking defects left (step 5 of `SKILL.md`): the fixer and the verifier again, at most 3 verify rounds for one fix. Then the owner decides each open finding. The same look or slow check wrong again after two fixes: stop and ask the owner too.
- A defect that only this step found slipped past a package's own review: stop that kind at its source too (step 6 of `SKILL.md`).
- Close the package after point 5 like any other: `6 package | done` in its `status.md`, and `done` in `plan.md`.

## The six points

1. **Backlog.** With nothing Open in `backlog.md`, go on. Otherwise the Open items are a fix; when the verifier has confirmed it, take them out of the file.
2. **Outside review.** Call a fresh `lean-reviewer` on the whole branch, from the feature's first base commit to its head. Say in the prompt that it is an outside review. Give it the briefs, the decision log and the file to write, `work/<feature>/outside-review.md`, and *not* the earlier reviews, so it reads with its own eyes.
   - More than about 25 changed source files: you may split the reading. One `lean-reviewer` for each 25 files or fewer, and one more for the main flows from start to end and the build files, each with its own file and first number (`outside-review-2.md`, OUT-201).
   - No defects: go on.
   - Otherwise call `lean-verifier` to check each finding against the code, the briefs and the decision log. It writes its verdict and its own severity in the same file. The confirmed defects are a fix.
   - You may skip this point for a change of a few lines; then say so in the report.
3. **Look at the real thing.** Follow *Look* in the config: run the real program the way a user will get it (a release build when there is one). Take a picture of each screen, open it and look at it: a green test doesn't see a photo that never appears.
   - On every platform, version and screen size you support: the feature's main flow, once.
   - Then go further, once per platform. Start from every other place a user can. Open data that the version before this change has saved (make it yourself). After a save, close the program and open it again. Try to break it: press twice, go back in the middle, cut the program's own connection (in the browser or the emulator, or with a wrong server address, never this computer's network), give it nothing and far too much.
   - Compare. Put the same screen of all versions and sizes side by side, the odd one first. Then look at one set whole, beside the design if there is one: list everything that doesn't match, except what the owner has already accepted.
   - For a change with nothing to see, run the command or the endpoint and read its real output.
   - Something is wrong: write it to `<feature>-out/look.md` in the round-1 format of `.claude/skills/lean/formats.md`, with the IDs `<feature>-LOOK-01` and so on, and the picture as evidence. That is a fix. Then look again.
4. **Slow checks.** Call `lean-runner` on the final commit: the environment checks first, then the config's slow checks with their minutes, with the log `work/<feature>/slow.log`. If the diff has no file they cover (docs, tests or settings only), skip them and write why.
   - "No end after <n> minutes": look in the log whether it still moved. If so, run it again once, with more minutes: it's no defect. If not, or if it doesn't end the second time either, stop and ask the owner. The same goes for a gate command.
   - Red: that is a fix. Then run the slow checks again, from the red one to the last.
5. **Nothing forgotten.** `backlog.md` is empty again, or the report names each item left in it. Read the feature's `status.md` again: the report names every `cause unknown`, every part not checked and every package that became L. If the project has a dependency audit and point 4 didn't run it, run it now: its answer changes with the day, not with your code. A hole it finds goes in the report, with the version that closes it. Installing that version is a download, and needs the owner's yes.
6. **Report** in 15 lines or less, in plain words and in this order. First, what you need from the owner: a yes, the choices to confirm, or something only they can do; or "nothing". Then what they can do now and how to see it (a command, a link or a picture), what you looked at, the commits and tests, and how to undo it. Last, what went wrong, the other choices people will see, what was spent (from `spending.md`), what is still open, and what was not checked or never ran for real. Questions that wait for another person come under the report, one line each: the question, what is built until then, and what a different answer would change. Write the line `7.6` before you send it. Then run `git fetch`. If main has commits that the branch doesn't hold, do what *Main has other commits* in `queue.md` says first. Then ask for the yes to push or merge, written down first (section 5 of `SKILL.md`).

**After the yes,** do only what it covers, and add a line to `status.md` when it is done. After a push, if the project has CI, wait for its result, with a time limit, and tell the owner how it ended. Red because of this change is a fix; then ask again. Red for another reason: say which, and what you would do.

**A change instead of the yes:** a fix goes into `<feature>-out`, opened again; more than a fix is one more package. Then do points 3 to 6 again for what it touches, with a new report. In a list, follow *A change in a finished feature* in `queue.md`.

## Review only

For `/lean review <base>..<head>`: only the outside review (point 2) of what the branch adds, from `git merge-base <base> <head>` to `<head>`, in `work/<a short name>/outside-review.md`. What the owner says it should do takes the place of the briefs. Have the verifier check each finding, show the confirmed ones, and fix nothing yet.
