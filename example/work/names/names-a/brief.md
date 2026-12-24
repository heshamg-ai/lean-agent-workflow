# names-a: Split a bill between named people
Tier: S · Base commit: 8b640975a0e4aa200cf71d0459c0a0b0b4561ea5 · Feature: names
Goal: `splitbill 30 --names Ana,Ben,Cy` prints one line per person (`Ana: 10.00`); shares add up to exactly the bill, in both forms.
Decisions: docs/decisions.md, the 2026-12-24 lines. Out of scope: tips, other currencies.
Checklist:
- [x] `30 --names Ana,Ben,Cy` prints name and share per line, in the order given; names are trimmed
- [x] Shares sum to exactly the bill in both forms, in whole cents (try 10/3, 0.01/3, 19.99/3, 1.15/2); leftover cents go one each to the first people
- [x] `30 3` still prints `Person 1: 10.00` and so on
- [x] Short message on stderr, nothing on stdout, no stack trace, exit 1, for: an empty name (`Ana,,Cy`), a repeated name (also after trimming), no people (`--names` with no value or `""`, count 0 or missing), a count that isn't a whole number of 1 or more, a bill that is missing, letters, negative, over 2 decimals or too large to be exact in cents, a count together with --names, unknown or extra arguments, a count too large to list
Touch map: src/cli.js, src/split.js (a new source file also goes in the package.json check script)
Tests: a unit test per split rule; tests that run the real CLI for both forms and each wrong input (output and exit code)
Docs: README.md: the --names form, leftover cents, wrong input. Carry-in: none
