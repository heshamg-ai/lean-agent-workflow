#!/usr/bin/env bash
# Runs setup.sh on small throwaway repos. Usage: bash test/setup.test.sh
set -u
export MSYS=winsymlinks:lnk      # so that the checks with links run on Windows too
here=$(cd "$(dirname "$0")/.." && pwd)
box=$(mktemp -d "${TMPDIR:-/tmp}/lean-workflow-test.XXXXXX")
trap 'rm -rf "${box:?}"' EXIT
fails=0 n=0
ok() { n=$((n + 1)); if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; fails=$((fails + 1)); fi; }
repo() { p="$box/$1"; mkdir -p "$p"; git -C "$p" init -q; git -C "$p" config core.autocrlf false; git -C "$p" -c user.name=t -c user.email=t@example.com commit -q --allow-empty -m start; }     # sets p
run_from() { local src=$1; shift; bash "$src/setup.sh" "$@" > "$box/out" 2>&1; code=$?; }
run() { run_from "$here" "$@"; }
said() { grep -qF -- "$1" "$box/out"; }
sum() { (cd "$1" && find . -path ./.git -prune -o -type f -print | sort | while IFS= read -r f; do cksum "$f"; done); }
under() { awk -v h="$1" 'index($0, h) == 1 { on = 1; next } /^$/ { on = 0 } on' "$box/out"; }     # the lines of one list in the output
strong=$(sed -n s/^STRONG=//p "$here/models.conf")
rules=.claude/rules/lean-agent-workflow.md
links=0; if ln -s "$here" "$box/link" 2>/dev/null && [ -L "$box/link" ]; then links=1; else echo "skip the checks with links: this computer can't make them"; fi

# A new version of the workflow: other models, one line more in some files, one document gone, one new
new="$box/new"; cp -R "$here" "$new"; printf 'STRONG=new-strong[1m]\nLIGHT=new-light\n' > "$new/models.conf"
for f in templates/agents/lean-developer.md templates/agents/lean-fixer.md templates/agents/lean-reviewer.md skills/lean/brief.md templates/rules.md; do echo 'a new line' >> "$new/$f"; done
echo '# a new line' >> "$new/templates/hooks/only-work-dir.sh"; mv "$new/skills/lean/numbers.md" "$new/skills/lean/figures.md"

# 1. An empty repo, with a space in its path
repo 'a b'; run "$p"
ok 'fresh: exit 0, and it says what to do next' '[ $code = 0 ] && said "Type:  /lean setup"'
for f in .claude/skills/lean/{SKILL,finish,setup,brief,formats,lane-mode,numbers,lessons}.md .claude/skills/lean/{models.conf,settings.example.json,workflow.config.example.md,installed.txt} $rules \
         .claude/agents/lean-{developer,reviewer,verifier,fixer,runner}.md .claude/workflow.config.md .claude/settings.json docs/decisions.md; do
  ok "fresh: $f" '[ -s "$p/$f" ]'
done
ok 'fresh: work/ is ignored, and the output names .gitignore' 'git -C "$p" check-ignore -q work/x && said "+ .gitignore"'
ok 'fresh: the model names are filled in' '! grep -rq "@STRONG@\|@LIGHT@" "$p/.claude"'
ok 'fresh: the reviewer names the strong model' 'grep -q "^model: $strong$" "$p/.claude/agents/lean-reviewer.md"'
ok 'fresh: no CLAUDE.md, no lane files, no hook, nothing left over' '[ "$(cd "$p" && ls -A . .claude .claude/skills/lean | grep -c "CLAUDE\|^wf$\|workflows\|hooks\|tmp")" = 0 ]'
ok 'fresh: a push asks the owner' 'grep -q "\"Bash(git push \*)\"" "$p/.claude/settings.json"'
ok 'fresh: installed.txt names files that are there, and nothing else' '[ "$(cd "$p" && sed "s/^[^ ]* //; /^#model:/d" .claude/skills/lean/installed.txt | while IFS= read -r f; do [ -f "$f" ] || echo "$f"; done)" = "" ]'

p="$box/nocommit"; mkdir "$p"; git -C "$p" init -q; run "$p"
ok 'a repo without a commit is refused, and nothing is written' '[ $code = 1 ] && said "has no commit yet" && [ "$(ls -A "$p")" = .git ]'; p="$box/a b"

# 2. Running it again, and updating with nothing new, change nothing
before=$(sum "$p"); run "$p"
ok 'again: exit 0, nothing changed' '[ $code = 0 ] && [ "$before" = "$(sum "$p")" ]'
run "$p" --update
ok 'update with nothing new: nothing changed' '[ $code = 0 ] && [ "$before" = "$(sum "$p")" ] && ! said "Added:" && ! said "Changed by you"'
run_from "$new" "$p"
ok 'a new version without --update: nothing changed' '[ $code = 0 ] && [ "$before" = "$(sum "$p" | grep -v figures.md)" ]
  [ "$(cd "$p" && for f in .claude/agents/* .claude/rules/* .claude/skills/lean/*.md; do grep -l "a new line" "$f"; done)" = "" ]'

# 3. A project with its own files keeps them, whatever the options
repo own; mkdir -p "$p/.claude/agents" "$p/docs" "$p/api" "$p/wf"
printf '# Mine' > "$p/CLAUDE.md"; echo '# Ours' > "$p/AGENTS.md"; echo '# Ours too' > "$p/.claude/AGENTS.md"; echo '# The api' > "$p/api/AGENTS.md"
echo '{"model":"x"}' > "$p/.claude/settings.json"; echo 'my decisions' > "$p/docs/decisions.md"; echo 'my doctor' > "$p/wf/doctor"
for f in reviewer lean-fixer; do printf -- '---\nname: %s\nmodel: sonnet\n---\nmine\n' "$f" > "$p/.claude/agents/$f.md"; done
for f in docs/decisions.md .claude/settings.json .claude/agents/lean-developer.md .claude/workflow.config.md; do echo notes > "$p/$f.new"; done     # names a careless script would use
before=$(sum "$p"); printf 'node_modules' > "$p/.gitignore"
run "$p"; c1=$code; out1=$(cat "$box/out"); run_from "$new" "$p" --update --guard --lane
kept() { sum "$p" | grep -qxF "$1"; }
ok 'own: every file that was there is as it was' '[ $c1 = 0 ] && [ $code = 0 ] && [ "$(printf "%s\n" "$before" | while IFS= read -r l; do kept "$l" || echo "$l"; done)" = "" ]'
ok 'own: .gitignore keeps its line' '[ "$(cat "$p/.gitignore")" = "$(printf "node_modules\n/work/")" ]'
ok 'own: says the settings were kept' 'case "$out1" in *"settings.json was kept"*) true ;; *) false ;; esac'
ok 'own: a file with one of our names is called theirs, and not up for deletion' 'said "= .claude/agents/lean-fixer.md (not written by this setup)" && said "= wf/doctor (not written" && ! under "Changed by you" | grep -q "fixer\|doctor"'

# 4. --update: a new version arrives, except in files the owner changed
p="$box/a b"; echo 'my extra rule' >> "$p/.claude/agents/lean-fixer.md"; echo 'my config' >> "$p/.claude/workflow.config.md"; fixer=$(cksum < "$p/.claude/agents/lean-fixer.md")
run "$p" --update
ok 'update from the same version: a file you changed is no reason to delete it' '! said "Changed by you" && said "lean-fixer.md (yours; there is no newer version)"'
run_from "$new" "$p" --update
ok 'update: new documents, rules and roles arrive' '[ "$(cd "$p" && grep -l "a new line" .claude/agents/lean-developer.md .claude/skills/lean/brief.md $rules | wc -l | tr -d " ")" = 3 ] && [ -s "$p/.claude/skills/lean/figures.md" ]'
ok 'update: new model names arrive, with a suffix too' 'grep -qxF "model: new-strong[1m]" "$p/.claude/agents/lean-reviewer.md" && grep -qx "model: new-light" "$p/.claude/agents/lean-runner.md"'
ok 'update: a role you changed stays, and is listed' '[ "$fixer" = "$(cksum < "$p/.claude/agents/lean-fixer.md")" ] && under "Changed by you" | grep -q "! .claude/agents/lean-fixer.md"'
ok 'update: the config is yours' 'grep -q "my config" "$p/.claude/workflow.config.md"'
ok 'update: a document that is gone from the workflow is named, not deleted' 'under "No longer part" | grep -q "numbers.md" && [ -s "$p/.claude/skills/lean/numbers.md" ]'
rm "$p/.claude/agents/lean-fixer.md"; run_from "$new" "$p" --update
ok 'update: a role you deleted to take the new version comes back' 'grep -q "a new line" "$p/.claude/agents/lean-fixer.md" && ! said "Changed by you"'
rm "$p/docs/decisions.md" "$p/.claude/settings.json"; run_from "$new" "$p"; c1=$code; run_from "$new" "$p" --update
ok 'a file of yours that you deleted stays away, and is named' '[ $c1 = 0 ] && [ $code = 0 ] && [ ! -e "$p/docs/decisions.md" ] && [ "$(under "Deleted by you" | grep -c "decisions.md\|settings.json")" = 2 ]'
sed '/ .claude\/settings.json$/d' "$p/.claude/skills/lean/installed.txt" > "$box/t"; cat "$box/t" > "$p/.claude/skills/lean/installed.txt"; run_from "$new" "$p"
ok 'the way back that it names works' '[ -s "$p/.claude/settings.json" ] && [ ! -e "$p/docs/decisions.md" ]'

# The models
printf 'STRONG=model-one\nLIGHT=model-two\n' > "$p/.claude/skills/lean/models.conf"; printf 'mine too\nmodel: new-light\n' >> "$p/.claude/agents/lean-runner.md"
cp "$p/.claude/agents/lean-runner.md" "$box/runner"; run_from "$new" "$p" --update
ok 'models: your own models.conf wins' 'grep -q "^STRONG=model-one$" "$p/.claude/skills/lean/models.conf" && grep -q "^model: model-one$" "$p/.claude/agents/lean-reviewer.md"'
ok 'models: a role you changed gets the new name, and nothing else' '[ "$(awk "/^model: new-light/ && ++n == 1 { print \"model: model-two\"; next } { print }" "$box/runner")" = "$(cat "$p/.claude/agents/lean-runner.md")" ]'
rm "$p/.claude/agents/lean-reviewer.md"; run_from "$new" "$p"; echo 'mine' >> "$p/.claude/agents/lean-reviewer.md"; printf 'STRONG=model-three\nLIGHT=model-two\n' > "$p/.claude/skills/lean/models.conf"; run_from "$new" "$p" --update
ok 'models: also in a role that was put back, and then changed' 'grep -q "^model: model-three$" "$p/.claude/agents/lean-reviewer.md" && [ "$(tail -n 1 "$p/.claude/agents/lean-reviewer.md")" = mine ]'
repo own2; run "$p"; f="$p/.claude/agents/lean-reviewer.md"; { sed 's/^model: .*/model: inherit/' "$f"; echo "model: $strong"; } > "$box/t"; cat "$box/t" > "$f"
printf 'STRONG=own-strong\nLIGHT=own-light\n' > "$p/.claude/skills/lean/models.conf"; run_from "$new" "$p" --update
ok 'models: a model you set in the role itself stays, and so does an example further down' 'cmp -s "$box/t" "$f" && ! said "only its model"'
ok 'models: your own models.conf stays when a new one comes, and is not listed as changed' 'grep -q "^STRONG=own-strong$" "$p/.claude/skills/lean/models.conf" && ! under "Changed by you" | grep -q models.conf'
f="$p/.claude/skills/lean/brief.md"; echo mine >> "$f"; cp "$here/skills/lean/brief.md" "$f"; run "$p"; run_from "$new" "$p" --update
ok 'update: a file you put back to the stock version updates again' 'grep -q "a new line" "$f"'

repo crlf; run "$p"; for f in "$p"/.claude/skills/lean/*.md "$p"/.claude/agents/*.md; do awk '{ printf "%s\r\n", $0 }' "$f" > "$box/t" && cat "$box/t" > "$f"; done; before=$(sum "$p"); run "$p" --update
ok 'Windows line ends are not a change' '[ "$before" = "$(sum "$p")" ] && ! said "(yours"'
f="$p/.claude/agents/lean-reviewer.md"; printf 'mine\r\n' >> "$f"; run_from "$new" "$p" --update --guard
ok 'Windows line ends: a role you changed gets its model and the guard, with the same line ends' 'grep -qF "model: new-strong[1m]" "$f" && grep -q only-work-dir.sh "$f" && [ "$(tr -cd "\r" < "$f" | wc -c)" = "$(wc -l < "$f")" ]'

# When something goes wrong halfway
half="$box/half"; cp -R "$new" "$half"; rm "$half/templates/settings.json"; repo half1; run_from "$half" "$p"
ok 'a file missing from the clone: it says so, and writes no empty file' '[ $code = 1 ] && said "missing" && said "stopped halfway" && [ "$(find "$p" -path "$p/.git" -prune -o -type f -size 0 -print)" = "" ] && [ ! -e "$p/.claude/settings.json" ]'
run_from "$new" "$p"; ok 'then a whole clone: it goes on from there' '[ $code = 0 ] && [ -s "$p/.claude/settings.json" ] && said "Type:  /lean setup"'
mkdir "$box/bin"; cat > "$box/bin/sed" <<'STUB'
#!/bin/bash
for last; do :; done
case "$1 $last" in "-e "*"$FAIL") head -c 200 "$last"; exit 1 ;; esac
PATH=${PATH#*:} exec sed "$@"
STUB
chmod +x "$box/bin/sed"
repo half2; run "$p" --guard; before=$(sum "$p"); FAIL='' PATH="$box/bin:$PATH" run_from "$new" "$p" --update
ok 'a tool that fails halfway through a file: the old file stays whole' '[ $code = 1 ] && said "could not be written" && [ "$before" = "$(sum "$p")" ]'
before=$(cksum < "$p/.claude/agents/lean-reviewer.md"); FAIL=lean-reviewer.md PATH="$box/bin:$PATH" run_from "$new" "$p" --update
ok 'the same for a role with the guard' '[ $code = 1 ] && said "could not be written: .claude/agents/lean-reviewer.md" && [ "$before" = "$(cksum < "$p/.claude/agents/lean-reviewer.md")" ]'

# 5. The write guard, with this computer's tools and without jq
repo guard; run "$p"; run "$p" --guard; guarded=$p; hook="$p/.claude/hooks/only-work-dir.sh"
ok 'guard: the hook is in both roles, once, inside the frontmatter' '[ "$(for r in reviewer verifier; do awk "/^---/ {n++} /only-work-dir/ {print n}" "$p/.claude/agents/lean-$r.md"; done | tr -d "\n")" = 11 ]'
ok 'guard: it keeps Unix line ends' '[ "$(git -C "$p" check-attr eol .claude/hooks/only-work-dir.sh | sed "s/.*: //")" = lf ]'
run_from "$new" "$p" --update
ok 'guard: after an update it is still there, and new' 'grep -q "a new line" "$hook" && grep -q only-work-dir.sh "$p/.claude/agents/lean-reviewer.md" && grep -qF "new-strong[1m]" "$p/.claude/agents/lean-reviewer.md"'
echo '# mine' >> "$hook"; run "$p" --update; rm "$hook"; run "$p" --update
ok 'guard: deleting the hook to take the new version keeps the guard' '[ -s "$hook" ] && [ "$(grep -l only-work-dir.sh "$p"/.claude/agents/*.md | wc -l | tr -d " ")" = 2 ]'
repo guard2; run "$p"; a="$p/.claude/agents"; echo 'mine' >> "$a/lean-reviewer.md"; cp "$a/lean-reviewer.md" "$box/t"; printf -- '---\nname: lean-verifier\nhooks:\n  Stop: []\n---\nmine\n' > "$a/lean-verifier.md"; run_from "$new" "$p" --guard
ok 'guard: a role you changed gets six lines more, and nothing else' '[ "$(diff "$box/t" "$a/lean-reviewer.md" | grep -c "^>")" = 6 ] && [ "$(diff "$box/t" "$a/lean-reviewer.md" | grep -c "^<")" = 0 ] && grep -q only-work-dir.sh "$a/lean-reviewer.md"'
ok 'guard: a role with hooks of its own is named as not guarded' 'under "NOT guarded" | grep -q lean-verifier.md && ! grep -q only-work-dir.sh "$a/lean-verifier.md"'
ok 'guard alone brings no new version of a role' '! grep -q "a new line" "$a/lean-developer.md"'
printf 'RIFF\r\nx' > "$p/.claude/hooks/ding.wav"; git -C "$p" add .claude/hooks 2>/dev/null
ok 'guard: a binary file beside the hook is stored as it is' '[ "$(git -C "$p" cat-file -p :.claude/hooks/ding.wav | cksum)" = "$(cksum < "$p/.claude/hooks/ding.wav")" ]'
repo guard3; run "$p"; a="$p/.claude/agents"; awk '/^---$/ && ++n == 2 { print "--- "; next } { print }' "$a/lean-reviewer.md" > "$box/t"; cat "$box/t" > "$a/lean-reviewer.md"
{ printf '\357\273\277'; cat "$a/lean-verifier.md"; echo mine; } > "$box/t"; cat "$box/t" > "$a/lean-verifier.md"; run "$p" --guard
ok 'guard: a space after ---, or a mark at the start of the file, is no problem' '[ "$(grep -l only-work-dir.sh "$a"/*.md | wc -l | tr -d " ")" = 2 ] && ! said "NOT guarded"'
rm "$p/.claude/hooks/only-work-dir.sh"; sed '/only-work-dir.sh$/d' "$p/.claude/skills/lean/installed.txt" > "$box/t"; cat "$box/t" > "$p/.claude/skills/lean/installed.txt"; rm "$a"/lean-*er.md; run "$p" --update
ok 'guard: it can be taken off again' '[ $code = 0 ] && [ -s "$a/lean-reviewer.md" ] && ! grep -rq only-work-dir.sh "$p/.claude/agents" && [ ! -e "$p/.claude/hooks/only-work-dir.sh" ]'
hook="$guarded/.claude/hooks/only-work-dir.sh"
try() { printf '%s' "$2" | CLAUDE_PROJECT_DIR="$1" bash "$hook" 2>/dev/null; }
try2() { printf '%s' "$2" | (command() { [ "$2" = jq ] && return 1; builtin command "$@"; }; CLAUDE_PROJECT_DIR="$1"; . "$hook") 2>/dev/null; }   # as without jq
for t in try try2; do
  ok "guard ($t): work/ is allowed" '$t /p/x "{\"tool_input\":{\"file_path\":\"/p/x/work/a/R1.md\",\"content\":\"say \\\"file_path\\\": \\\"/etc/x\\\"\"}}"'
  ok "guard ($t): a Windows path is allowed" '$t "C:\\p\\x" "{\"tool_input\":{\"file_path\":\"C:\\\\p\\\\x\\\\work\\\\a.md\"}}"'
  ok "guard ($t): source is refused" '! $t /p/x "{\"tool_input\":{\"file_path\":\"/p/x/src/a.js\",\"content\":\"\"}}"'
  ok "guard ($t): work/../ is refused" '! $t /p/x "{\"tool_input\":{\"file_path\":\"/p/x/work/../src/a.js\"}}"'
  ok "guard ($t): another folder is refused" '! $t /p/x "{\"tool_input\":{\"file_path\":\"/q/work/a.md\"}}"'
  ok "guard ($t): a folder whose name only starts the same is refused" '! $t /p/x "{\"tool_input\":{\"file_path\":\"/p/xy/work/a.md\"}}"'
  case "${OSTYPE:-}" in msys*|cygwin*|darwin*) ok "guard ($t): another letter case is allowed" '$t /p/X "{\"tool_input\":{\"file_path\":\"/P/x/work/a.md\"}}"' ;; esac
  if [ $links = 1 ]; then
    mkdir -p "$box/real/work"; [ -L "$box/way" ] || ln -s "$box/real" "$box/way"; real=$(cd "$box/real" && pwd -P)
    ok "guard ($t): the project reached through a link is allowed" '$t "$box/way" "{\"tool_input\":{\"file_path\":\"$real/work/a.md\"}}"'
  fi
done

# 6. Lane mode's files come only when asked for, and follow the models
repo lane; run "$p" --lane; echo '# mine' >> "$p/wf/config.sh"
ok 'lane: the files are there' 'grep -qF "own('"'"'$strong'"'"')" "$p/.claude/workflows/lane.js" && [ "$(cd "$p/wf" && for f in doctor statusline wf-command risk-check.sh config.sh .gitattributes; do [ -s $f ] || echo $f; done)" = "" ]'
ok 'lane: every script keeps Unix line ends, also the five you write yourself' '[ "$(cd "$p" && git check-attr eol wf/doctor wf/statusline wf/wf-command wf/risk-check.sh wf/config.sh wf/gate wf/state wf/status wf/lane wf/resume | grep -c ": lf$")" = 10 ]'
rm "$p/.claude/workflows/lane.js"; run_from "$new" "$p" --update
ok 'lane: an update without --lane brings the new model, and keeps your config.sh' 'grep -qF "new-strong[1m]" "$p/.claude/workflows/lane.js" && grep -q "^# mine$" "$p/wf/config.sh"'
mkdir -p "$box/ws"; git -C "$box" init -q ws/api; git -C "$box" init -q ws/web; run "$box/ws" --lane
ok 'several repos in one folder: refused, and it says what to do' '[ $code = 1 ] && [ ! -e "$box/ws/.claude" ] && said "several repos"'
git -C "$box/ws" init -q; printf 'api/\nweb/\n' > "$box/ws/.gitignore"; git -C "$box/ws" add .gitignore; git -C "$box/ws" -c user.name=t -c user.email=t@example.com commit -qm start; run "$box/ws" --lane
ok 'several repos in one folder: works once that folder is a repo' '[ $code = 0 ] && [ -s "$box/ws/.claude/workflows/lane.js" ] && [ "$(git -C "$box/ws" status --short | grep -c "api\|web")" = 0 ]'

# 7. It stops before the first change
no() { local what=$1; shift; before=$(sum "$p"; cd "$p" && find . -path ./.git -prune -o -print | sort); run_from "$@"; ok "refused, nothing written: $what" '[ $code = 1 ] && [ "$before" = "$(sum "$p"; cd "$p" && find . -path ./.git -prune -o -print | sort)" ] && said "Nothing was changed" && ! said "halfway"'; }
p="$box/plain"; mkdir "$p"; no 'not a repo' "$here" "$p"
repo sub; p="$p/inner"; mkdir "$p"; no 'a folder inside a repo' "$here" "$p"
repo w1; mkdir "$p/work"; echo x > "$p/work/f"; git -C "$p" add work; no 'its own work/ in git' "$here" "$p"
repo w2; mkdir "$p/work"; echo x > "$p/work/f"; no 'its own work/, not in git yet' "$here" "$p"
repo w3; mkdir "$p/Work"; echo x > "$p/Work/f"; no 'its own Work/, with a capital' "$here" "$p"
for d in .claude docs work .claude/agents .claude/rules .claude/skills/lean .claude/hooks .claude/workflows wf; do
  repo "f-${d//\//-}"; mkdir -p "$(dirname "$p/$d")"; echo x > "$p/$d"; no "a file named $d" "$here" "$p" --guard --lane
done
repo u16; printf '\377\376#\000' > "$p/.gitignore"; no 'a .gitignore in UTF-16' "$here" "$p"
repo igdir; mkdir "$p/.gitignore"; no 'a folder named .gitignore' "$here" "$p"; ok 'a folder named .gitignore: it says why' 'said "needs one line in it"'
repo dub; GIT_TEST_ASSUME_DIFFERENT_OWNER=1 run "$p"; ok "refused: git's own reason is shown" '[ $code = 1 ] && said "dubious ownership" && ! said "git init" && [ ! -e "$p/.claude" ]'
mkdir "$box/german"; cat > "$box/german/git" <<'STUB'
#!/bin/bash
if [ "${LC_ALL:-}" != C ]; then echo "Schwerwiegend: Kein Git-Repository" >&2; exit 128; fi
PATH=${PATH#*:} exec git "$@"
STUB
chmod +x "$box/german/git"; p="$box/plain"; PATH="$box/german:$PATH" run "$p"; ok 'refused: not a repo, with git in another language' 'said "git init"'
bad="$box/bad"; cp -R "$here" "$bad"; printf 'STRONG=a|b\nLIGHT=x\n' > "$bad/models.conf"; repo m1; no 'a model name that cannot be one' "$bad" "$p"
repo m2; run "$p"; no 'a wrong model name in the new version' "$bad" "$p" --update
printf 'STRONG=x\nLIGHT=\n' > "$p/.claude/skills/lean/models.conf"; no "a missing model name in the project's own models.conf" "$new" "$p" --update
repo home; HOME="$box/../${box##*/}/home" no 'the home folder, however it is written' "$here" "$p"; ok 'the home folder: it says why' 'said "home folder"'
if [ $links = 1 ]; then
  repo l1; ln -s nowhere "$p/docs"; no 'a broken link named docs' "$here" "$p"
  before=$(sum "$new"); run_from "$new" "$new/."; c1=$code; ln -s "$new" "$box/again"; run_from "$new" "$box/again"; ok "refused: the workflow's own folder, through a link too" '[ $c1 = 2 ] && [ $code = 2 ] && [ "$before" = "$(sum "$new")" ]'
