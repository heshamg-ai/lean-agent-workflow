#!/usr/bin/env bash
# Puts the Lean Agent Workflow into a project.
#
#   bash setup.sh <project folder> [--update] [--guard] [--lane]
#
#   --update  bring the workflow's files up to date (a new version here, or a change in the project's models.conf)
#   --guard   add a hook that stops the reviewer and the verifier from writing outside work/ with the edit tools
#   --lane    also copy the files of lane mode (experimental, see skills/lean/lane-mode.md)
#
# It adds files, and one line to .gitignore. It never replaces a file of yours, nor one of its own that you changed.
# It remembers what it wrote in .claude/skills/lean/installed.txt. Works with bash 3.2 (macOS), Linux and Git Bash.
# On Windows: setup.ps1.
set -eu
unset CDPATH

usage() { echo "Usage: bash setup.sh <project folder> [--update] [--guard] [--lane]" >&2; exit 2; }
stop() { printf '%s\n' "$@" "Nothing was changed." >&2; exit 1; }

here=$(cd "$(dirname "$0")" && pwd)
target='' update=0 guard=0 lane=0
for a in "$@"; do
  case "$a" in
    --update) update=1 ;;
    --guard)  guard=1 ;;
    --lane)   lane=1 ;;
    -h|--help) sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    -*) echo "Unknown option: $a" >&2; usage ;;
    *) [ -z "$target" ] || { echo "Name one project folder only (put quotes around a path with spaces)." >&2; exit 2; }
       target=$a ;;
  esac
done
[ -n "$target" ] || usage
[ -d "$target" ] || { echo "No such folder: $target" >&2; exit 2; }
cd "$target"
target=$(pwd)
if [ "$target" -ef "$here" ]; then echo "Give your own project's folder, not this one." >&2; exit 2; fi

wf=.claude/skills/lean
list=$wf/installed.txt
before=.claude/workflow                          # where the first versions had their documents
rules=.claude/rules/lean-agent-workflow.md      # Claude Code gives this folder's files to every session and agent
hook=.claude/hooks/only-work-dir.sh

nl='
'
# The list has one line per file: the sum of what this script wrote, and the path. Two lines have "#model:" before the
# path instead: the model name last written into that role.
have=''; if [ -f "$list" ]; then have=$(tr -d '\r' < "$list")$nl
elif [ -f "$before/installed.txt" ]; then have=$(tr -d '\r' < "$before/installed.txt")$nl; update=1; fi     # a move is a whole update
recorded() { local r=${have%%" $1$nl"*}; if [ "$r" != "$have" ]; then printf '%s' "${r##*"$nl"}"; fi; }
sum() { LC_ALL=C tr -d '\r' | cksum | { read -r a b _; echo "$a-$b"; }; }     # the same with Windows line ends
sum_of() { if [ -f "$1" ]; then sum < "$1"; fi; }
is_mine() { [ -f "$1" ] && [ "$(recorded "$1")" = "$(sum_of "$1")" ]; }     # written by this script, and not changed since

# Once guarded, stay guarded, and the same for lane mode: also when only the file itself was deleted.
if [ -f "$hook" ] || [ -n "$(recorded "$hook")" ]; then guard=1; fi
if [ -f .claude/workflows/lane.js ] || [ -n "$(recorded .claude/workflows/lane.js)" ]; then lane=1; fi

# ---- Every check comes before the first change. ----

if [ "$target" -ef "${HOME:-/}" ]; then
  stop "This is your home folder. Agents and rules put here would reach every project of yours. Give one project's folder."
elif ! said=$(LC_ALL=C git rev-parse --show-toplevel 2>&1); then
  case "$said" in
    *"not a git repository"*) stop "Not a git repo: $target" \
      "The workflow needs git. Run 'git init' there and commit your project once, then run this again. Before that commit," \
      "look at 'git status': no file with secrets, and no downloaded packages." \
      "Does this folder hold several repos? Then do the same, with the names of those folders in its .gitignore." ;;
    *) stop "git can't read this folder. It says:" "$said" ;;
  esac
elif [ -n "$(git rev-parse --show-prefix)" ]; then
  stop "This is a folder inside a repo. Run this on the repo's top folder: $said"
