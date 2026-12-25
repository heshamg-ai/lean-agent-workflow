# A real run, small enough to read

This is one real session on a tiny command-line program that splits a bill. The agents wrote these files, and nothing in them was changed afterwards. The whole run took 7 minutes. The program itself and the test logs are left out. In the project, `decisions.md` was in `docs/`, and the config in `.claude/`.

## The task

The task as it was typed (today, `/lean` and the same words):

```text
My task:
Add names: `splitbill 30 --names Ana,Ben,Cy` prints one line for each person, with the name and the
share. The shares must add up to exactly the bill. The old form (`splitbill 30 3`) stays as it is, except
that its shares must add up exactly too. Wrong input (an empty name, the same name twice, no people,
letters for the bill) must print a short message and exit with code 1.
Out of scope: tips, other currencies.
```

## What it wrote on the way

| File | Who | What |
|---|---|---|
| [workflow.config.md](workflow.config.md) | set up before | this project's commands and checks |
| [work/names/plan.md](work/names/plan.md) | lead | the packages |
| [names-a/brief.md](work/names/names-a/brief.md) | lead | the brief, with its checklist |
| [names-a/handoff.md](work/names/names-a/handoff.md) | developer | where the work stands |
| [names-a/R1.md](work/names/names-a/R1.md) | reviewer | round 1: a line break inside a name was accepted |
| [names-a/R1-response.md](work/names/names-a/R1-response.md) | fixer | what it fixed, and what it left |
| [names-a/R2.md](work/names/names-a/R2.md) | verifier | the fix is real |
| [outside-review.md](work/names/outside-review.md) | reviewer, then verifier | the whole feature with fresh eyes: 2 low defects; the verifier confirmed one, and half of the other |
| [names-out/](work/names/names-out/brief.md) | lead, fixer, then verifier | the last package, which fixes those two |
| [work/names/status.md](work/names/status.md), [names-a/status.md](work/names/names-a/status.md) | lead | each finished step |
| [decisions.md](decisions.md) | lead | the owner's decisions, and the lead's own, marked *provisional* |

A few things differ from the text of today. A low like the one in `names-a` would now wait for `names-out/`, with its fix and its check. `names-out/response.md` would be called `fix-1-response.md`. The *Checked* table now has a column for the severity. `work/names/status.md` would go on to 7.6, each line with its commit, and the last question below would first stand there. And only the choices the owner must confirm are marked *provisional* now, not every choice of the lead. The report would now begin with them.

## The report

> `splitbill 30 --names Ana,Ben,Cy` now prints one line per person, and the shares add up to exactly the bill in both forms. It's committed on `feature/names` (7 commits, `8b64097` to `e047ccf`); nothing is merged or pushed.
>
> - **Wrong input:** each case you listed prints one short message and exits with code 1, in the old form too.
> - **Checks:** all 60 tests pass. I also ran the real command with good and bad input and read the output and exit codes.
> - **Reviews:** they found three low-severity defects (a line break in a name, an invisible name, and two rules missing from the decision log). All are fixed and verified.
> - **Docs:** the README covers the new form, leftover cents and the input rules.
>
> **My choices for you to confirm** (marked provisional in `docs/decisions.md`, all easy to change):
> - Leftover cents go to the first people in the list: 10 for 3 is 3.34, 3.33, 3.33.
> - Spaces around names are ignored. `Ana` and `ana` are two people, and so are two spellings of `José` that look the same but are encoded differently.
> - The bill is plain digits with at most 2 decimals. `10.005`, `1e2` and negative amounts are now wrong input in the old form too.
> - A people count together with `--names` is wrong input.
> - The limits are 1,000,000 people and a bill of 90071992547409.91.
> - Names with line breaks or control characters are rejected, and a name with no visible character counts as empty.
>
> **Left as is:** `--names=Ana,Ben` and a list that starts with a hyphen get "Unknown option" with a usage hint.
>
> May I merge `feature/names` into `main` locally? After a yes I'll do only that merge, with no push and the branch kept.
