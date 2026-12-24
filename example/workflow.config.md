# Workflow config

## Repos
splitbill

## Commands
Run them from the repo root.
- FORMAT: none
- FORMAT_CHECK: none
- TYPES: none
- LINT: npm run check (syntax only; add a new source file to this script)
- TEST_QUICK: npm test
- TEST_FULL: npm test
- E2E_AFFECTED: none
- E2E_ALL: none
- SLOW_CHECKS: none
- DOCS_GEN: none

## Quick check
The developer and the fixer, before every commit: LINT, TEST_QUICK.

## Gate
The runner, in order, stopping at the first failure: the environment checks (a failure means blocked), LINT, TEST_FULL.
Slow checks, once per feature: none.

## Look
How to see the finished feature the way a user gets it, before it is called done.
- Start it: node src/cli.js 30 3, then the feature's own cases, good and bad input
- Where: a terminal with the installed Node
- Pictures: none: read the real output and the exit code

## Risk files (tier L)
None: no sign-in, payments, permissions or data deletion.
RISK_CHECK: none

## Environment checks
- node --version

## Paths
- Feature docs: README.md
- Decision log: docs/decisions.md
- Never edit: none
