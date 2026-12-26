# Lane mode (optional)

Read this only when the owner asks for lane mode.

> **Status: experimental.** The lane script passes its tests with stand-in agents, but it has never done a live run. Five of its helper scripts are described here and not written yet (the last row of the table in section 4). Session mode, in `SKILL.md`, is the one we use.

`bash setup.sh <workspace root> --lane` copies the files that exist: `.claude/workflows/lane.js` and the `wf/` folder.

In session mode (`SKILL.md`), the lead session calls every agent itself. In lane mode, a saved Claude Code workflow script runs steps 2 to 6 of that loop for a list of packages, called a **lane**, while nobody watches. The lead only writes the briefs. Two things differ: when a review has only lows, a fixer fixes them at once and the next round 1 confirms them; and a developer hands off after `handoffCalls` tool calls, 100 unless you change it.

- **What it adds:** the lead's context stays small, because agent results stay in script variables. A run pauses at a usage limit and continues by itself, and a stopped run can be relaunched without redoing finished agents.
- **What it costs:** setup (section 4: some scripts are here, and you write the rest), and strict rules for the session that runs the lane.
- **Use it when** you queue several packages to run unattended and you're ready to write and test the scripts. Otherwise, stay with session mode.

## 1. Requirements

- The standalone Claude Code CLI, version 2.1.354 or later (the models in `models.conf` need it; the lane script was checked on 2.1.294), signed in with a claude.ai subscription, which the usage-limit pause needs. Run it in a terminal; VS Code's integrated terminal is fine. Don't run lanes in the VS Code chat panel: a usage-limit pause was never seen working there.
- Dynamic workflows on. On the Pro plan, turn on Dynamic workflows in `/config`, or set `"enableWorkflows": true` in `~/.claude/settings.json`.
- A **workspace root**: the folder you start lane sessions and `wf` commands in. It holds the repo (or repos), `lanes/` (one git worktree per lane, of each repo the lane changes), `wf/`, `work/` and `.claude/`. The workspace root is a small repo of its own that ignores the repos and `lanes/` (`setup.md`, *Several repos in one folder*). Keep `lanes/` outside the repos, so tools that don't read `.gitignore` (some test runners and linters) never scan the lanes.
- The project set up (`setup.md`) in the workspace root. If it is already set up inside its own repo, run the setup once more here; lanes use this one.
- **Before your first lane:** use session mode for a few packages first. Then write the five scripts in section 4, run `wf doctor`, and run one small lane (an S package) while you watch it.
- bash and `jq` (macOS's bash 3.2 works). On Windows, run the `wf` scripts in Git Bash, or use WSL for everything.
- `BASH_MAX_TIMEOUT_MS` above your longest `wf gate --full` run, in the `env` block of `.claude/settings.json` (for example `"3600000"` for an hour). The runner runs each `wf gate` in one Bash call. Since 2.1.318, a command of an agent in the background can move to the background after 3 minutes; the runner then waits for its end.
- Allow rules for everything the agents run (the gate's commands, `git add`, `git commit`, `wf gate`, `wf state`, `wf lane note`, `wf lane sync`), so an unattended run doesn't wait on a prompt. Never allow `wf *`, and add `ask` rules for `Bash(wf lane merge *)` and `Bash(wf lane push *)`: the rules for `git merge` and `git push` don't see inside a script. In auto mode, Claude Code leaves out broad allow rules for run commands such as `npm run *`, and its second model decides on those.
- At most 2 lanes at a time per account: they share its usage limits.

## 2. How a lane runs

1. A lead session writes the plan and the briefs (`SKILL.md`, step 1, without the branch rule: each lane gets its own branch), and the owner OKs them.
2. In a terminal at the workspace root:
   - once per lane: `wf lane setup <n>`, which creates the lane's branch and worktree;
   - before every launch: `wf doctor`;
   - then `wf lane args <n> <packages…>`, which writes `work/lane-<n>/args.json` and prints the command line and the launch request.
3. Start a fresh lane session at the workspace root with that command line:
   - macOS: `caffeinate -dimsu claude --permission-mode auto --allowedTools Workflow Read "Bash(cat:*)" "Bash(ls:*)"`
   - Linux: `systemd-inhibit --what=idle:sleep --why="lane run" claude --permission-mode auto --allowedTools Workflow Read "Bash(cat:*)" "Bash(ls:*)"`
   - Windows: keep the PC awake (PowerToys Awake), then run the same `claude …` command.
4. Type the **launch request**, exactly:
   `Run lane <n> with the lane workflow, as scripted. Read work/lane-<n>/args.json and pass its JSON object as args.`
5. Don't type in the lane session until the run ends. Watch progress with `wf status` in another terminal.
6. When a run stops, `wf status` shows the status, and the step and round where it stopped. A plain relaunch would replay the same stop, so deal with the cause first:

   | Status | What to do |
   |---|---|
   | `died` (an agent failed 4 times, or the runner went off task) | `wf lane relaunch <n>` |
   | `blocked` | Fix the environment. Then `wf lane unblock <n> <pkg> <step> <round>`. |
   | `gate red` | Fix the code in the lane's worktree (for example with a fixer in a lead session). Then `wf lane unblock` at the gate step. |
   | `sync conflicts` | Resolve the merge in the lane's worktree and commit it. Then `wf lane unblock` at the sync step. |
   | `stalled` or `not built` | The owner decides, as in `SKILL.md`: split the package, allow more sessions (`wf lane args <n> --more-sessions <pkg> <k>`), or rule on the findings in the brief's Owner decisions. Then `wf resume <n> <pkg>`. |

   Type the request the command prints into the same lane session. The **relaunch request** is:
   `Relaunch lane <n>: resume its last lane workflow run (resumeFromRunId) with the same script. Read work/lane-<n>/args.json again and pass its JSON object as args.`
   If the lane session was closed, start the same command line with `--resume` added, and pick the lane session. A new session can't replay the run, and a resumed session needs the flags again.
7. When the lane is done, a lead session does points 2 and 3 of `finish.md` on the lane's branch: the outside review and the look at the real thing. Tell every agent you call for it: "Work in lanes/<n>, and run the config's commands from there." The lane has already cleared the backlog. Then points 5 and 6: the report comes before the yes. After the owner's yes to the merge: `wf lane merge <n>` in a terminal, which runs every end-to-end test; add your other slow checks to `wf gate --full`. The push (`wf lane push <n>`) needs a yes of its own.

## 3. Rules learned the hard way

| Rule | Why |
|---|---|
| Start and continue runs only with the two fixed requests, and change inputs only in `args.json` | The request that launched a run reaches every agent as "the only user voice", and it wins where it conflicts with the agent's prompt. Requests that ask for nothing but the scripted run never conflict. |
| Say "pass its JSON object as args" | Without the sentence about reading `args.json`, the session passed the file's path as `args`. With it, the session passed the object, on the launch and on the relaunch. The script also stops on a path before any agent runs. |
| Replay only with `resumeFromRunId`, in the same session | Replay works only in the session that ran the run, or that session reopened with `--resume`. It returns saved results in the order the agents started. The first call whose prompt changed, or that failed, runs again, and so does every call after it. So a stop that came from saved results comes back on a plain relaunch; `wf lane unblock` changes that step's prompt, so it runs again. |
| After a script change, start a new run (`wf resume`) | A relaunch runs the run's own saved copy of the script, so a fix to `lane.js` doesn't reach it. |
| Let `wf lane relaunch` choose between a relaunch and a new run | If a first attempt failed while a later call has a result (a caught cut-off, or a retry that worked), a relaunch would rerun everything after that attempt. Then a new run from the stopped package costs less. |
| Give every agent call a unique prompt | Replay matches calls with the saved run. The gate names its round, head and run; the gate fixer its try; the sync its package; the developer its session. Script retries add `(try n)`: the runtime itself adds `(retry n)` to an agent it restarts after a stall. |
| Catch the cut-off error | With a schema, an agent stopped by its `maxTurns` makes `agent()` throw `… without calling StructuredOutput …`. Uncaught, that fails the whole run. Without a schema, `agent()` returns `""`. |
| Developers commit before they hand off | On the measured project, 31 of the 46 developer sessions that passed call 100 hadn't committed by call 158. So past its tool-call limit, a developer commits within about 20 calls, as `wip:` if the quick check is red. |
| `--permission-mode auto` on the lane session | Agents run in the session's mode. In the default mode, every command outside the allow list would wait for a prompt that nobody answers. |
| `--allowedTools Workflow Read "Bash(cat:*)" "Bash(ls:*)"` | Lets the session read `args.json` and start the workflow without a prompt. In an auto-mode session without it, 2 of 4 relaunches were denied. Whether the flag stops all such denials is not measured yet. |
| Keep the computer awake, and the lid open | A Mac slept twice during a 7-minute test, and an agent failed. After a sleep of more than about 30 minutes past a limit reset, Claude Code waits for Enter. |
| Don't touch the lane session during a run | Typing a message, `/clear`, rewinding, `/resume`, `/login`, sending the session to the background, or exiting ends a usage-limit wait, and replay needs this session. Use `/workflows` only to pause or stop the run. |
| Keep weekly usage under 80% at launch | A run waits only for a limit that resets within 24 hours, and at most twice per run. A weekly limit can be days away. |
| The gate diffs from the package's start (`--base`) | Then work merged in from other lanes never counts as this package's diff, or bumps it to L. Only the gate after a sync starts at the head before the merge, so that the end-to-end tests of what came in run too. |
| Start lane sessions after the last role-file change | Claude Code finds a new agents folder only at session start, and in a workflow a new agent type was found only by sessions started after its file existed (seen on 2.1.294). |

## 4. Files and scripts

| File | Status | Does |
|---|---|---|
| `.claude/workflows/lane.js` | complete; tested with stand-in agents (`test/lane.test.mjs`), not yet in a live run | Steps 2 to 6 of the loop, for one lane |
| `wf/config.sh` | template | Versions, limits, environment checks and risk rules |
| `wf/doctor` | complete; tested by hand | Preflight before every launch |
| `wf/statusline` | complete | Shows plan usage, and saves it for `wf doctor` |
| `wf` on your PATH | complete (`wf/wf-command`); copy it to a folder on your PATH as `wf`, and make it executable (`chmod +x`) | Runs `wf/<name>` from the workspace root |
| `wf/risk-check.sh` | complete, a piece to paste into your `wf/gate`; tested on a scratch repo | Flags risk files and changed permission checks |
| `wf/gate`, `wf/state`, `wf/status`, `wf/lane`, `wf/resume` | **not written**: you write them, to the contracts below | The gate and the lane's life cycle |

**Contracts for the scripts you write.** Each `wf` command prints 15 lines or less unless it says otherwise.
- A lane stops as one of the statuses in `SKILL.md`, step 6 (`done`, `stalled`, `blocked`, `gate red`, `not built`), or as `died` or `sync conflicts`. The end of the whole lane is noted as `lane done`.
- The **target branch** is the branch a lane starts from and merges back into: the main branch, unless the owner names another.
- `lane-<n>` stands for the end of the lane: its notes and files go to `work/lane-<n>/`.

| Command | Does | Prints |
|---|---|---|
| `wf gate <n> --package --base <start>` (also `--quick` and `--full`) | In the lane's worktree, in order, stopping at the first red or blocked step: 0. the environment checks (on failure, `BLOCKED: <reason>` and exit 3); 1. no env file or secret staged or committed; 2. the format check (it changes no files); 3. types and lint; 4. tests (the affected ones in `--quick`, the full suite otherwise); 5. end-to-end tests (none in `--quick`, the affected ones in `--package`, all in `--full`; an environment failure mid-run exits 3, not 1); 6. docs checks; 7. the risk check, from `--base`; 8. on green, a stamp for the tree, so the same checks never run twice on the same code. Base commits and heads are comma lists in `REPOS` order. | 20 lines or less and the log path, then last the marker line `WF-GATE <mode> exit=<code> tree=<hash> heads=<head,…>`. Exit 0 green, 1 red, 3 blocked. |
| `wf state <n>` | For an agent that continues after a stop | The last commits, the names of uncommitted files, and the last gate line |
| `wf status` | For the owner, in a terminal. If the run ended after the last note (an account problem can kill the note too), it reads the run's journal, as `wf lane relaunch` does, and shows `died`. | One line per lane and package: its last note, with the step and round |
| `wf lane setup <n>` | Creates the lane's branch from the target branch, and its worktree in `lanes/<n>` | The worktree path |
| `wf lane args <n> [<packages…>] [--more-sessions <pkg> <k>] [--ab <model>]` | With packages: writes a new `work/lane-<n>/args.json`, with `repos` from `REPOS` in `wf/config.sh`. With flags only: changes those fields and keeps the rest. Numbers are JSON numbers (`jq --argjson`). | The lane session's command line and the launch request |
| `wf lane relaunch <n>` | Reads the last run's journal (the saved results Claude Code keeps under the session's folder in `~/.claude/projects/`). If a first attempt (a call whose label has no `(try n)`) failed while a later call has a result (not counting notes, labeled `… rnote`), it runs `wf resume` for the stopped package; otherwise it keeps the run. After `died` it also adds an `unblock` entry for the step that stopped, as below, so the new agent knows that part of the work may be there. | The request to type: the relaunch request, or the launch request after `wf resume` |
| `wf lane unblock <n> <pkg> <step> <round>` | Adds `{ pkg, step, round, n }` to `unblock` in `args.json`, with the next `n`, then does what `relaunch` does. Steps and rounds: `build` (the developer session), `gate` (the review round; 0 after the build; `sync` after a sync; `end`), `review` and `fix` (the round), `sync` (0), `end` (1 the fixer, 2 the verifier). | As `relaunch` |
| `wf resume <n> <pkg>` | Prepares a new run: sets `resume: { "pkg": … }` and `base` (from the stop's note), drops finished packages, and copies the saved backlog and lows into `carry`. The backlog also has the findings that were still open at the stop, first. Moves the package's old review files and responses to `<pkg>/run<k>/`, and corrects their paths in `carry`: the new run starts again at `R1.md`. With `lane-<n>` it drops every package, so the new run does only the end of the lane. | The launch request |
| `wf lane note <n> <pkg> '<status>' --at <step>:<round> --base <head,…> --backlog '<id@file,…>' --confirm '<id@file,…>'` | Adds a dated line to the package's `status.md` and to `plan.md`, and saves the rest for `wf status` and `wf resume` | Last line `WF-NOTE exit=0` |
| `wf lane sync <n>` | Merges the target branch into the lane branch if the target branch moved. On a conflict it leaves the merge open in the worktree, for the owner to resolve. When it did, the lane script runs the gate on the result. | Last line `WF-SYNC exit=<code> heads=<head,…>`; exit 1 on a conflict |
| `wf lane merge <n>`, `wf lane push <n>` | The owner's merge: `wf gate <n> --full`, then the lane branch into the target branch. Push only after the owner's yes. | 10 lines or less |

**`work/lane-<n>/args.json`**, as `wf lane args` writes it (also in this repo as `lane/args.example.json`):

```json
{
  "n": 3,
  "dir": "lanes/3",
  "repos": ["api", "web"],
  "base": "<api commit>,<web commit>",
  "packages": [
    { "id": "export-a", "tier": "M", "brief": "work/export/export-a/brief.md" }
  ],
  "handoffCalls": 100,
  "resume": null,
  "unblock": [],
  "moreSessions": {},
  "carry": { "backlog": [], "toConfirm": [] },
  "abArm": null
}
```

**Notes on the files**
- `lane.js`: before you change it, run the `/workflow-authoring` skill, which loads the reference for workflow scripts. A script can't read files, run commands, or call `Date.now()` or `Math.random()`; agents do the work. `setup.sh` fills in its two model names from `models.conf`.
- `wf/config.sh`: a template; fill in your own values.
- `wf/doctor`: run it before every launch. It prints WARN and NOTE lines, and stops at the first STOP.
- `wf/statusline`: set it in `~/.claude/settings.json` as `"statusLine": { "type": "command", "command": "bash <workspace root>/wf/statusline" }`. It replaces your status line in every project.
- `wf/risk-check.sh`: step 7 of `wf/gate`. It flags risk files, and added or removed code lines that match `RISK_CONTENT`. It skips comment lines (`//`, `/*`, `*`, `#`) but keeps `#[` attributes.

## 5. What is verified, and what to watch

**Verified** on Claude Code 2.1.294, in live tests or in the docs:
- Role-file settings inside workflows: `model`, `effort`, `maxTurns`, `tools`, `omitClaudeMd` and `hooks`. Also `agentType` and a per-call `model` on `agent()`.
- The cut-off: with a schema, `agent()` throws; without one, it returns `""`.
- The launch request: the session read `args.json` and passed its JSON object. The relaunch request: the session read the file again and passed `resumeFromRunId` and the run's saved script by itself.
- Replay after a changed prompt reran only that call and the calls after it. Replay also worked 11 hours later, after a compaction.
- On the Pro plan, the standalone CLI had no Workflow tool without `enableWorkflows`.

**Not measured yet.** Check these in your first runs:
- Does a real usage limit pause a lane run on the standalone CLI, and does the run continue after the reset?
- Do `--permission-mode auto` and `--allowedTools` let a lane launch, relaunch and run without a prompt or a denial?
- Does `wf lane relaunch` pick the right request on real relaunches?
- How many tool calls does a developer spend re-reading after a clean handoff? Is 100 the best handoff point?
- Does the runner ever miss the marker line? The script tries once more, then stops as `died`.
- Does a gate of more than 3 minutes move to the background for a workflow's runner, and does it then wait well?
- Does a relaunched run get a fresh count of 2 usage-limit waits?
