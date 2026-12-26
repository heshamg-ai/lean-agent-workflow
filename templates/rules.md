# Lean Agent Workflow: the rules for every session

This project uses the Lean Agent Workflow: .claude/skills/lean/SKILL.md. The owner starts it by typing `/lean`.
Commands, gate, risk files and environment checks: .claude/workflow.config.md. Decisions: the decision log named in that config. Working files: work/ (git-ignored).

- The design and the specs are the source of truth. A designed screen or control with no back end behind it is a gap to build, never something to delete or simplify away.
- Fix every defect at the root, with a test that fails without the fix. Never weaken, skip or delete a test to make it pass. Words in a comment or a document need no test, but check each new sentence against the code. Words that the program shows or reads are code.
- A test that fails and then passes by itself has a cause: the product, the test or the machine. So has a fault seen only once. First compare the bad run with a good one (the log, the picture, the state of the machine), then repeat it alone, for 10 minutes at most. Never hide it behind a retry, a skip or a longer wait. Not found? Write `cause unknown` in your result, with its message and what to look at next time, and go on.
- A fix made without the workflow still gets the config's *Quick check* before its commit, and one review before the owner's yes to push: `/code-review medium --max-findings all`.
- Docs change in the same commit as the behavior: the docs the brief lists, and the README only when setup, environment keys, jobs or commands change. Never edit generated docs.
- Never touch production or real development data. Tests use their own database.
- Never make a paid call that your brief or the owner doesn't allow, and never go over its limit. Whoever makes a paid run (a test that calls the service is one) writes a line in `work/<feature>/spending.md`: before the run the most it can cost, after it the real cost. The total is all of those lines; a run without a real cost counts at its most. You can't work out the most? Make the run smaller (one call, a limit on the output) and measure that. If the total could pass the limit, don't run it: list it under blockers.
- Never download or install a program, a new dependency or another version of one without the owner's yes: list it under blockers, with its name, source and size.
- Never open, print, copy or stage secrets: env files, keys, tokens, passwords. Never merge, push, open a pull request or delete a branch without the owner's yes for exactly that; the workflow's agents never do it at all. Never throw away uncommitted changes you didn't make (`git checkout -- <file>`, `git restore`, `git reset --hard`, `git clean`, `git stash drop`) without the owner's yes: report them.
- A refused permission is an answer, from a permission check or from the owner. Never try the same action another way: not with another command, a script, another tool or another agent. If the work can go on without it (a clean-up, a scratch file), go on, and name it in your result. If not, stop, and report what was refused and why it's needed.
- Every wait has a time limit. A command that moves to the background isn't finished: wait for its end and read its exit code. Before you report, stop every background command, server and emulator you started, and only those.
- If the environment is broken (a database is down, a service is unreachable), stop and report it as a blocker. Don't work around it.
- Never read generated files, lockfiles or build output. For logs, use grep or tail only.
- A pipe into `tail` or `grep` hides a red check: the exit code is then theirs. Write `<check> > work/check.log 2>&1 && <check> >> work/check.log 2>&1; echo "exit $?"; tail -40 work/check.log`, and commit in the next call, after you have read "exit 0".
