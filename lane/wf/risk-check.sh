# Gate step 7, the risk check. Needs REPO (the repo folder), BASE (the package's start, from --base), and from
# wf/config.sh: RISK_PATHS, RISK_CODE (git :(glob) pathspecs) and RISK_CONTENT (an extended regex, any case).
specs=(); for p in "${RISK_PATHS[@]}"; do specs+=(":(glob)$p"); done
if [ ${#specs[@]} -gt 0 ]; then
  files=$(git -C "$REPO" diff --no-ext-diff --name-only "$BASE" HEAD -- "${specs[@]}")
  if [ -n "$files" ]; then echo "RISK: $(echo $files)"; fi
fi
specs=(); for p in "${RISK_CODE[@]}"; do specs+=(":(glob)$p"); done
if [ ${#specs[@]} -gt 0 ] && [ -n "$RISK_CONTENT" ]; then
  git -C "$REPO" diff --no-ext-diff --no-color -U0 "$BASE" HEAD -- "${specs[@]}" \
    | RE="$RISK_CONTENT" awk '
        /^diff --git /   { f = substr($4, 3); next }
        /^(\+\+\+|---) / { next }
        /^[+-]/ {
          line = substr($0, 2)
          if (line ~ /^[ \t]*(\/\/|\/\*|\*|#([^[]|$))/) next      # comment lines; #[...] attributes stay
          if (tolower(line) ~ tolower(ENVIRON["RE"])) print "RISK: permission check changed in " f
        }' \
    | sort -u
fi
