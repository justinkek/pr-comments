#!/usr/bin/env bash

built="${PR_COMMENTS_BUILT:?run this through tests/run-tests}"
hook="$built/claude/hooks/load-rules.sh"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
export PR_COMMENTS_HOME="$work/home"

pass=0
fail=0
assert() {
  if [ "$2" = "0" ]; then printf '  PASS  %s\n' "$1"; pass=$((pass + 1))
  else printf '  FAIL  %s - %s\n' "$1" "$3"; fail=$((fail + 1)); fi
}

said() {
  printf '{"hook_event_name":"SessionStart","session_id":"%s"}' "$1" \
    | bash "$hook" \
    | python3 -c 'import json,sys; print(json.load(sys.stdin)["hookSpecificOutput"]["additionalContext"])'
}

printf 'Test group: a session is given the five kinds and what each one gets\n'

rules="$(said first)"

for label in issue todo suggestion question nitpick chore praise thought note; do
  printf '%s' "$rules" | grep --quiet --fixed-strings "\`$label\`"
  assert "$label is named" "$?" "a thread of that kind has nowhere to go"
done

for decoration in blocking non-blocking if-minor; do
  printf '%s' "$rules" | grep --quiet --fixed-strings "\`$decoration\`"
  assert "$decoration is named" "$?" "nothing says whether the thread holds the merge"
done

printf '%s' "$rules" | grep --quiet --fixed-strings 'conventionalcomments.org'
assert "the convention is named, not reinvented" "$?" "a reader cannot look it up"

printf '%s' "$rules" | grep --quiet --fixed-strings '<label> (<decoration>) <path>:<line>'
assert "the recommendation line is shown, not described" "$?" "a reader has no format to copy"

printf '%s' "$rules" | grep --quiet --fixed-strings 'fix it, reply and wait, answer it, or'
assert "and it names the four recommendations" "$?" "a recommendation could be anything"

printf '\nTest group: a thread is read the same way each time\n'

for words in 'bot included' '"nit:", "non-blocking" or "must fix"' 'would force a change before the merge' 'take the one higher in the table' 'the latest one counts'; do
  printf '%s' "$rules" | grep --quiet --fixed-strings "$words"
  assert "the rules say: $words" "$?" "two readings of one thread can differ"
done

printf '\nTest group: a fix is explained before it is made\n'

for line in 'problem: ' 'fix: ' 'earlier: ' 'prevention: '; do
  printf '%s' "$rules" | grep --quiet "^$line"
  assert "the $line line is shown" "$?" "a fix is made with no cause given"
done

printf '%s' "$rules" | grep --quiet --fixed-strings 'ask the one question that unblocks it'
assert "a blocked fix asks one question" "$?" "a blocked fix guesses"

printf '%s' "$rules" | grep --quiet --fixed-strings 'suggest the one commit and wait'
assert "a group ends in one commit the person confirms" "$?" "a group is committed unasked"

printf '\nTest group: ANSWER_THREADS decides whether a thread is answered\n'

printf '%s' "$rules" | grep --quiet --fixed-strings 'Reply in the thread'
assert "with nothing set, a thread is answered" "$?" "the default is not on"

printf '%s' "$rules" | grep --quiet --fixed-strings 'once the person has said to go ahead on that thread'
assert "and only once the person approved that thread" "$?" "an install writes to a pull request nobody asked it to"

printf '%s' "$rules" | grep --quiet --invert-match --fixed-strings 'Write no reply in the thread'
assert "and it is not also told to stay silent" "$?" "a session is told both"

off_rules="$(PR_COMMENTS_ANSWER_THREADS=off said default-off)"
printf '%s' "$off_rules" | grep --quiet --fixed-strings 'the person resolves it from its link'
assert "turned off, it says who resolves a thread" "$?" "nobody is told the thread stays open"

on="$(PR_COMMENTS_ANSWER_THREADS=on said on)"
off="$(PR_COMMENTS_ANSWER_THREADS=off said off)"

printf '%s' "$on" | grep --quiet --fixed-strings 'Reply in the thread'
assert "on asks for the reply" "$?" "turning it on changed nothing"
printf '%s' "$on" | grep --quiet --fixed-strings 'once the person has said to go ahead on that thread'
assert "and only for a thread the person approved" "$?" "a reply is written unasked"

printf '%s' "$on" | grep --quiet --invert-match --fixed-strings 'Write no reply in the thread'
assert "and drops the other one" "$?" "a session is told both"

printf '%s' "$off" | grep --quiet --fixed-strings 'Write no reply in the thread'
assert "off holds the reply back" "$?" "turning it off changed nothing"

printf '%s' "$off" | grep --quiet --invert-match --fixed-strings 'Reply in the thread'
assert "and drops the other one" "$?" "a session is told both"

printf '%s' "$on$off" | grep --quiet --invert-match --fixed-strings 'answer-threads='
assert "neither carries the tag itself" "$?" "a reader is shown the plumbing"

printf '%s' "$on" | grep --quiet --fixed-strings 'Start any reply you do write with `[agent] `'
assert "a reply starts with the agent marker" "$?" "a reply cannot be told from the person's own"

printf '%s' "$on$off" | grep --quiet --ignore-case --fixed-strings 'watch'
assert "and the rules need no watcher" "$(( $? == 0 ? 1 : 0 ))" "the rules name a watch that is another plugin's"

printf '\n%d passed, %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
