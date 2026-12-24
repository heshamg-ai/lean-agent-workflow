# Lean Agent Workflow: the rules for every session

This project uses the Lean Agent Workflow: .claude/workflow/workflow.md.
Commands, gate, risk files and environment checks: .claude/workflow.config.md. Decisions: the decision log named in that config. Working files: work/ (git-ignored).

## For everyone
- The design and the specs are the source of truth. A designed screen or control with no back end behind it is a gap to build, never something to delete or simplify away.
- Reuse existing code; don't duplicate logic. Follow the project's conventions.
- Fix every defect at the root, with a test that fails without the fix. Never weaken, skip or delete a test to make it pass.
- Docs change in the same commit as the behavior: the docs the brief lists, and the README only when setup, environment keys, jobs or commands change. Never edit generated docs.
- Never touch production or real development data. Tests use their own database.
- Never open, print, copy or stage secrets: env files, keys, tokens, passwords. Never merge, push, open a pull request or delete a branch without the owner's yes for exactly that; the workflow's agents never do it at all.
- If a permission is refused, stop and report what was refused and why it's needed. Never try the same action another way.
- Every wait has a time limit. Before you report, stop every background command you started, and only those.
- If the environment is broken (a database is down, a service is unreachable), stop and report it as a blocker. Don't work around it.

## Reading
- Search first, then read only the lines you need. Don't re-read a file to check an edit.
- Never read generated files, lockfiles or build output. For logs, use grep or tail only.

## When you run as one of the workflow's agents
- No narration between tool calls. End with exactly the result your role asks for.
