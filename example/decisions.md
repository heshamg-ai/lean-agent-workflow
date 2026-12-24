# Decisions

What the owner decided, newest last. One line each: date, the decision, and why if it isn't obvious. An agent's own choice is marked *provisional* until the owner confirms it.

| Date | Decision | By |
|---|---|---|
| 2026-12-24 | Shares add up to exactly the bill, in both forms. Wrong input prints a short message and exits with code 1. Tips and other currencies are out of scope. | Owner |
| 2026-12-24 | *Provisional:* leftover cents go one each to the first people in the list (10 for 3 is 3.34, 3.33, 3.33). | Lead |
| 2026-12-24 | *Provisional:* names are trimmed; the same name is compared exactly, so `Ana` and `ana` are two people. Output is `Ana: 10.00`, like the old form. | Lead |
| 2026-12-24 | *Provisional:* the bill is plain digits with at most 2 decimals, 0 or more; other forms (`-5`, `1e2`, `10.005`) are wrong input. A people count together with `--names` is wrong input too. | Lead |
| 2026-12-24 | *Provisional:* a people count over 1000000 is wrong input, because the list would be too long to print. | Lead |
| 2026-12-24 | *Provisional:* a name with no visible character (only spaces, zero-width characters and the like) counts as empty, so it is wrong input. Such characters inside a name are kept, because some names need joiners. | Lead |
| 2026-12-24 | *Provisional:* a line break or another control character inside a name is wrong input, because the output is one line per person. | Lead |
| 2026-12-24 | *Provisional:* a bill over 90071992547409.91 is wrong input, because larger amounts can't be counted exactly in cents. | Lead |
