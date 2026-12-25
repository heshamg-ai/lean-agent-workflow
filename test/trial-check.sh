#!/usr/bin/env bash
# test/trial-check.sh <project> <feature>: did a finished run keep to the workflow?
# It reads the run's files and git, runs nothing of the project, and calls no model.
set -u
p=${1:?the project folder}; f=${2:?the feature}; w="$p/work/$f"; bad=0
check() { local what=$1; shift; if "$@" > /dev/null 2>&1; then echo "ok     $what"; else echo "WRONG  $what"; bad=1; fi; }
none_open() { ! sed -n '/^#* *Open/,/^#* *To confirm/p' "$w/backlog.md" | grep -qE '^[-* ]*[A-Za-z0-9_-]+-(R[0-9]+|OUT|LOOK)-[0-9]+ *\|'; }
review_line='^[0-9]+ defects?: [0-9]+ critical, [0-9]+ high, [0-9]+ medium, [0-9]+ low'
main=$(git -C "$p" rev-parse --verify -q main || git -C "$p" rev-parse --verify -q master)

check "plan.md is there" test -s "$w/plan.md"
check "every package in plan.md is done" bash -c "r=\$(grep -E '^\| *[^ a-zA-Z0-9]*[a-z0-9_-]+-[a-z]+[^ a-zA-Z0-9]* *\|' '$w/plan.md') && ! printf '%s\n' \"\$r\" | grep -qvE '\| *[^ a-z]*done[^ a-z]* *\|'"
for s in "$w"/*/status.md; do
  k=$(basename "$(dirname "$s")")
  check "$k: has a brief" test -s "$w/$k/brief.md"
  check "$k: its gate was green" grep -qE '\| *(step )?(3 )?gate *\| *green' "$s"
  check "$k: its last step is done" bash -c "tail -1 '$s' | grep -qE '\| *(step )?6[ |].*done'"
  last=$(ls "$w/$k"/R[0-9].md 2>/dev/null | tail -1)
  check "$k: a review whose first line can be read" bash -c "test -n '$last' && head -1 '$last' | grep -qE '$review_line'"
  check "$k: nothing blocking is left in its last review" bash -c "head -1 '$last' | grep -qE ' 0 critical, 0 high, 0 medium'"
done
for n in 7.1 7.2 7.3 7.4 7.5 7.6; do check "step $n has its line in status.md" grep -qE "\| *(step )?$n[ |]" "$w/status.md"; done
check "the outside review's first line can be read" bash -c "head -1 '$w/outside-review.md' | grep -qE '$review_line'"
check "backlog.md has nothing open" none_open
check "the work is on its branch, and main did not move" bash -c "[ \"\$(git -C '$p' rev-parse --abbrev-ref HEAD)\" = 'feature/$f' ] && git -C '$p' merge-base --is-ancestor '$main' HEAD && [ '$main' != \"\$(git -C '$p' rev-parse HEAD)\" ]"
check "nothing is left uncommitted" bash -c "git -C '$p' rev-parse -q --verify HEAD && test -z \"\$(git -C '$p' status --porcelain)\""
[ $bad = 0 ] && echo "The run kept to the workflow." || echo "The run did not keep to the workflow: see the lines marked WRONG."
exit $bad
