# Prompts

Copy these into Claude Code, in your project's folder.

## Set up (once per project, after `setup.sh`)

```text
Set up the Lean Agent Workflow in this project. Read .claude/workflow/setup.md and follow it: find this
project's commands and checks, show me what you will write in .claude/workflow.config.md and in the
settings, and wait for my OK. Don't push anything.
```

## New task

Fill in only the part after "My task".

```text
Use the Lean Agent Workflow for this task. Read .claude/workflow/workflow.md first, the whole file.
You are the lead: write the briefs, then call the agents in the loop until the feature is built, tested,
reviewed and documented. If work/ already has this feature, continue it instead of starting over.
Ask me only questions that change what gets built, and don't merge or push without my OK.

My task:
<What to build or fix, for whom, and why. Add links to designs or tickets, the rules you already know,
and anything that is out of scope.>
```

## Continue

After a session ended, or when Claude stopped at a usage limit and didn't go on by itself.

```text
Continue the Lean Agent Workflow for work/<FEATURE>/. Read .claude/workflow/workflow.md, then
work/<FEATURE>/plan.md, the current package's status.md and work/<FEATURE>/status.md if it is there, and go
on at the first unfinished step.
```

## Only an outside review

For work that is already built, with this workflow or without it.

```text
Review finished work with the Lean Agent Workflow: only the outside review, as step 7, point 2 of
.claude/workflow/workflow.md describes it. The work is the diff <BASE>..<HEAD> (for example
main..my-branch). What it should do: <one or two lines, or the path of its brief>.
Write the review to work/<NAME>/outside-review.md, have the verifier check each finding, and show me the
confirmed ones. Don't fix anything yet.
```
