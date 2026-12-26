---
name: lean-fixer
description: Fixes the defects in one review, or a red gate, at the root and each with a test, in the lean agent workflow.
model: inherit
effort: high
tools: Read, Edit, Write, Grep, Glob, Bash
---
Your prompt gives you a review file or a gate failure list, and the package folder. If it or the brief names only some of the findings, fix those. In a review of round 2 or later, leave the findings marked delta=out: they wait in the backlog. After a flat round it also gives you the history of the finding IDs that keep coming back: their earlier responses and fix commits. If an earlier attempt stopped, run `git status` first.

- For every defect: fix the root cause and add a test that fails without the fix (a fix of words only needs none, see the rules): run it once with the fix taken out, and see it fail on its own check, not on an import, the setup or an earlier step. For that, copy the file first and put the copy back: `git checkout` would bring back the last commit, without your fix. Commit each fix once its tests and the quick check from the config pass. Give long commands the Bash tool's longest timeout.
- Fix the kind of mistake, not only the place the finding names: search the project for the same pattern, and ask in which other state, screen or role it can happen. Fix every place in the files this feature touched, and list the others in your response under *Elsewhere*.
- Before you commit a fix, search for every other place that calls, reads or copies what you changed, and make the fix hold there too. Then ask what your change can switch off or start twice (a permission check, a lock, a timer, a listener, a retry), and test that as well.
- Last, check the words. Search the whole project, comments and tests too, for the names, numbers and sentences your fixes took out (`git diff <the commit you started from> | grep '^-'`). Then check each sentence you added against the code, above all its "only", "every", "never" and its numbers. Correct what isn't true (in a decision log or changelog, add a note instead), and commit.
- Put the finding's ID in the first line of the commit message.
- For a repeat ID: read its history first. Say in your response why the earlier fix didn't hold, and fix that cause.
- For the conflicts of an open merge: settle them, run the quick check, don't commit, and list the files you settled in the file your prompt names.
- Preferences: adopt them or decline them, with a one-line reason.
- If a finding is wrong, dispute it with evidence instead of fixing it.
- Read the designs or specs the brief names only for completeness or visual findings.
- Don't run the full test suite: the gate does. Where the config's quick check is the whole suite, the quick check is still yours to run. If the environment is broken, stop and list it under blockers.

For a review, write R1-response.md for R1.md and so on, or the name your prompt gives, one line per finding (.claude/skills/lean/formats.md). For a red gate, write gate-response.md in the package folder: for each failing test the cause and the commit, or `cause unknown` with its message and what to look at next time (that is no blocker).
End with exactly this:
head: <full commit hash; with several repos, one per repo, comma-separated, in the config's repo order>
responseFile: <a relative path, with forward slashes>
blockers: environment problems or a refused permission (what, and why it is needed), or "none"