fi
run "$box/nowhere"; ok 'refused: no such folder' '[ $code = 2 ]'
repo opt; run "$p" --updat; ok 'refused: a mistyped option' '[ $code = 2 ] && [ ! -e "$p/.claude" ]'
run "$p" "$box/own"; ok 'refused: two folders' '[ $code = 2 ] && [ ! -e "$p/.claude" ]'

# 8. The sample wait in SKILL.md: its exit code says whether the job is done
w=$(sed -n 's/.*`\((for i in .*)\)`.*/\1/p' "$here/skills/lean/SKILL.md" | sed 's/seq 180/seq 2/; s/sleep 10/sleep 0/')
ok 'the sample wait: 0 when it is done, 1 when it gave up' '[ -n "$w" ] && bash -c "${w/<check>/true}" && ! bash -c "${w/<check>/false}"'

# 9. Small things
repo agents; mkdir "$p/api"; echo '# Our rules' > "$p/AGENTS.md"; echo '# The api' > "$p/api/AGENTS.md"; run "$p"
ok 'a project with only AGENTS.md files: no CLAUDE.md, which would hide them' '[ $code = 0 ] && [ "$(find "$p" -name "CLAUDE*")" = "" ] && [ -s "$p/$rules" ]'
repo ign; echo '.claude/' > "$p/.gitignore"; run "$p"; ok 'a project that ignores .claude/: it says so' '[ $code = 0 ] && said "git ignores .claude/"'
repo mine; echo 'work' >> "$p/.git/info/exclude"; run "$p"; ok 'work/ ignored on this computer only: the project gets the line too' 'grep -qx "/work/" "$p/.gitignore"'
repo used; run "$p"; echo x > "$p/work/plan.md"; rm "$p/.claude/skills/lean/installed.txt"; run "$p" --update; ok 'a lost installed.txt: its own work/ is no reason to stop' '[ $code = 0 ]'
repo late; run "$p" --update; ok 'a first run with --update: it still says what to do next' 'said "Type:  /lean setup"'
sed '/^Status: not filled in/d' "$p/.claude/workflow.config.md" > "$box/t"; cat "$box/t" > "$p/.claude/workflow.config.md"; run_from "$new" "$p" --update; ok 'once it is set up: no first steps again' '[ $code = 0 ] && ! said "Type:  /lean setup" && said "Start a new Claude Code session"'
run --help; ok 'help: only the help' '[ $code = 0 ] && ! said "set -eu" && said "--lane" && said "setup.ps1"'
repo cd; (cd "$box" && CDPATH=. bash new/setup.sh cd > "$box/out" 2>&1); code=$?; ok 'works with CDPATH set' '[ $code = 0 ] && [ -s "$p/$rules" ]'
repo mode; run "$p" --lane; chmod +x "$p/wf/doctor"; echo '# a new line' >> "$new/lane/wf/doctor"; run_from "$new" "$p" --update; ok 'a script you made executable stays so' '[ -x "$p/wf/doctor" ] && grep -q "a new line" "$p/wf/doctor"'
if [ $links = 1 ]; then
  repo ln; run "$p"; mkdir "$box/shared"; mv "$p/.claude/agents/lean-developer.md" "$box/shared/dev.md"; ln -s "$box/shared/dev.md" "$p/.claude/agents/lean-developer.md"; run_from "$new" "$p" --update
  ok 'links: a role that is a link stays one, and its file is updated' '[ -L "$p/.claude/agents/lean-developer.md" ] && grep -q "a new line" "$box/shared/dev.md"'
  repo ln2; mkdir "$p/.claude"; ln -s ../outside.json "$p/.claude/settings.json"; run "$p"
  ok 'links: nothing is written through a broken one' '[ $code = 0 ] && [ ! -e "$p/outside.json" ] && [ -L "$p/.claude/settings.json" ]'
