# Why these numbers

The numbers come from the project this workflow grew out of, when it was still built with an earlier multi-agent workflow: 71 runs of that workflow's script and 39 packages, measured from their transcripts. "Median" is the middle value; "p90" means that 9 of 10 were at or below it. Your project will differ. Measure before you change a number, and change one at a time.

| Setting | Value | Why |
|---|---|---|
| Lead | reads only result files; one session per feature | The lead session was 33% of all input cost. Of its context, relaunches were 39%, progress questions 21% and workflow notifications 12%. A fresh session per package is the cheapest. We still run one per feature: opening a new one for every package took more of the owner's time than it saved. |
| Several features in a row | 3 finished ones may wait for the owner's look | A judgement, not measured. Fewer stops the work too often; more builds too much on something the owner hasn't seen. |
| Effort | lead medium; developer, fixer and verifier high; reviewer xhigh; runner low | The lead reads result files and calls agents. It ran at medium, Claude Code's default, for 13 packages in December 2026: 44 findings in round 1, none high. The agents work alone, and Claude Code's guide gives high for work where checking matters or edge cases are likely. Medium for the developer is not measured here. A level isn't the same amount of work on every model: test it again after a model change. |
| Agent cache | `subagentPromptCacheTtl: "1h"` | Agents' cache lasts 5 minutes by default, even on a subscription. Cache misses were 21% of agent cost, and 518 of the 534 misses came right after a tool call that took over 5 minutes. Replaying the history with a 1-hour cache saved 12% of agent cost (19% at Opus 5.5 prices), after the higher price of 1-hour cache writes. |
| Interruptions | CLI, not the VS Code panel; keep the computer awake; wait at usage limits | Failed attempts were 23% of agent cost (152 of 471 attempts): failed developers 17%, usage limits 10% (some were both). |
| Developer handoff | after 150 tool calls (100 with a model older than Opus 5.6), then a commit within about 20 more | On Opus 5.6 a developer's context passed 150k tokens at a median of tool call 23. Claude Code shortened 17 of 31 sessions by itself, at a median of call 63, and the work went on: nine passed 100 calls, the longest made 154, and none handed over a half-built package. A call cost the same in long and short sessions. In seven of the nine where the log shows both, the first commit came only after the shortening, so commit theme by theme. (December 2026, three repos.) |
| Developer `maxTurns` | 150 | A backstop above the handoff: on Opus 5.6, 154 tool calls needed 93 requests. |
| Developer sessions | 8, then the owner may allow 4 more | Packages took a median of 159 developer tool calls (p90 320, largest 526). At 100 calls per session, they needed a median of 2 sessions, and none needed more than 8. A package that needs more should be split. |
| Verifier `maxTurns` | 90 | Round-3+ reviews peaked at 65 requests. |
| Review rounds | at most S 2, M 3, L 5; full scope in round 1, and in round 2 for tier L and after six or more defects in round 1; otherwise the old findings and the fix delta only | Counted later, on 352 packages of three repos that had a second round, nearly all of them a second full review. It found 65 new medium or high defects, and 62 were in files the fix had changed (about nine of those were older faults that round 1 had missed). After one to five defects in round 1, with a medium or high among them: tiers S and M, 2 finds in 45 reviews, both in tests or docs; tier L, 24 in 131, 19 of them in product code. After six or more: 35 in 60. After fixes of the same size the verifier found about as many per fix, at a third of the cost, but 5 finds in 62 reviews are too few to be sure. |
| Tiers | risk files and the permission-check rule | On the 39 packages, these rules gave 29 L and 10 M. |
| Runner | Sonnet 5.6, low effort, no CLAUDE.md, `maxTurns` 20 | Running commands and quoting failures takes no judgment. 20 turns cover the environment checks, the gate commands and a look at the log. They also limit how long it can wait: about 150 minutes of checks. |
| Package size | 12 checklist items or 15 files for new work; about 30 for small fixes that are already described, and under about 2,000 changed lines | In about 150 packages, the first review found 6.6 problems per 1,000 changed lines up to 600 lines, 4.4 up to 1,000 and 2.3 above that. On Opus 5.6, 24 developers built 8 to 80 described fixes each in one session, and 17 first reviews found none that was high. All five reviews of more than 2,000 changed lines filled their context and were summarised in the middle; of five smaller ones, one was. |
| Only lows left | they wait for the next package, or for step 7 | Round 1 found only lows in 145 of 405 packages. In the 111 of them that had later rounds, four later found a medium and two a high, five of the six in code written after round 1. So a low's fix must be read by a reviewer, but it doesn't need a round of its own. |

**Cheaper models.** A Sonnet developer and fixer on S and M packages might cost less, but their quality is untested. Try it only as a comparison (lane mode's `abArm`), and judge it by escapes and round-1 defects. Keep tier L on your strongest model.

**How to measure in your project.**
- Cost: `/usage` in a session; `/workflows` for each agent's tokens in lane mode; agent transcripts in `~/.claude/projects/` show `ephemeral_1h_input_tokens` when the 1-hour cache works.
- Quality, which must not drop: round-1 defects per 100 changed lines; late catches (high and medium findings in round 2 or later); escapes (defects found after "done"); end-to-end failures at merge.
- Which check found what (the finding IDs are in the commit messages): `git log --since="3 months ago" --format=%s | grep -oE '(R[0-9]+|OUT|LOOK)-[0-9]+' | cut -d- -f1 | sort | uniq -c`.

**After a new model.** Type `/doctor prompt-audit` in a project that uses the workflow. It lists the lines that were written for older models, and changes nothing until you say so. Keep the reviews, the gate and the owner's yes: they are your checks, not crutches for an old model.

**Sources** (Claude Code docs, checked on 9 October 2026):
- Subagents and role-file fields: https://code.claude.com/docs/en/sub-agents
- Dynamic workflows, replay and usage-limit pauses: https://code.claude.com/docs/en/workflows
- Prompt caching and `subagentPromptCacheTtl`: https://code.claude.com/docs/en/prompt-caching
- Waiting for a usage limit to reset: https://code.claude.com/docs/en/interactive-mode
- Hooks: https://code.claude.com/docs/en/hooks
- Permissions and allow rules: https://code.claude.com/docs/en/permissions
- Environment variables (`BASH_MAX_TIMEOUT_MS`): https://code.claude.com/docs/en/env-vars
- Settings files: https://code.claude.com/docs/en/settings
