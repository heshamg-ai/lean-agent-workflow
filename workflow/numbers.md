# Why these numbers

The numbers come from the project this workflow grew out of, when it was still built with an earlier multi-agent workflow: 71 runs of that workflow's script and 39 packages, measured from their transcripts. "Median" is the middle value; "p90" means that 9 of 10 were at or below it. Your project will differ. Measure before you change a number, and change one at a time.

| Setting | Value | Why |
|---|---|---|
| Lead | reads only result files; one session per feature | The lead session was 33% of all input cost. Of its context, relaunches were 39%, progress questions 21% and workflow notifications 12%. A fresh session per package is the cheapest. We still run one per feature: opening a new one for every package took more of the owner's time than it saved. |
| Agent cache | `subagentPromptCacheTtl: "1h"` | Agents' cache lasts 5 minutes by default, even on a subscription. Cache misses were 21% of agent cost, and 518 of the 534 misses came right after a tool call that took over 5 minutes. Replaying the history with a 1-hour cache saved 12% of agent cost (19% at Opus 5.5 prices), after the higher price of 1-hour cache writes. |
| Interruptions | CLI, not the VS Code panel; keep the computer awake; wait at usage limits | Failed attempts were 23% of agent cost (152 of 471 attempts): failed developers 17%, usage limits 10% (some were both). |
| Developer handoff | after 100 tool calls, then a commit within about 20 more | Every request re-sends the whole context. A developer passed 150k tokens at a median of tool call 38, and reached 197k at call 60, 271k at 100 and 354k at 145; 82% of its reads happened above 200k. A fresh developer made its first edit at a median of call 60 (p25 34, p75 79), so a shorter limit would often stop it before its first commit. A developer that continued after a crash re-read for a median of 34 calls (p25 20). |
| Developer `maxTurns` | 150 | A backstop above the handoff: at 0.95 requests per tool call, it's about 158 tool calls. |
| Developer sessions | 8, then the owner may allow 4 more | Packages took a median of 159 developer tool calls (p90 320, largest 526). At 100 calls per session, they needed a median of 2 sessions, and none needed more than 8. A package that needs more should be split. |
| Verifier `maxTurns` | 90 | Round-3+ reviews peaked at 65 requests. |
| Review rounds | at most S 2, M 3, L 5; full scope in rounds 1 and 2; from round 3, the fix delta only | Round-2+ reviews were 10% of agent cost, and most late catches (high and medium findings in round 2 or later) were in L work. |
| Tiers | risk files and the permission-check rule | On the 39 packages, these rules gave 29 L and 10 M. |
| Runner | Sonnet 5.6, low effort, no CLAUDE.md, `maxTurns` 20 | Running commands and quoting failures takes no judgment. 20 turns cover the environment checks, the gate commands and a look at the log. |
| Package size | split at about 12 checklist items or 15 files | A rule of thumb, not measured: small enough for one review, and big enough to pay each package's fixed cost. |

**Expected saving.** These figures belong to that project and to lane mode. In session mode with one session per feature, don't count on the lead's share. On that project, all the changes together were estimated to cut input cost by about 28–38% at Opus 5.5 prices (32–41% when a cache read counts as 0.1 of an input token). The biggest parts: the smaller lead, about 11–20%; the 1-hour agent cache, about 8–13%; usage-limit pauses, about 3–5%; developer handoffs, about 1–7%; rounds 3+ that only verify, about 2–3%. None of it is measured in a live run yet.

**Cheaper models.** A Sonnet developer and fixer on S and M packages might cost less, but their quality is untested. Try it only as a comparison (lane mode's `abArm`), and judge it by escapes and round-1 defects. Keep tier L on your strongest model.

**How to measure in your project.**
- Cost: `/usage` in a session; `/workflows` for each agent's tokens in lane mode; agent transcripts in `~/.claude/projects/` show `ephemeral_1h_input_tokens` when the 1-hour cache works.
- Quality, which must not drop: round-1 defects per 100 changed lines; late catches (high and medium findings in round 2 or later); escapes (defects found after "done"); end-to-end failures at merge.

**Sources** (Claude Code docs, checked on 9 October 2026):
- Subagents and role-file fields: https://code.claude.com/docs/en/sub-agents
- Dynamic workflows, replay and usage-limit pauses: https://code.claude.com/docs/en/workflows
- Prompt caching and `subagentPromptCacheTtl`: https://code.claude.com/docs/en/prompt-caching
- Waiting for a usage limit to reset: https://code.claude.com/docs/en/interactive-mode
- Hooks: https://code.claude.com/docs/en/hooks
- Permissions and allow rules: https://code.claude.com/docs/en/permissions
- Environment variables (`BASH_MAX_TIMEOUT_MS`): https://code.claude.com/docs/en/env-vars
- Settings files: https://code.claude.com/docs/en/settings
