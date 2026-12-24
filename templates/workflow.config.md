# Workflow config
Status: not filled in

## Repos
<the repos, in a fixed order, for example: api, web. With one repo, just its name. Base commits and heads always list one commit per repo, in this order.>

## Commands
Run them from the folder Claude Code is started in, in bash (on Windows, Git Bash): the agents have only the Bash tool. With several repos, name the folder in each one: `(cd api && npm test)`. Write "none" if the project has no such step.
Each command but the slow checks must finish within 10 minutes, the longest timeout an agent can set (the default is 2 minutes). Split a longer suite into parts (TEST_FULL_1, TEST_FULL_2 …), or raise the limit with BASH_MAX_TIMEOUT_MS in .claude/settings.json.
- FORMAT: <format the changed files>
- FORMAT_CHECK: <check the format without changing files>
- TYPES: <type check>
- LINT: <lint the changed files>
- TEST_QUICK: <tests for the changed area; about 4 minutes or less>
- TEST_FULL: <the full unit and integration suite>
- E2E_AFFECTED: <end-to-end tests for the changed screens, or "none">
- E2E_ALL: <every end-to-end test, or "none">
- SLOW_CHECKS: <anything else too slow for every package: mutation tests, other platforms, a dependency audit; or "none". For one that needs more than 10 minutes, say how to run it in the background, how to see that it ended, and its time limit>
- DOCS_GEN: <the command that regenerates generated docs, or "none">

## Quick check
The developer and the fixer, before every commit: FORMAT, LINT, TYPES, TEST_QUICK.

## Gate
The runner, in order, stopping at the first failure: the environment checks (a failure means blocked), FORMAT_CHECK, TYPES, LINT, TEST_FULL, E2E_AFFECTED.
Slow checks, once per feature, on its last commit: E2E_ALL, then SLOW_CHECKS. They cover: <the source folders they test>. A diff with no file in those folders skips them.

## Look
How to see the finished feature the way a user gets it, before it is called done.
- Start it: <the command or the build, a release build if there is one>
- Where: <the platforms, versions and screen sizes you support; name the oldest one too>
- Pictures: <how to take a screenshot, and the folder under work/ they go in; or "none: read the real output of the command or the endpoint">

## Risk files (tier L)
- <sign-in and session code>
- <payments, billing, refunds, webhooks>
- <permission and policy code>
- <code that deletes data or migrates live data>
Content rule: an added or removed code line (not a comment) that matches <this project's permission checks, for example authorize(, can(, @PreAuthorize, hasPermission> makes the package L.
RISK_CHECK (the lead puts the base commit for BASE; with several repos, one line each, with `git -C <repo>`): git diff --no-ext-diff --name-only BASE HEAD -- <the risk files as git pathspecs, for example 'src/auth/' '*Policy.php'> ; git diff --no-ext-diff --no-color -U0 BASE HEAD -- <the source folders> | grep -E '^[+-]' | grep -vE '^(\+\+\+|---) ' | grep -iE '<the permission-check pattern>'

## Environment checks
Commands that exit 0 when the environment is fine. When one fails, the package is blocked, not red.
- <the database answers, for example pg_isready -h 127.0.0.1>
- <services the tests need>

## Paths
- Feature docs: <for example docs/features/>
- Decision log: <for example docs/decisions.md>
- Never edit: <generated docs, vendored code, reference-only folders>
