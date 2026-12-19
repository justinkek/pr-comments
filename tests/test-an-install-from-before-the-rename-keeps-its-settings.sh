#!/usr/bin/env bash

built="${PR_WATCHER_BUILT:?run this through tests/run-tests}"
hook="$built/claude/hooks/load-rules.sh"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

pass=0
fail=0
assert() {
  if [ "$2" = "0" ]; then printf '  PASS  %s\n' "$1"; pass=$((pass + 1))
  else printf '  FAIL  %s - %s\n' "$1" "$3"; fail=$((fail + 1)); fi
}

# A session start, in a fresh home folder and a folder with no settings of its own.
said() {
  local session="$1"
  shift
  mkdir -p "$work/project"
  (cd "$work/project" && printf '{"hook_event_name":"SessionStart","session_id":"%s"}' "$session" \
    | env -u PR_WATCHER_HOME -u PR_WATCHER_ANSWER_THREADS -u PR_COMMENTS_HOME -u PR_COMMENTS_ANSWER_THREADS \
      HOME="$work/home" "$@" bash "$hook" 2>&1 \
    | python3 -c 'import json,sys; print(json.load(sys.stdin)["hookSpecificOutput"]["additionalContext"])')
}

printf 'Test group: settings written under the old name are still read\n'

mkdir -p "$work/home/.pr-comments"
printf '{"ANSWER_THREADS": "off"}\n' > "$work/home/.pr-comments/settings.json"
before="$(cat "$work/home/.pr-comments/settings.json")"

out="$(said one)"
printf '%s' "$out" | grep --quiet --fixed-strings 'Write no reply in the thread'
assert "the old settings file is read" "$?" "a person who turned replies off has them on again"

[ -f "$work/home/.pr-watcher/settings.json" ]
assert "it is copied to the new folder once" "$?" "the new folder holds nothing"

[ "$(cat "$work/home/.pr-comments/settings.json")" = "$before" ]
assert "and the old folder is left as it was" "$?" "the person's old file changed"

printf '{"ANSWER_THREADS": "on"}\n' > "$work/home/.pr-watcher/settings.json"
out="$(said two)"
printf '%s' "$out" | grep --quiet --fixed-strings 'Reply in the thread'
assert "a settings file in the new folder wins and is never overwritten" "$?" "the copy ran over the person's file"

printf '\nTest group: an environment setting under the old name still counts\n'

rm -rf "$work/home"
out="$(said three PR_COMMENTS_ANSWER_THREADS=off)"
printf '%s' "$out" | grep --quiet --fixed-strings 'Write no reply in the thread'
assert "PR_COMMENTS_ANSWER_THREADS stands in for the new name" "$?" "the old variable is ignored"

out="$(said four PR_COMMENTS_ANSWER_THREADS=off PR_WATCHER_ANSWER_THREADS=on)"
printf '%s' "$out" | grep --quiet --fixed-strings 'Reply in the thread'
assert "the new name wins where both are set" "$?" "the old variable outranks the new one"

mkdir -p "$work/elsewhere"
printf '{"ANSWER_THREADS": "off"}\n' > "$work/elsewhere/settings.json"
out="$(said five PR_COMMENTS_HOME="$work/elsewhere")"
printf '%s' "$out" | grep --quiet --fixed-strings 'Write no reply in the thread'
assert "PR_COMMENTS_HOME stands in for PR_WATCHER_HOME" "$?" "a moved folder is not followed"

printf '\n%d passed, %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
