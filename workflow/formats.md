# Review and response formats

**Finding kinds:** `defect` (must be fixed), `preference` (never blocks), `blocker` (the environment stopped the review; never a defect, never a round).

**Round 1** (an example):

```text
2 defects: 0 critical, 1 high, 1 medium, 0 low

| ID | Sev | Kind | Where | Problem | Evidence | Repro | Fix hint |
|---|---|---|---|---|---|---|---|
| export-a-R1-01 | high | defect | api/orders/export.ts:58 | A customer can export another customer's orders by changing the ID | [V] called the endpoint with another ID: 200 and the data | npm test -- export.access | Check ownership before the query |
| export-a-R1-02 | medium | defect | web/ExportButton.tsx | No error state when the export fails | [V] a stubbed 500 leaves the button spinning | npx playwright test export.spec.ts | Show the designed error state |
| export-a-R1-03 | low | preference | api/orders/export.ts | The name differs from the module's other handlers | [V] read the module | - | Rename it to exportOrders |
```

- The first line counts blocking defects by severity; preferences never count.
- Evidence is [V] (ran it or read it) or [S] (suspected), plus one line. A repro is one command, or `-`.

**Round 2 and later:** first a "Previous" table (ID | Status | Note, where the status is fixed, not fixed, dispute accepted or dispute rejected), then the new findings with a Delta column: `in` (in a file the fix changed) or `out`. The result lines the agent returns list only open findings: the new ones, and the old ones not fixed or with a rejected dispute, under their original IDs.

**Outside review:** the same first line and table as round 1, with the IDs `<feature>-OUT-01`, `<feature>-OUT-02` and so on. The verifier then adds, in the same file:

```text
Checked

| ID | Verdict | Evidence |
|---|---|---|
| export-OUT-01 | confirmed | [V] the repro prints another customer's order |
| export-OUT-02 | refuted | [V] the caller at web/orders.ts:41 already checks it |
```

**`backlog.md`:** two lists, *Open* and *To confirm*, one line per item, with the review it comes from:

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
export-a-R1-01 | fixed a1b2c3d | test export.access "rejects another customer's ID"
export-a-R1-02 | fixed e4f5a6b | test export.spec.ts "shows the error state"
export-a-R1-03 | declined | preference: the module's names follow the API's verbs
```

For a repeat ID, add why the earlier fix didn't hold:

```text
export-a-R1-02 | fixed 9c8d7e6 | test export.spec.ts "error state on small screens" | the earlier fix missed the small-screen layout
```
