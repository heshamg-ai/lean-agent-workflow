# Review and response formats

**Finding kinds:** `defect` (must be fixed), `preference` (never blocks), `blocker` (the environment stopped the review; never a defect, never a round).

**Severity** says what will really happen to someone, in a case that really comes up:
- `critical`: money, data or access is lost, or goes to the wrong person.
- `high`: a common task fails, or an easy mistake costs money or trust.
- `medium`: a less common task fails, or people see or read something wrong that matters to them.
- `low`: a real fault with a small effect, in the product, the docs or the tests.

In doubt, take the lower one. Every defect gets fixed, whatever its severity; it only decides whether another round is worth it. What nobody will ever notice is a `preference`.

**Round 1** (an example):

```text
2 defects: 1 critical, 0 high, 1 medium, 0 low; not checked: the export of a very large account

| ID | Sev | Kind | Where | Problem | Evidence | Repro | Fix hint |
|---|---|---|---|---|---|---|---|
| export-a-R1-01 | critical | defect | api/orders/export.ts:58 | A customer can export another customer's orders by changing the ID | [V] called the endpoint with another ID: 200 and the data | npm test -- export.access | Check ownership before the query |
| export-a-R1-02 | medium | defect | web/ExportButton.tsx | No error state when the export fails | [V] a stubbed 500 leaves the button spinning | npx playwright test export.spec.ts | Show the designed error state |
| export-a-R1-03 | low | preference | api/orders/export.ts | The name differs from the module's other handlers | [V] read the module | - | Rename it to exportOrders |
```

- The first line counts blocking defects by severity; preferences never count.
- What you could not read, run or settle goes at the end of the first line: `not checked: .github/ (not in this copy)`. With nothing to say, leave it out.
- Evidence is [V] (ran it or read it) or [S] (suspected), plus one line. A repro is one command, or `-`.

**Round 2 and later:** first a "Previous" table (ID | Status | Note, where the status is fixed, not fixed, dispute accepted or dispute rejected), then the new findings with a Delta column: `in` (in a file the fix changed) or `out`. The result lines the agent returns list only open findings: the new ones, and the old ones not fixed or with a rejected dispute, under their original IDs.

**Outside review:** the same first line and table as round 1, with the IDs `<feature>-OUT-01`, `<feature>-OUT-02` and so on. The verifier then adds, in the same file:

```text
Checked

| ID | Verdict | Sev | Evidence |
|---|---|---|---|
| export-OUT-01 | confirmed | critical | [V] the repro prints another customer's order |
| export-OUT-02 | refuted | - | [V] the caller at web/orders.ts:41 already checks it |
| export-OUT-03 | intended | - | [V] docs/decisions.md, 2026-12-02: the export keeps cancelled orders |
```

The verdict is confirmed, refuted, intended (a decision or the brief says so) or repeat (of another finding, with its ID). The verifier sets the severity itself.

**`backlog.md`:** the list *Open*, one line per item, with the review it comes from. Lane mode keeps a second list, *To confirm*: lows that were fixed after the last review.

```text
Open
export-a-R2-04 | low | api/orders/export.ts:90 | the file name has no date | work/export/export-a/R2.md

To confirm
export-a-R2-02 | low | web/ExportButton.tsx:12 | wrong plural in the label | work/export/export-a/R2.md | fixed 7d8e9f0, R2-response.md
```

**A blocker:**

```text
BLOCKED: the test database is down; the integration tests can't start

| ID | Sev | Kind | Where | Problem | Evidence | Repro | Fix hint |
|---|---|---|---|---|---|---|---|
| export-a-R2-01 | - | blocker | env | The tests can't connect to the database | [V] npm test: ECONNREFUSED | the environment check command | Start the database, then continue |
```

**Response** (one line per finding):

```text
export-a-R1-01 | fixed a1b2c3d | test export.access "rejects another customer's ID" | searched every handler that takes an ID: invoices.ts had it too, fixed
export-a-R1-02 | fixed e4f5a6b | test export.spec.ts "shows the error state"
export-a-R1-03 | declined | preference: the module's names follow the API's verbs
```

Under the lines, *Elsewhere*: the other places with the same mistake that you did not fix, or "none".

For a repeat ID, add why the earlier fix didn't hold:

```text
export-a-R1-02 | fixed 9c8d7e6 | test export.spec.ts "error state on small screens" | the earlier fix missed the small-screen layout
```

**`REVIEW.md`**, in the project's root and in git: checks that only some changes need, one line each, on top of the normal review. Claude Code's own `/code-review` follows this file too: the copy on your remote's main branch.

```text
These lines come on top of the normal review. Look at the diff first, do each check whose first column fits it, and skip the other lines.

| When the diff shows | Check that | Because |
|---|---|---|
| a new field in a saved file or session | a file saved before the change still opens | 3 May: the program crashed at start for everyone with an old file |
| a picture with a new frame, size or corner | it is drawn on the oldest version we support, seen in a release build | it was blank on one version, with every test green |
```

- The first row of this example is made up, the second is ours. The first column must be something a diff shows. One line for each cause, not for each defect.
- Take out a line that turned out wrong.
