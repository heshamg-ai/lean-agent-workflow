#!/bin/bash
# Reviewers and verifiers may write only under the project's work/ folder (Write and Edit tools).
# Uses jq when it is there, and plain sed when it isn't.
in=$(cat)
field() {   # the text value of a key in the hook's JSON
  if command -v jq >/dev/null 2>&1; then
    printf '%s' "$in" | jq -r --arg k "$1" '.tool_input[$k] // .[$k] // empty'
  else
    printf '%s' "$in" | tr -d '\n\r' | sed -nE 's/.*"'"$1"'"[[:space:]]*:[[:space:]]*"(([^"\\]|\\.)*)".*/\1/p' | sed 's/\\\\/\\/g; s/\\"/"/g'
  fi
}
norm() {   # backslashes to slashes, and C:/x to /c/x, so Windows and Git Bash paths compare
  local x=${1//\\//}
  case "$x" in [A-Za-z]:/*) x="/$(printf '%s' "${x%%:*}" | tr '[:upper:]' '[:lower:]')/${x#?:/}" ;; esac
  printf '%s' "$x"
}
p=$(norm "$(field file_path)")
root=$(norm "${CLAUDE_PROJECT_DIR:-$(field cwd)}")
inside() {   # the path without the project's folder, if it starts with it
  local r=$1 q=$p
  case "${OSTYPE:-}" in msys*|cygwin*|darwin*) r=$(printf '%s' "$r" | tr '[:upper:]' '[:lower:]'); q=$(printf '%s' "$q" | tr '[:upper:]' '[:lower:]') ;; esac
  case "$q" in "$r"/*) p=${p:$((${#r} + 1))} ;; *) return 1 ;; esac
}
inside "$root" || inside "$(cd "$root" 2>/dev/null && pwd -P)" || true
case "$p" in
  */../*|../*) ;;
  work/*) exit 0 ;;
esac
echo "Reviewers and verifiers write only under work/ in the project." >&2
exit 2
