# Lessons

What cost us time while we built a server and two mobile apps this way, and the habit that prevents it.

## Tests and proof
- **Green tests are not the same as a working product.** We ran a finished, reviewed mobile app through a full order on eleven system versions. Every automated step passed on all of them, and on one version the product photos were blank. Only a person, or an agent, looking at the pictures saw it.
- **See every check fail once, for the right reason.** Take the fix out, or break something on purpose, and watch it go red. A test written after the fix often passes either way. A search that finds nothing, a wait that never ends and a test that was skipped look just as calm. The script that ran our phone tests had several such holes: it wrote "killed in the background" on two versions where the phone had refused, and it would have stayed green through a crash.
- **Test the build people will get.** A release build differs from a development build: other settings, other permissions, no developer tools.
- **Test the oldest version you promise to support**, not only your own computer or phone.
- **Some files only prove themselves when they run.** Our deploy pipeline passed four review rounds and an outside review, and its own test held the same wrong belief as the code: the host would have skipped the production step on every merge, and shown green. The cloud templates beside it passed their linter, and the cloud would have refused them for an apostrophe in a description. Readers found both only weeks later. One real run would have shown them at once.
- **Run every check your CI runs before you push.** Ours had one more than our own gate: a list of known holes in packages. In six weeks it stopped seventeen pull requests, each after about 20 minutes, and never because of the change itself.
- **When a test fails, ask which one is wrong**: the product, the test or the machine. Run it alone once before you change any code. If it passes then, you still don't know. We called a lost tap a one-off; tried again, it was lost 21 times out of 21. Three more "one-offs" had one thing in common that nobody followed up: in the picture of each failure, the test phone had no Wi-Fi. So put the bad run beside a good one first.

## Reviews
- **The outside review keeps paying.** A fresh reader of the whole feature found real defects almost every time, after every package had passed its own reviews. Many sat between two packages.
- **Review the small fixes too.** Our three-line fix for those blank photos passed its test and looked right on the phone. The reviewer found that a photo that failed to load once would now stay blank, on every phone. Making it fail first, and then load, showed exactly that.
- **Don't limit the number of findings.** "Give me the top five" hides the sixth.
- **Check a finding before you fix it.** Reviewers are sometimes wrong, and say it with the same confidence.
- **Read the line that says what wasn't read.** Two big reviews wrote that our deploy file was missing from their copy. Nobody acted on it, and the fault in that file waited a month.
- **A fix can stop one layer too early.** Of the serious faults our second reviews found, nine in ten sat in a file that a fix had just changed. Look for the second caller before you commit.
- **Name exact models.** Short names moved our agents to an older model without a word.

## Working with the owner
- **One question at a time, in plain words**, with the recommended answer first. A list of ten gets half answers.
- **Write every answer down the same day**, in the decision log. Search it before you ask: being asked twice is annoying.
- **Say what you did not check.** It is the most useful line of a report.
- **Count what you keep asking.** One question came about 80 times in six weeks: "are both computers busy?" About 30 times the honest answer was no. That asks for a fixed look at every computer, not for another rule.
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
- **One lead per copy of the repo.** Give each feature its own `git worktree`, so two leads never share files. Each copy also needs its own test database and ports: two test runs on one database empty each other's tables.
- **Several leads talk through files:** a request, and a dated answer under it. The file is the record; a message in a chat window gets lost. Read the file from the last line you know, not from its end: what was written between two looks is easily missed. And let one session look every half hour whether each lead still moves: sessions that had stopped without a word cost us about 10 hours in two months, questions nobody saw about 5.