elif ! git rev-parse -q --verify HEAD > /dev/null; then
  stop "This repo has no commit yet, and every review compares with one. Commit your project once, then run this again." \
    "Before that commit, look at 'git status': no file with secrets, and no downloaded packages."
fi

folders='. .claude .claude/agents .claude/rules .claude/skills .claude/skills/lean docs work'
[ "$guard" = 0 ] || folders="$folders .claude/hooks"
[ "$lane" = 0 ] || folders="$folders .claude/workflows wf"
for d in $folders; do
  if [ -d "$d" ]; then [ -w "$d" ] || stop "The folder $d can't be written to."
  elif [ -e "$d" ] || [ -L "$d" ]; then stop "There is a file or a broken link named $d here, and the workflow needs a folder with that name."; fi
done
if [ ! -f "$list" ] && [ ! -f "$before/installed.txt" ] && [ ! -f "$rules" ]; then
  mine=''
  for d in *; do case "$d" in [Ww][Oo][Rr][Kk]) mine=$(ls -A "$d" | head -n 1) ;; esac; done
  [ -n "$mine" ] || mine=$(git ls-files ':(icase)work' | head -n 1)
  [ -z "$mine" ] || stop "This project already has a folder named work/ with files in it. The workflow needs that name for its" \
    "own files, which git ignores. Rename yours first, then run this again."
fi
if [ -e .gitignore ] || [ -L .gitignore ]; then
  if [ ! -f .gitignore ] || [ ! -w .gitignore ]; then stop ".gitignore can't be written to. The workflow needs one line in it: /work/"; fi
  LC_ALL=C tr -d '\000' < .gitignore | cmp -s - .gitignore || stop ".gitignore is saved as UTF-16. Save it as UTF-8 first, then run this again."
fi

# The models. The project's own models.conf wins over the one here.
value() { tr -d '\r' < "$models" | sed -n "s/^$1=//p" | head -n 1 | sed 's/[[:space:]]*$//'; }
read_models() {
  STRONG=$(value STRONG) LIGHT=$(value LIGHT)
  for m in "$STRONG" "$LIGHT"; do
    case "$m" in
      ''|*[!]A-Za-z0-9._:@/[-]*) stop "$models must set STRONG= and LIGHT= to a model name each. This one can't be used: '$m'" ;;
    esac
  done
}
for models in "$here/models.conf" "$before/models.conf" "$wf/models.conf"; do if [ -f "$models" ]; then read_models; fi; done

# ---- Writing. Each file is made in $tmp first, and moved into place only when it is whole. ----

tmp=$wf/.tmp.$$ written=0
finish() {
  end=$?
  [ ! -f "$tmp" ] || rm -f "$tmp"
  [ "$end" = 0 ] || [ "$written" = 1 ] || echo "The setup stopped halfway. Put right what is said above, and run it again: it goes on from there." >&2
}
trap finish EXIT
broken() { echo "This could not be written: $1" >&2; exit 1; }

added='' kept='' changed='' gone='' unguarded='' known=$nl
note_added() { added="$added  + $1$nl"; }
note_kept()  { case "$added" in *"  + $1 "*) ;; *) kept="$kept  = $1$nl" ;; esac; }

