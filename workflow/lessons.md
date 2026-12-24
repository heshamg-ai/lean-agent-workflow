# Lessons

What cost us time while we built a server and two mobile apps this way, and the habit that prevents it.

## Tests and proof
- **Green tests are not the same as a working product.** We ran a finished, reviewed mobile app through a full order on eleven system versions. Every automated step passed on all of them, and on one version the product photos were blank. Only a person, or an agent, looking at the pictures saw it.
- **See the test fail.** Take the fix out, run the test, and watch it go red. A test written after the fix often passes either way.
- **Doubt a check that has never failed.** A search that finds nothing, a wait that never ends and a test that was skipped all look calm. Break something on purpose once, and see the check notice.
- **Test the build people will get.** A release build differs from a development build: other settings, other permissions, no developer tools.
- **Test the oldest version you promise to support**, not only your own computer or phone.
- **When a test fails, ask which one is wrong**: the product, the test or the machine. Run it alone once before you change any code.

## Reviews
- **The outside review keeps paying.** A fresh reader of the whole feature found real defects almost every time, after every package had passed its own reviews. Many sat between two packages.
- **Review the small fixes too.** Our three-line fix for those blank photos passed its test and looked right on the phone. The reviewer found that a photo that failed to load once would now stay blank, on every phone. Making it fail first, and then load, showed exactly that.
- **Don't limit the number of findings.** "Give me the top five" hides the sixth.
- **Check a finding before you fix it.** Reviewers are sometimes wrong, and say it with the same confidence.
- **Name exact models.** Short names moved our agents to an older model without a word.

## Working with the owner
- **One question at a time, in plain words**, with the recommended answer first. A list of ten gets half answers.
- **Write every answer down the same day**, in the decision log. Search it before you ask: being asked twice is annoying.
- **Say what you did not check.** It is the most useful line of a report.
- **Settle the outside things early:** accounts, domains, store listings, legal texts, a provider's approval. Code can be fixed in an evening. These can't.

## Machines and time
- **Give every wait a limit, and stop what you started.** Forgotten loops, servers and emulators filled the memory and made healthy tests fail.
- **One heavy job at a time per computer.** Look at the free memory and disk before you start one.
- **Never edit a script while it runs.**
- **Batch what costs money.** Paid CI minutes went much further with one pull request for a few related packages than with one for each.
- **Match the checks to the change.** A few changed lines in one settings file waited an hour for a mutation run that couldn't touch them. Slow checks belong once, at the end, and only when the diff has code they cover.
- **When something is refused, stop.** Going around a refused permission is how an agent does real damage.

## For a bigger project
- **A checking session.** When several features run at once, keep one more Claude session that builds nothing. It reads the finished work against the brief, runs the checks once more, asks you for the yes, and keeps the list of what's still open.
- **One lead per copy of the repo.** Give each feature its own `git worktree`, so two leads never share files.
- **Several leads talk through files:** a request, and a dated answer under it. A message in a chat window gets lost.
