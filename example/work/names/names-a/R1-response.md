names-a-R1-01 | fixed 1b57f9b | test/cli.test.js "rejects one name per line", "rejects a carriage return in a name", "rejects a Unicode line separator in a name"
names-a-R1-02 | declined | preference: the decision log says names are compared exactly; changing that is the owner's call
names-a-R1-03 | fixed e9cbda8 | test/cli.test.js "rejects --names followed by a short option"; adopted in part: `--names=<list>` stays wrong input, because its message already shows the form with a space