write() {    # write <file> <command …>: the command's output becomes the file, if the command succeeded
  local to=$1; shift
  [ -d "${to%/*}" ] || mkdir -p "${to%/*}" || broken "$to"
  if ! "$@" > "$tmp" || [ ! -s "$tmp" ]; then broken "$to"; fi
  if [ -L "$to" ]; then cat "$tmp" > "$to" || broken "$to"
  else
    if [ -x "$to" ]; then chmod +x "$tmp"; fi
    mv -f "$tmp" "$to" || broken "$to"
  fi
}
record() {   # record <file> [<value>]: the value is the file's sum, unless one is given
  local new="${2:-$(sum_of "$1")} $1$nl" was; was=$(recorded "$1")
  if [ -n "$was" ]; then was="$was $1$nl"; have=${have%%"$was"*}${have#*"$was"}; fi
  have=$have$new; write "$list" printf '%s' "$have"
}

# BINMODE: without it, the awk of Git for Windows drops Windows line ends. Other awks ignore it.
guarded() {   # a role, with the write guard at the end of its frontmatter
  LC_ALL=C awk -v BINMODE=3 '
    /^(\357\273\277)?---[ \t]*\r?$/ && ++n == 2 {
      cr = /\r$/ ? "\r" : ""
      print "hooks:" cr
      print "  PreToolUse:" cr
      print "    - matcher: \"Edit|Write\"" cr
      print "      hooks:" cr
      print "        - type: command" cr
      print "          command: '"'"'bash \"${CLAUDE_PROJECT_DIR}/.claude/hooks/only-work-dir.sh\"'"'"'" cr
    }
    { print }' "$@"
}
fill() { LC_ALL=C sed -e "s|@STRONG@|$STRONG|g" -e "s|@LIGHT@|$LIGHT|g" "$1"; }
render() (    # a file from here, with the model names, and with the guard if it is a guarded role
  set -o pipefail
  [ -s "$1" ] || { echo "This is missing from the workflow's own folder, get it again: $1" >&2; exit 1; }
  case "$guard $1" in
    "1 "*/agents/lean-reviewer.md|"1 "*/agents/lean-verifier.md) fill "$1" | guarded ;;
    *) fill "$1" ;;
  esac
)
model_in() { LC_ALL=C awk '{ sub(/\r$/, ""); sub(/^\357\273\277/, "") } /^---[ \t]*$/ { n++ } n == 1 && sub(/^model: */, "") { print; n = 9 }' "$1"; }
remodel() {   # remodel <old> <new> <file>
  LC_ALL=C awk -v BINMODE=3 -v a="$1" -v b="$2" '
    { l = $0; cr = sub(/\r$/, "", l) ? "\r" : ""; sub(/^\357\273\277/, "", l) } l ~ /^---[ \t]*$/ { n++ }
    n == 1 && l == "model: " a { print "model: " b cr; next } { print }' "$3"
}

# seed <source> <place>: a file that is yours from then on. Written once: if you delete it, it stays away.
seed() {
  known="$known$2$nl"
  if [ -e "$2" ] || [ -L "$2" ]; then note_kept "$2"
  elif [ -n "$(recorded "$2")" ]; then gone="$gone  - $2$nl"
  else write "$2" render "$1"; record "$2"; note_added "$2"; fi
}
# put <source> <place>: a file of the workflow. --update brings it up to date, unless you changed it.
put() {
  known="$known$2$nl"
  if [ ! -e "$2" ] && [ ! -L "$2" ]; then
    write "$2" render "$1"; record "$2"; note_added "$2"; return 0
  fi
  local new; new=$(render "$1" | sum)
  if [ "$new" = "$(sum_of "$2")" ]; then is_mine "$2" || record "$2"; note_kept "$2"
  elif [ "$update" = 0 ]; then note_kept "$2"
  elif is_mine "$2"; then write "$2" render "$1"; record "$2"; note_added "$2 (updated)"
  elif [ "$2" = "$wf/models.conf" ]; then note_kept "$2"
  elif [ -z "$(recorded "$2")" ]; then note_kept "$2 (not written by this setup)"
  elif [ "$(recorded "$2")" = "$new" ]; then note_kept "$2 (yours; there is no newer version)"
  else changed="$changed  ! $2$nl"; fi
}

mkdir -p "$wf" work

if [ ! -e "$wf/models.conf" ] && [ -f "$before/models.conf" ] && ! is_mine "$before/models.conf"; then
  write "$wf/models.conf" cat "$before/models.conf"; note_added "$wf/models.conf (yours, from $before/)"
