# One trial run after every change to the workflow

`setup.test.sh` and `lane.test.mjs` test the scripts, `skill.test.mjs` one length. Nothing tests what the documents say, and they are the product. This does: one real run on a tiny project, with the documents as they are now. It takes 10 to 20 minutes and $3 to $5 at list price.

1. Copy `test/sample/` to an empty folder outside this repo. There: `git init -b main`, one commit, then `bash <this repo>/setup.sh .`
2. There, do steps 2 and 3 of this repo's own README. The task is the one in `example/README.md`, with one more line: "Call the feature `names`."
3. Answer only what a real owner would. Count the questions and the permission prompts. Leave the last question, the merge, unanswered.
4. Only when the change touches step 0, *Long jobs* or *continue*: close the terminal window twice, once in the middle of the build, when some files have changed and nothing is committed yet, and once at the merge question. Start Claude Code again in the same folder and type `/lean continue names`, nothing else. The new session must build on the changed files, do no finished step twice, and ask the merge question again.
   When the change touches `queue.md`: give two tiny features in one task, with 1 that may wait for the look. After the first one is finished, say "looked at, go on without a merge", type `/exit`, start again, and type `/lean continue`. The second branch must start from the first one's last commit, and nothing may be merged. Do step 5 for the first feature before you type `/lean continue`, and for the second one at the end.
5. `bash test/trial-check.sh <folder> names` says whether the run kept to the workflow. `node test/sample-accept.mjs <folder>` says whether the program is right. Both must be green. (The second one knows only the sample's own task: run it before you ask for a change in what the program prints.)
6. Add a row here.

| Date | Commit | Models | Minutes | Cost | Questions | Permission prompts | What went wrong |
|---|---|---|---|---|---|---|---|
| 25 December 2026 | the change that made the workflow the skill `/lean` | Opus 5.6, Sonnet 5.6 | 20 | about $5 | 2 | 0, in auto mode | Cut off once in the build and once at the merge question: both times it went on at the right place, and asked again. `trial-check.sh` looked for words that no document asked for; now one does. |
| 26 December 2026 | the change that added several features in a row (`queue.md`) | Opus 5.6, Sonnet 5.6 | 58, for two features | about $13 | 0 before the look, 1 at the end | 0, in auto mode | Nothing. It stopped after the first feature, went on in a new session from the first one's last commit, named the question for an absent person at both stops, and merged nothing. A safety check refused two of its own cleaning commands. |
| 26 December 2026 | shorter documents, and what three fresh readers found; on Windows, in Git Bash | Opus 5.6, Sonnet 5.6 | 55, for two features and a change to the first one | about $11 | 0 before the look, 3 at the end | 0, in auto mode | Nothing. The change became a small feature of its own on top of the first one, and the second feature was built on that. A safety check refused two of its own cleaning commands; it went on and named the files that were left. |

One run finds a document that breaks the workflow. It can't tell whether a new sentence made the work a little better: even with 24 runs on each side, a real drop of 20 points shows in only about one comparison of three.
