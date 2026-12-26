# Several features in a row

Claude: read this when the owner gives you more than one feature, or when `work/queue.md` has unfinished rows. Before each next feature read *The line* and *From one feature to the next* again, and at a stop the rest. `SKILL.md` holds for everything that isn't said here. Each feature stays a feature of its own, with its own folder in `work/`, branch, plan, reviews, step 7 and report.

## The list

Before the first plan, write `work/queue.md`. A new session knows from it what comes next, so change a row as soon as something changes:

```
| # | Feature | Its document | Branch | Built on | Status | Last commit |
|---|---|---|---|---|---|---|
| 1 | accounts | docs/features/01-accounts.md | feature/accounts | main 1a2b3c4 | looked at | 5d6e7f8 |
| 2 | export | docs/features/02-export.md | feature/export | feature/accounts 5d6e7f8 | building | |
| 3 | reports | docs/features/03-reports.md | | | waiting | |
```

- A status is `waiting`, `building`, `finished` (step 7 has all six lines), `looked at` (the owner has seen it, and it isn't merged), `merged`, `dropped`, or how it stopped: `stalled`, `blocked`, `gate red`, `not built`, `waits for the owner`.
- Under the table, write what the owner said for the whole list, in their own words and with the date: the order, how many finished features may wait for their look, which later plans are OK in advance, every spending limit, and the answers for features that haven't begun.
- **`continue` without a name:** first correct each row from its feature's `status.md`. Show the list as at a stop (below), and ask what the owner must answer. Then go on in the order of *After a look*.
- A new task while the list is open: ask whether it comes next or last.

## The line

The branches form one line. Three rules keep it whole:

1. **Where a branch starts.** Every new branch starts from the last commit of the newest finished feature that isn't dropped; from main, when main holds that one or there is none; with several repos, in each repo from the newest one there. That is the answer to step 1's question about a branch with other work. That commit is the feature's first base commit, so each outside review reads only its own feature.
2. **Nothing goes into a branch that another one is built on:** no commit, no rebase, no amend. Later ones would no longer hold it. What comes later goes to the end of the line: an answer for the decision log is a commit on the newest branch that isn't stopped or dropped (with none, the first commit of the next one), and a change is a small feature of its own (below). The one exception is main's other commits before a merge (*The merge*).
3. **A branch brings every feature below it in the line.** One merge of the last one brings them all, and none can be left out. That goes for a dropped one too, and for old behavior that a later change replaces.

## At the start, and again after each look, while the owner is there

1. Read the documents of all the features. Ask every question that changes what gets built, for the whole list. Leave out what a document gives to somebody else with a choice until then; if that choice is missing, ask the owner for it.
2. **How many finished features may wait for the owner's look?** Recommend 3. A change that the owner asked for doesn't count.
3. **The plans.** Write them for the next features, up to that number and two more, because a feature can stop. Show them together for one OK. The owner may OK later plans in advance; a tier L risk that the feature's document doesn't name still waits for them.
4. When a feature's turn comes, read its plan again beside the code of that day. Correct the packages, the touch maps and the briefs yourself. Ask only if what people will see, the scope or a tier L risk changes.

## From one feature to the next

- Before the line `7.6`, write the report to `work/<feature>/report.md` too. It must still be true while the next feature is built in this folder: show pictures, or how to open that commit beside it (`git worktree add ../<name> <commit>`, and what must be installed or copied there first). To undo the feature, the owner says "drop it"; deleting its branch undoes nothing once another one is built on it.
- Write the question about the merge down, and go on without asking it.
- **A feature stops** (stalled, gate red, not built, a question only the owner can answer). Here, that doesn't stop the list. Write the question down, but don't ask it with the question tool: an open question would hold the session. Commit what is left as `wip:` on that feature's branch, and start the next one that doesn't need it (rule 1). What would stop the next one too does stop the list: a broken environment, a refused permission that the next one also needs, a red test that doesn't come from this feature.
- **Stop when** the agreed number of features is `finished` and not `looked at`, or when nothing more can be built. Show the list, one line for each feature with the path of its report. Then what you need: the look, the choices to confirm, the questions that stopped a feature (with the yes to bring the newest finished branch into it), and the yes to merge into main or to go on without that. Last, all questions that still wait for another person, by name.

**After a look, in this order:**
1. Write the answers down, and set the rows (`looked at`, `dropped`). A change that was asked for gets its own row, above the waiting ones.
2. The merges into main that the owner said yes to (*The merge*). They asked for a change or a drop in the same answer, and a branch to be merged still holds the old behavior or the dropped code (rule 3)? Say so before you merge, and recommend to wait until that change is finished.
3. **A stopped feature that can go on again:** only now, because Claude Code itself asks at every `git merge`; only one at each look, and none while a row is `building`. Merge the newest finished branch that isn't dropped into the stopped one. In the decision log keep the lines of both sides; where an answer changed a line, keep only its new form. Give other conflicts to the fixer, commit the merge yourself, and run the gate on it. If the merge brought anything in: the last commit of the branch you brought in is now the feature's first base commit and its *Built on*; a package that was begun has two ranges from then on, its old base to the last commit before the merge and the merge commit to its head; a look or a slow check from before the merge no longer counts. Its row moves down to where it is finished.
4. A new session, unless this one has just begun with `continue`: ask the owner to type `/exit`, start Claude Code again with the same options, and type `/lean continue`. You can't do that yourself. The new session writes the next plans, also those of the changes, and gets their OK.
5. Build: first the row that is `building`, then the stopped feature that can go on, then the changes, then the next `waiting` one.

## A change in a finished feature

The owner, or the person a question waits for, wants something else in feature 1, and features 2 and 3 are built on it.

- An answer that agrees with what is built: take *provisional* out of its line in the decision log. Nothing else changes.
- Otherwise the change is a small feature of its own, at the end of the line (rule 2). Changes that were asked for together go into one. If the feature you are building needs the change, make it that feature's next package.
- Before you build it, find every later feature that uses what changes. Their documents, tests and looks, and the early feature's own document, go into its brief, and into *Look* in step 7.
- If it makes a later feature wrong or useless, first tell the owner which one, and what it costs.
- The early branch by itself still has the old behavior. Tell the owner so if they want to merge only that one.
- **Dropping a feature.** First tell the owner which waiting features need it. Nothing is built on it: commit what is left as `wip:`, and set its row to `dropped`. Something is built on it: taking its code out is such a change, and until that is finished every later branch still brings the code; if only a stopped feature is built on it, that is the stopped one's next package. Its branch stays until the owner says to delete it.

## The merge

- First `git fetch`, and bring the local main up to date with the remote one.
- **Main has no other commits:** merge the last branch the yes covers, with `git merge --ff-only <branch>`. It brings the ones before it (rule 3), and its code is what the gate has already checked.
- **Main has other commits,** from another person or from a pull request's merge: they must first come into the last branch that is to be merged. Ask for that yes, merge main into it and commit the merge yourself, and give conflicts or a red gate to the fixer. After the gate and the verifier (not needed when the merge changed no file of the branch), ask for the yes to merge that one branch. A branch that is already built on it must then take that branch, before anything else is built there: `git merge <it>` brings main too, with its conflicts already settled.
- One yes can cover several branches. Name each one with its last commit and how many commits it adds to the one before it, and the total. Say too that the answers of this look come in as one commit more.
- Merge between two packages, never while an agent works, and switch back to your branch afterwards.
- Before you call a feature merged, check it: `git merge-base --is-ancestor <its last commit> main`. After a pull request, bring main up to date first. After a squash that check never says yes: compare the code instead (`git diff <its last commit> main` shows only other work).
- **Pull requests:** one for the last branch is enough. Merge it with a merge commit. Never squash or rebase while another branch is built on it: its old commits would come back as conflicts. If the project allows only squash, make one pull request at the very end, when nothing more is built on it.