fi
put "$here/models.conf" "$wf/models.conf"
models=$wf/models.conf
read_models
put "$here/templates/rules.md" "$rules"
for f in "$here"/skills/lean/*.md; do put "$f" "$wf/$(basename "$f")"; done
put "$here/templates/settings.json" "$wf/settings.example.json"
put "$here/templates/workflow.config.md" "$wf/workflow.config.example.md"
if [ "$guard" = 1 ]; then
  put "$here/templates/hooks/only-work-dir.sh" "$hook"
  put "$here/templates/hooks/gitattributes" .claude/hooks/.gitattributes
fi
for r in developer reviewer verifier fixer runner; do
  to=".claude/agents/lean-$r.md"
  case "$guard $r" in
    "1 reviewer"|"1 verifier")   # a role that is there without the guard gets it, also when you changed the role
      if [ -f "$to" ] && ! grep -q only-work-dir.sh "$to"; then
        if grep -q '^hooks:' "$to" || ! guarded "$to" | grep only-work-dir.sh > /dev/null; then unguarded="$unguarded  ! $to$nl"
        else
          was=0; if is_mine "$to"; then was=1; fi
          write "$to" guarded "$to"; note_added "$to (the write guard)"
          if [ "$was" = 1 ]; then record "$to"; fi
        fi
      fi ;;
  esac
  put "$here/templates/agents/lean-$r.md" "$to"
  # A role you changed keeps your changes. Its model follows models.conf, unless you changed that line too.
  case "$r" in reviewer) m=$STRONG ;; runner) m=$LIGHT ;; *) continue ;; esac
  [ -f "$to" ] || continue
  now=$(model_in "$to"); was=$(recorded "#model:$to")
  if is_mine "$to"; then [ "$now" = "$was" ] || record "#model:$to" "$now"
  elif [ "$update" = 1 ] && [ -n "$was" ] && [ "$was" != "$m" ] && [ "$now" = "$was" ]; then
    write "$to" remodel "$was" "$m" "$to"; record "#model:$to" "$m"
    note_added "$to (only its model: $was -> $m)"
  fi
done
if [ "$lane" = 1 ]; then
  put "$here/lane/lane.js" .claude/workflows/lane.js
  for f in doctor statusline wf-command risk-check.sh; do put "$here/lane/wf/$f" "wf/$f"; done
  put "$here/lane/wf/gitattributes" wf/.gitattributes
  seed "$here/lane/wf/config.sh" wf/config.sh
fi

seed "$here/templates/workflow.config.md" .claude/workflow.config.md
seed "$here/templates/decisions.md" docs/decisions.md
settings=new; if [ -f .claude/settings.json ]; then settings=kept; fi
seed "$here/templates/settings.json" .claude/settings.json

# work/ must be ignored by the project's own .gitignore: a rule on this computer only doesn't reach other copies.
case "$(git check-ignore -v work/x || true)" in
  .gitignore:*) ;;
  *) if [ -s .gitignore ] && [ -n "$(tail -c 1 .gitignore)" ]; then echo >> .gitignore; fi
     echo '/work/' >> .gitignore || broken .gitignore
     note_added ".gitignore (the line /work/)" ;;
esac

old=''
if [ "$update" = 1 ]; then
  while IFS= read -r f; do
    f=${f#* }
    case "$f" in ''|'#'*) continue ;; esac
    case "$known" in *"$nl$f$nl"*) ;; *) if [ -e "$f" ]; then old="$old  ? $f$nl"; fi ;; esac
  done <<< "$have"
fi

written=1
say() { [ -z "$2" ] || printf '\n%s\n%s' "$1" "$2"; }
echo "Lean Agent Workflow: $target"
say "Added:" "$added"
say "Already there, not touched:" "$kept"
say "Deleted by you, so not put back. To get one back, take its line out of $list and run this again:" "$gone"
say "Changed by you, so not updated. To take the new version, delete your file and run this again (don't copy it by hand):" "$changed"
say "No longer part of the workflow. Delete them if you don't use them:" "$old"
say "NOT guarded, because of hooks of their own or an unusual first part. Add $hook there yourself:" "$unguarded"
if git check-ignore -q "$rules"; then
  echo; echo "NOTE: git ignores .claude/ in this project. The workflow works here, but its files can't be committed, so"
  echo "another copy of the project won't have them. To share them, take .claude/ out of the ignore rules."
fi
if [ "$settings" = kept ] && ! grep -q 'git push' .claude/settings.json; then
  echo; echo "Your .claude/settings.json was kept. /lean setup will offer you the lines to add."
fi
if ! grep -q '^Status: not filled in' .claude/workflow.config.md 2>/dev/null; then    # it was set up before
  if [ -n "$added" ]; then
    echo; echo "Done. Commit these files to your main branch before the next task. Start a new Claude Code session, so it reads them."
    [ "$update" = 0 ] || echo "Your config and settings weren't changed. Ask Claude to compare them with the example files in $wf/."
  fi
  exit 0
fi
cat <<'NEXT'

Nothing was committed. Next:
1. Start a new Claude Code session in the project:  claude --permission-mode acceptEdits
   If it asks whether you trust the folder, say yes: some of the project's settings count only in a trusted folder.
2. Type:  /lean setup
NEXT