fi
if command -v powershell >/dev/null 2>&1 && command -v cygpath >/dev/null 2>&1; then
  repo 'ps 1'; w=$(cygpath -w "$p"); powershell -NoProfile -ExecutionPolicy Bypass -Command "function git { git.exe @args }; & '$(cygpath -w "$here/setup.ps1")' '$w\\' --guard" > "$box/out" 2>&1
  ok 'setup.ps1: a path with a space and a \ at its end, and a git function in the profile' '[ -s "$p/.claude/hooks/only-work-dir.sh" ]'
  repo 'ps 2'; MSYS_NO_PATHCONV=1 powershell -NoProfile -ExecutionPolicy Bypass -File "$(cygpath -w "$here/setup.ps1")" "$(cygpath -w "$p")\\" > "$box/out" 2>&1
  ok 'setup.ps1 with -File: the same' '[ -s "$p/$rules" ]'
fi

# A project from before the skill: the documents lay in .claude/workflow/
repo moved; run "$p"; mkdir "$p/.claude/workflow"; mv "$p"/.claude/skills/lean/* "$p/.claude/workflow/"; rm -r "$p/.claude/skills"; mv "$p/.claude/workflow/SKILL.md" "$p/.claude/workflow/workflow.md"
sed 's#skills/lean/SKILL.md#workflow/workflow.md#; s#skills/lean/#workflow/#' "$p/.claude/workflow/installed.txt" > "$box/t"; cat "$box/t" > "$p/.claude/workflow/installed.txt"
printf 'STRONG=own-strong\nLIGHT=own-light\n' > "$p/.claude/workflow/models.conf"; echo mine >> "$p/.claude/agents/lean-fixer.md"; run_from "$new" "$p"
ok 'an old install moves: the skill, the rules and the untouched roles are new, also without --update' '[ $code = 0 ] && [ -s "$p/.claude/skills/lean/SKILL.md" ] && grep -q "a new line" "$p/$rules" && grep -q "a new line" "$p/.claude/agents/lean-developer.md"'
ok 'an old install moves: your models.conf comes along' 'grep -q "^STRONG=own-strong$" "$p/.claude/skills/lean/models.conf" && grep -q "^model: own-strong$" "$p/.claude/agents/lean-reviewer.md"'
ok 'an old install moves: a role you changed stays, and is named' 'grep -q "^mine$" "$p/.claude/agents/lean-fixer.md" && under "Changed by you" | grep -q lean-fixer.md'
ok 'an old install moves: the old documents are named, not deleted' 'under "No longer part" | grep -q "workflow/workflow.md" && [ -s "$p/.claude/workflow/workflow.md" ]'
before=$(sum "$p"); run_from "$new" "$p" --update; ok 'an old install moves: the second run changes nothing' '[ "$before" = "$(sum "$p")" ]'
repo moved2; mkdir -p "$p/.claude/workflow" "$p/work/feature"; echo x > "$p/work/feature/plan.md"; echo '1-1 .claude/workflow/workflow.md' > "$p/.claude/workflow/installed.txt"; run "$p"
ok 'an old install without a rules file, but with a used work/, moves too' '[ $code = 0 ] && [ -s "$p/$rules" ] && [ -s "$p/work/feature/plan.md" ]'
repo later; run "$p"; sed '/^Status: not filled in/d' "$p/.claude/workflow.config.md" > "$box/t"; cat "$box/t" > "$p/.claude/workflow.config.md"; run_from "$new" "$p" --update
ok 'after an update: it says to commit, and that the config was not changed' 'said "Commit these files to your main branch" && said "config and settings weren" && [ "$(cat "$box/t")" = "$(cat "$p/.claude/workflow.config.md")" ]'

echo; echo "$((n - fails)) of $n passed"; [ "$fails" = 0 ]
