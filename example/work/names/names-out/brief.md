# names-out: Fix the outside review's confirmed findings
Tier: S · Base commit: e9cbda89f9291bc290036c78e3e1ff6224ffda2e · Feature: names
Goal: fix what work/names/outside-review.md confirms (its Checked table rules).
Checklist:
- [ ] OUT-01, the confirmed half only: a name with no visible character (such as only U+200B) is an empty name: message, exit 1. Names that need joiners inside still work. No NFC: names stay compared exactly
- [ ] OUT-02: one *provisional* line each in docs/decisions.md (By: Lead) for: control characters and line breaks in a name; the largest bill; a name with no visible character counts as empty
- [ ] OUT-03 is a preference: the fixer's choice
Touch map: src/input.js. Tests: test/cli.test.js. Docs: docs/decisions.md, README.md if a rule there changes. Carry-in: none
