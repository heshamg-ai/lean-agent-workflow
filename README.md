# Lean Agent Workflow

A way to build software with [Claude Code](https://code.claude.com/docs) in small, reviewed steps, with you in charge.

You describe a feature. One Claude session leads. It writes a short brief, then calls helper agents: one builds, one runs the tests, one reviews the code with fresh eyes and doesn't change it, and one fixes what the review found. The loop goes on until the work is tested, reviewed and documented. Nothing is merged or pushed without your yes.

It grew out of a real project, a server and two mobile apps, and it holds what we learned there.

## What you need

- [Claude Code](https://code.claude.com/docs), version 2.1.354 or later (`claude update`), with a paid plan or an API key
- Git, and a project that is a git repo
- On Windows: [Git for Windows](https://git-scm.com/download/win)

It works with any programming language.

## Start in 3 steps

**1. Get it, and add it to your project.** Clone it next to your project, not inside it.

macOS, Linux, or Git Bash on Windows:

```bash
git clone https://github.com/heshamg-ai/lean-agent-workflow.git
bash lean-agent-workflow/setup.sh "/path/to/your/project"
```

Windows PowerShell:

```powershell
git clone https://github.com/heshamg-ai/lean-agent-workflow.git
powershell -ExecutionPolicy Bypass -File lean-agent-workflow\setup.ps1 "C:\path\to\your\project"
```

It adds about 20 small text files, and one line in `.gitignore`. It commits nothing, and changes no other file of yours. For a project in several repos, see *Several repos in one folder* in [setup.md](workflow/setup.md).

**2. Let Claude fit it to your project.** Open a new Claude Code session there (`claude --permission-mode acceptEdits`). If it asks whether you trust the folder, say yes: some of the project's settings count only in a trusted folder. Then paste:

```text
Set up the Lean Agent Workflow in this project. Read .claude/workflow/setup.md and follow it: find this
project's commands and checks, show me what you will write in .claude/workflow.config.md and in the
settings, and wait for my OK. Don't push anything.
```

Say yes when Claude Code asks to write in `.claude/`. At the end, commit the new files to your main branch.

**3. Give it a task.** Start a new session with your strongest model, for example `claude --model claude-opus-5-6 --effort high --permission-mode acceptEdits`: the agents that build and fix use the model of this session. Paste this, and fill in the last part:

```text
Use the Lean Agent Workflow for this task. Read .claude/workflow/workflow.md first, the whole file.
You are the lead: write the briefs, then call the agents in the loop until the feature is built, tested,
reviewed and documented. If work/ already has this feature, continue it instead of starting over.
Ask me only questions that change what gets built, and don't merge or push without my OK.

My task:
<What to build or fix, for whom, and why. Add links to designs or tickets, the rules you already know,
and anything that is out of scope.>
```

The other prompts (continue, only a review) are in [prompts.md](prompts.md). In [example/](example/README.md) you can read one real run from the task to the report.

## What happens then

```
you: the task
  └─ lead: asks what it must know, writes the plan and the briefs ── you: OK (a small fix starts without it)
       └─ for each package:  build → tests → review → fix → review again
            └─ at the end:   outside review → look at the real thing → slow checks
                 └─ report ── you: yes to merge and push
```

| Agent | Job | Changes code |
|---|---|---|
| lean-developer | builds one package, with tests and docs | yes |
| lean-runner | runs the tests and checks, and reports | no |
| lean-reviewer | reads the change with fresh eyes, and reports every problem | no |
| lean-fixer | fixes each problem at its cause, with a test | yes |
| lean-verifier | checks that the fixes are real | no |

Working notes stay in `work/`, outside git. If a session ends in the middle, the *continue* prompt picks it up at the first unfinished step.

## The rules it keeps

- A brief before any code.
- Every defect is fixed at its cause, with a test that fails without the fix.
- The reviewer never edits code, and may report as much as it finds.
- Green tests are not enough: before "done", the real program is opened and looked at.
- Every wait has a time limit, and only one heavy job runs at a time.
- When a permission is refused, the agent stops and tells you. It doesn't look for another way.
- Merging, pushing, deleting, spending, downloading and publishing need your yes.

For the usual forms of pushing, merging, deleting a branch and opening a pull request, the settings also make Claude Code itself stop and ask you. The other rules are instructions that Claude follows. They are not a security wall: keep real secrets and production access away from any agent.

## When not to use it

A typo or a one-line change doesn't need five agents: just ask Claude Code. The workflow uses more of your plan than a plain chat, and pays it back on work where a mistake is expensive. Without any tests in the project, start by asking for some.

## Good to know

- **Models.** Two model names are used, a strong one and a light one. To change them, edit `.claude/workflow/models.conf` in your project and run the setup again with `--update`. If your plan doesn't have one of them, write `inherit` for it: then the agent uses the model of your own session.
- **Update.** `git pull` in the folder you cloned, then `bash setup.sh <project> --update` (on Windows, `setup.ps1` with the same options). It brings the workflow's own files up to date. A file you changed stays as you left it (only a model name from `models.conf` is brought up to date in it), and is listed for you; to take the new version, delete yours and run it again. Your config, settings and decisions are never touched.
- **Write guard.** `--guard` adds a hook that stops the reviewer and the verifier from writing outside `work/` with the edit tools. It doesn't cover shell commands, and it works only in a folder you trust in Claude Code. To take it off, delete `.claude/hooks/only-work-dir.sh` and its line in `.claude/workflow/installed.txt`, then run the setup with `--update`.
- **Lane mode** (`--lane`, experimental): packages that run unattended from a script. It has not done a live run yet, and some of its scripts are only described. See [lane-mode.md](workflow/lane-mode.md).
- **Remove it.** `.claude/workflow/installed.txt` lists every file the setup wrote (its two `#model:` lines are only notes). Delete those files (keep `docs/decisions.md` and `.claude/settings.json` if you use them), then `.claude/workflow/`, `work/`, and the line `/work/` in `.gitignore`.

## What is in here

| Path | What |
|---|---|
| [`workflow/workflow.md`](workflow/workflow.md) | the workflow itself, the file Claude follows |
| [`workflow/setup.md`](workflow/setup.md) | how Claude fits it to a project |
| [`workflow/lessons.md`](workflow/lessons.md) | what cost us time, and the habit that prevents it |
| [`workflow/numbers.md`](workflow/numbers.md) | where the limits come from |
| [`workflow/rules.md`](workflow/rules.md) | the rules for every session. In your project they are in `.claude/rules/`, where Claude Code finds them by itself |
| [`templates/`](templates) | the agents, the config and the settings that go into your project |
| [`models.conf`](models.conf), [`prompts.md`](prompts.md) | the model names, and the prompts to paste |
| [`lane/`](lane) | the files of lane mode |
| [`example/`](example) | one real run, small enough to read |
| [`setup.sh`](setup.sh), [`setup.ps1`](setup.ps1) | put it into a project |
| [`test/`](test) | checks of the setup script (`bash test/setup.test.sh`) and the lane script (`node --test test/lane.test.mjs`) |

## Licence

[MIT](LICENSE). Use it, change it, share it.

This is a personal project. It isn't made or supported by Anthropic.
