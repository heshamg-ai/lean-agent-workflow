# Lean Agent Workflow

A way to build software with [Claude Code](https://code.claude.com/docs) in small, reviewed steps, with you in charge.

You describe a feature. One Claude session leads. It writes a short brief, then calls helper agents: one builds, one runs the tests, one reviews the code with fresh eyes and doesn't change it, and one fixes what the review found. The loop goes on until the work is tested, reviewed and documented. Nothing is merged or pushed without your yes.

It grew out of a real project, a server and two mobile apps, and it holds what we learned there.

## What you need

- [Claude Code](https://code.claude.com/docs), version 2.1.354 or later (`claude update`), with a paid plan or an API key
- Git, and a project that is a git repo
- On Windows: [Git for Windows](https://git-scm.com/download/win)

It works with any programming language.

## Try the idea first

Nothing to install, and it changes nothing. On a branch with finished work, open Claude Code and paste:

```text
Review my branch, and change nothing: no edits, no commits, no push. First call a fresh agent. Give it only
the difference from main and what the change should do, and let it report every real problem it finds: where
it is, what goes wrong, and how to see it. Then call a second agent that tries to prove each one wrong.
Show me in plain words only what is left, the worst first.
What the change should do: <one or two lines>
```

If it finds something you had missed, the rest of this page is worth your time.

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

It adds about 20 small text files, and one line in `.gitignore`. It commits nothing, and changes no other file of yours. For a project in several repos, see *Several repos in one folder* in [setup.md](skills/lean/setup.md).

**2. Let Claude fit it to your project.** Open a new Claude Code session there (`claude --permission-mode acceptEdits`). If it asks whether you trust the folder, say yes: some of the project's settings count only in a trusted folder. Then type `/lean setup`. Claude finds your project's commands and checks, shows you what it will write, and waits for your OK.

Say yes when Claude Code asks to write in `.claude/`. At the end, commit the new files to your main branch.

**3. Give it a task.** Start a new session with your strongest model, for example `claude --model claude-opus-5-6 --permission-mode acceptEdits`: the agents that build, fix and check the fixes use the model of this session. Type `/lean` and what you want, in your own words:

```text
/lean Customers can export their orders as a PDF, for their monthly accounts. In English and Arabic.
The design is in docs/export.png. Not in this task: the admin panel.
```

Say who it is for and why, how you will judge it (what you will try first, what must not change), the rules you already know, and what is out of scope. Good first tasks: a bug you have been putting off, a small feature on one screen, or tests for a file that has none.

| Type | When |
|---|---|
| `/lean setup` | once per project |
| `/lean <what to build or fix>` | a new task, in a new session |
| `/lean continue` | after a session ended, or when Claude stopped at a usage limit and didn't go on by itself. It shows what is unfinished. `/lean continue <feature>` goes straight to one (its name is its folder in `work/`) |
| `/lean review main..my-branch` | only an outside review of work that is already built, on the branch you have open. Add a line about what it should do. It fixes nothing; if you want that, say so when you have read it |

In [example/](example/README.md) you can read one real run from the task to the report.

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

Working notes stay in `work/`, outside git.

## While it works

- **See how far it is.** Open `work/<feature>/plan.md` (with a list, `work/queue.md`), or type `/btw how far are you?` in the terminal. Claude answers at once and goes on working, and the question doesn't fill its memory.
- **Stop it.** `Esc` stops Claude, but not the agents it has already started. `Ctrl+X Ctrl+K`, pressed twice, stops those too. What is committed stays.
- **Come back later**, or after a crash. Start Claude Code in the same folder with the same options as in step 3 (without them, the agents build with another model), and type `/lean continue`. It goes on at the first unfinished step, and asks again what was still open.
- **Not what you wanted?** Say what to change instead of saying yes. It is built and checked the same way, and the report comes again.
- **Start over.** Ask Claude to delete the feature's branch and its folder in `work/` (with a list of features, say that you drop it). `/rewind` isn't enough: it doesn't bring back most files that a helper changed.
- **At a usage limit, leave it alone.** In a terminal, on a Claude plan, it waits for the reset and goes on by itself, up to three times in a row; a new message ends the wait and starts the count again. With Remote Control on, or when the reset is more than a day away, it doesn't: somebody must type `/rate-limit-options` at the computer and pick *Wait here, then continue automatically*. So switch Remote Control off for a night without you: type `/remote-control` again. Keep the computer awake (the setup tells you how), and after a long sleep press Enter.

## Several features in a row

Write one document for each feature first, and commit them to main: who it is for, the rules, what people see, and what isn't decided yet. If somebody else must answer a question, write their name beside it, and what to use until then. Then name the documents in one task:

```text
/lean Build docs/features/01-accounts.md, 02-export.md and 03-reports.md, in this order.
Up to 3 finished features may wait for my look. In feature 02 you may spend up to 10 dollars on the
Claude API, to record real answers for the tests.
```

Claude asks its questions, shows the plans, and after your OK goes from one feature to the next. Each one gets its own branch, built on the one before, its own reviews and a short report. Nothing is merged while you are away.

- **Look at them often.** Every later feature is built on the first one, so a wrong idea costs more each day. We advise 3 waiting for you at most. Then say yes to merge, or to go on without a merge. When Claude says that is done, type `/exit`, start it again with the same options, and type `/lean continue`: a fresh session works better than a very long one. Don't switch branches in the folder where Claude works; its report says how to open a finished feature beside it. If you merge a pull request yourself, choose a merge commit: a squash or a rebase breaks the features that are built on it.
- **You want a change in an early feature, or want to drop one?** Just say so. It becomes a small feature of its own on top of the newest one, with the tests of everything that uses it. Finished work isn't built again.
- **One feature gets stuck?** Claude writes its question down and goes on with the next one that doesn't need it.
- **To let it run alone,** start it with `--permission-mode auto`, and after each OK to the plans type this as one line: `/goal Every feature in work/queue.md is finished, or the number that may wait for my look is reached, or nothing more in the list can be built without me. Your last message says which of the three it is, and shows the list and what you need from me.`
- **A spending limit is an instruction, not a wall.** Set the real limit at the service itself, with a key only for this project. Put the key in your env file yourself, never in the chat. Claude writes what it spends to `work/<feature>/spending.md`.

## The rules it keeps

- A brief before any code.
- Every defect is fixed at its cause, with a test that fails without the fix.
- The reviewer never edits code, and may report as much as it finds.
- Green tests are not enough: before "done", the real program is opened and looked at.
- Every wait has a time limit, and only one heavy job runs at a time.
- When a permission is refused, the agent doesn't look for another way. It tells you, and stops if the work can't go on without it.
- Merging, pushing, deleting, spending, downloading and publishing need your yes.

For the usual forms of pushing, merging, deleting a branch and opening a pull request, the settings also make Claude Code itself stop and ask you. The other rules are instructions that Claude follows. They are not a security wall: keep real secrets and production access away from any agent.

## When not to use it

A typo or a one-line change doesn't need five agents: just ask Claude Code. Commit it, and before you push it type `/code-review medium --max-findings all` (the project's rules ask Claude for the same): a fresh agent reads the change, because small fixes break things too. The workflow uses more of your plan than a plain chat, and pays it back on work where a mistake is expensive. Without any tests in the project, start by asking for some.

## Good to know

- **Where does my code go?** To Anthropic, as in any Claude Code session. The workflow itself sends nothing anywhere. On a Pro, Max or Ultra plan, a setting decides whether your data may be used to train models: check it in your [privacy settings](https://claude.ai/settings/data-privacy-controls). With a Team or Enterprise plan or an API key it isn't used for training, unless your organization agreed to that. More about it: [data usage](https://code.claude.com/docs/en/data-usage).
- **Can it use up my plan while I sleep?** A big task can: type `/usage` before and after your first one. But it starts nothing by itself: there is no server and no timer. It works only on the task you gave it, and it counts its tries: after 2 at a red test run, 2 to 5 review rounds or 8 developer sessions for one package, it stops and asks you. An open session can go on by itself after a usage limit resets (see *At a usage limit* above). Close it and its agents stop, unless you choose *Move to background and exit*. With an API key, set a spend limit in the Claude Console first.
- **When it missed something,** don't only ask for the fix. Ask where it could have been caught (the brief, the tests, the review, or looking at the real thing), and for one change so that it can't happen again: a test, a check in `.claude/workflow.config.md`, or one line in your `REVIEW.md` or `CLAUDE.md`.
- **When you leave it alone for some hours,** start the session with `--permission-mode auto`: in `acceptEdits` it waits at the first command that your allow rules don't name. Then type this after your OK to the plan, as one line: `/goal work/<feature>/ is finished: step 7 of the lean workflow is done, and your last message shows the report. Or you stopped for a reason that its section 4 or 5 names, and your last message says which one and what you need from me.` Claude Code then checks after every turn whether that is true, and goes on when it isn't. After such a stop, answer, and type the line again.
- **`/ship`.** After your final yes you can type `/ship` yourself. Claude Code then pushes the branch, opens the pull request, reviews it once more, and watches it for up to 7 days; it is told not to merge. Commit first and look at `git status`: in a private repository it can commit everything that is there. Typing it is your yes for that first push. Later fixes still ask you if your rules say so, and each one runs your CI again.
- **Models.** Two model names are used, a strong one and a light one. To change them, edit `.claude/skills/lean/models.conf` in your project and run the setup again with `--update`. If your plan doesn't have one of them, write `inherit` for it: then the agent uses the model of your own session.
- **Update.** `git pull` in the folder you cloned, then `bash setup.sh <project> --update` (on Windows, `setup.ps1` with the same options). Do it between two features, and commit what it changed to your main branch before the next task. It brings the workflow's own files up to date. A file you changed stays as you left it (only a model name from `models.conf` is brought up to date in it), and is listed for you; to take the new version, delete yours and run it again. Your config, settings and decisions are never touched, so they don't get new lines either: after an update, ask Claude to compare them with the two example files in `.claude/skills/lean/` and to show you what is new. **From a version before the skill:** run the setup once more. It puts the documents in `.claude/skills/lean/`, takes your `models.conf` along, and names what you can delete: the old folder `.claude/workflow/`. If it lists files under *Changed by you*, take their new version first: the old ones still point into that folder. From then on, type `/lean` instead of pasting a prompt.
- **Write guard.** `--guard` adds a hook that stops the reviewer and the verifier from writing outside `work/` with the edit tools. It doesn't cover shell commands, and it works only in a folder you trust in Claude Code. To take it off, delete `.claude/hooks/only-work-dir.sh` and its line in `.claude/skills/lean/installed.txt`, then run the setup with `--update`.
- **Lane mode** (`--lane`, experimental): packages that run unattended from a script. It has not done a live run yet, and some of its scripts are only described. Read [lane-mode.md](skills/lean/lane-mode.md) before you add it: it wants a folder that holds your repo. To take it off, delete `wf/`, `.claude/workflows/lane.js` and their lines in `.claude/skills/lean/installed.txt`.
- **Remove it.** `.claude/skills/lean/installed.txt` lists every file the setup wrote (its two `#model:` lines are only notes). Delete those files (keep `docs/decisions.md` and `.claude/settings.json` if you use them), then `.claude/skills/lean/`, `work/`, and the line `/work/` in `.gitignore`.

## What is in here

| Path | What |
|---|---|
| [`skills/lean/SKILL.md`](skills/lean/SKILL.md) | the workflow itself, the file Claude follows |
| [`skills/lean/finish.md`](skills/lean/finish.md) | how a feature is finished: the outside review, the look at the real thing, the report |
| [`skills/lean/queue.md`](skills/lean/queue.md) | how several features are built in a row |
| [`skills/lean/setup.md`](skills/lean/setup.md) | how Claude fits it to a project |
| [`skills/lean/lessons.md`](skills/lean/lessons.md) | what cost us time, and the habit that prevents it |
| [`skills/lean/numbers.md`](skills/lean/numbers.md) | where the limits come from |
| [`templates/rules.md`](templates/rules.md) | the rules for every session. In your project they are in `.claude/rules/`, where Claude Code finds them by itself |
| [`templates/`](templates) | the agents, the config and the settings that go into your project |
| [`models.conf`](models.conf) | the model names |
| [`lane/`](lane) | the files of lane mode |
| [`example/`](example) | one real run, small enough to read |
| [`setup.sh`](setup.sh), [`setup.ps1`](setup.ps1) | put it into a project |
| [`test/`](test) | checks of the setup script (`bash test/setup.test.sh`) and the lane script and the skill's length (`node --test test/lane.test.mjs test/skill.test.mjs`), and one trial run of the whole workflow ([`test/trial.md`](test/trial.md)) |

## Licence

[MIT](LICENSE). Use it, change it, share it.

This is a personal project. It isn't made or supported by Anthropic.
