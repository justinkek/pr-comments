#!/usr/bin/env bash

built="${PR_COMMENTS_BUILT:?run this through tests/run-tests}"

pass=0
fail=0
assert() {
  if [ "$2" = "0" ]; then printf '  PASS  %s\n' "$1"; pass=$((pass + 1))
  else printf '  FAIL  %s - %s\n' "$1" "$3"; fail=$((fail + 1)); fi
}

holds() { grep --quiet --fixed-strings -- "$1" "$skill"; }
lacks() { ! grep --quiet --ignore-case --extended-regexp -- "$1" "$skill"; }

for client in claude codex pi antigravity; do
  skill="$built/$client/skills/review-comments/SKILL.md"
  printf 'Test group: the skill %s is given lists every open thread and writes nothing\n' "$client"

  [ -f "$skill" ]
  assert "the skill is in the build" "$?" "no skill at $skill"
  [ -f "$skill" ] || continue

  holds '$endCursor:String'
  assert "the query keeps its cursor variable" "$?" "a review past a hundred threads is cut off"

  holds 'after:$endCursor'
  assert "and hands it to the next page" "$?" "every page is the first page"

  holds 'pageInfo{hasNextPage endCursor}'
  assert "and asks whether there is a next page" "$?" "--paginate stops after one"

  holds 'gh api graphql --paginate'
  assert "the call walks the pages" "$?" "only the first hundred threads are read"

  holds 'select(.isResolved==false)'
  assert "resolved threads are filtered out" "$?" "a settled thread is listed again"

  holds 'isOutdated'
  assert "the query asks whether the code has moved on" "$?" "nothing can be marked outdated"

  holds 'author{login} body url'
  assert "each comment comes with its author and its link" "$?" "an entry has no link to open"

  holds 'gh pr view $pull_request'
  assert "the pull request the skill was given is the one read" "$?" "the argument is ignored"

  lacks 'mutation|resolveReviewThread|addPullRequestReview|--method|-X (POST|PATCH|PUT|DELETE)|gh pr (comment|review|merge|close|edit)'
  assert "no command in it writes to the pull request" "$?" "running the skill changes the pull request"

  holds 'Never guess a number'
  assert "no pull request means stop" "$?" "a number is made up"

  holds 'Go ahead, or skip?'
  assert "each thread is asked about" "$?" "a change is made without being asked for"

  holds 'Never move on by yourself'
  assert "and the next one waits" "$?" "the walk runs on by itself"

  holds 'never resolve a thread the person did not ask'
  assert "a thread is not resolved unasked" "$?" "a thread is closed behind the person"

  holds 'its number out of the total'
  assert "a thread is presented with where it is in the list" "$?" "the person cannot tell how many are left"

  holds 'suggest one commit'
  assert "a group ends in one suggested commit" "$?" "a group is committed piecemeal or unasked"

  holds '- recommend: fix it'
  assert "an entry shows its recommendation" "$?" "the list has no format to copy"
  printf '\n'
done

printf '%d passed, %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
