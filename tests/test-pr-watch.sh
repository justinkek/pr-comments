#!/usr/bin/env bash

script="$(cd "$(dirname "$0")/.." && pwd)/scripts/pr-watch"
work="$(mktemp -d)"
trap 'rm -rf "${work:?}"' EXIT

pass=0
fail=0
assert() {
  if [ "$2" = "0" ]; then printf '  PASS  %s\n' "$1"; pass=$((pass + 1))
  else printf '  FAIL  %s - %s\n' "$1" "$3"; fail=$((fail + 1)); fi
}

# A gh that answers from files in $FIXTURES, and writes a line to $FIXTURES/calls for each call.
mkdir -p "$work/fixtures"
cat >"$work/gh" <<'STANDIN'
#!/usr/bin/env bash
printf '%s\n' "$*" >>"$FIXTURES/calls"
case "$1 $2" in
  "pr view")
    case "$*" in
      *"--json url,number"*) [ -f "$FIXTURES/pr.json" ] && jq '{url, number}' "$FIXTURES/pr.json" || exit 1 ;;
      *) cat "$FIXTURES/pr.json" ;;
    esac ;;
  "pr checks") [ -f "$FIXTURES/checks.json" ] && cat "$FIXTURES/checks.json" || echo '[]' ;;
  "event listen")
    [ -f "$FIXTURES/events" ] || exit 1
    cat "$FIXTURES/events" ;;
  "api repos"*)
    path="$2"; filter="."
    shift 2
    while [ "$#" -gt 0 ]; do
      [ "$1" = "--jq" ] && filter="$2"
      shift
    done
    case "$path" in
      */compare/*) file="$FIXTURES/compare.json" ;;
      */issues/*/comments) file="$FIXTURES/issues-comments.json" ;;
      */pulls/*/comments) file="$FIXTURES/inline-comments.json" ;;
      */pulls/*/reviews) file="$FIXTURES/reviews.json" ;;
    esac
    [ -f "$file" ] || echo '[]' >"$file"
    jq -r "$filter" "$file" ;;
  *) echo "the stand-in has no answer for: $*" >&2; exit 9 ;;
esac
STANDIN
chmod +x "$work/gh"

export FIXTURES="$work/fixtures"
export PR_WATCH_GH="$work/gh"
export PR_WATCH_STATE_DIR="$work/state"
export PR_WATCH_SETTLE=1
export PR_WATCH_INTERVAL=1
export PR_WATCH_FALLBACK_INTERVAL=1

url="https://github.com/owner/repo/pull/7"
set_pr() { # set_pr <state> <mergeable> [head sha]
  printf '{"url":"%s","number":7,"state":"%s","mergeable":"%s","baseRefName":"main","headRefName":"feature","headRefOid":"%s","headRepositoryOwner":{"login":"owner"}}' \
    "$url" "$1" "$2" "${3:-aaa}" >"$FIXTURES/pr.json"
}
reset() {
  rm -rf "${work:?}/state" "${FIXTURES:?}"/*
  set_pr OPEN MERGEABLE
}
once() { bash "$script" "$url" --once "$@" 2>&1; }
lacks() { ! printf '%s' "$1" | grep --quiet --fixed-strings -- "$2"; }
has() { printf '%s' "$1" | grep --quiet --fixed-strings -- "$2"; }

printf 'Test group: comments from someone else are reported, once\n'

reset
cat >"$FIXTURES/issues-comments.json" <<'JSON'
[{"id":1,"created_at":"2026-12-01T09:00:00Z","body":"already there","user":{"login":"lewis"},"html_url":"https://github.com/owner/repo/pull/7#issuecomment-1"}]
JSON
out="$(once)"
lacks "$out" 'by @lewis'
assert "a comment already there when the watch starts is not reported" "$?" "$out"

cat >"$FIXTURES/issues-comments.json" <<'JSON'
[{"id":1,"created_at":"2026-12-01T09:00:00Z","body":"already there","user":{"login":"lewis"},"html_url":"https://github.com/owner/repo/pull/7#issuecomment-1"},
 {"id":2,"created_at":"2026-12-01T11:00:00Z","body":"[agent] my own reply","user":{"login":"justin"},"html_url":"https://github.com/owner/repo/pull/7#issuecomment-2"},
 {"id":3,"created_at":"2026-12-01T12:00:00Z","body":"why is this here?","user":{"login":"lewis"},"html_url":"https://github.com/owner/repo/pull/7#issuecomment-3"}]
JSON
cat >"$FIXTURES/inline-comments.json" <<'JSON'
[{"id":4,"created_at":"2026-12-01T12:30:00Z","body":"rename this","user":{"login":"james"},"html_url":"https://github.com/owner/repo/pull/7#discussion_r4"}]
JSON
cat >"$FIXTURES/reviews.json" <<'JSON'
[{"id":5,"submitted_at":"2026-12-01T13:00:00Z","body":"","state":"APPROVED","user":{"login":"james"},"html_url":"https://github.com/owner/repo/pull/7#pullrequestreview-5"},
 {"id":6,"submitted_at":"2026-12-01T13:01:00Z","body":"","state":"COMMENTED","user":{"login":"james"},"html_url":"https://github.com/owner/repo/pull/7#pullrequestreview-6"},
 {"id":7,"submitted_at":null,"body":"draft","state":"PENDING","user":{"login":"james"},"html_url":"https://github.com/owner/repo/pull/7#pullrequestreview-7"}]
JSON
out="$(once)"
has "$out" 'comment by @lewis: https://github.com/owner/repo/pull/7#issuecomment-3'
assert "a new comment is reported with its author and link" "$?" "$out"
has "$out" 'inline comment by @james'
assert "so is an inline comment" "$?" "$out"
has "$out" 'review (approved) by @james'
assert "so is a review that approves" "$?" "$out"
lacks "$out" 'issuecomment-2'
assert "the agent's own comment is skipped" "$?" "$out"
lacks "$out" 'pullrequestreview-6'
assert "an empty review that only carries inline comments is skipped" "$?" "$out"
lacks "$out" 'pullrequestreview-7'
assert "a pending review is skipped" "$?" "$out"
has "$out" 'start your reply with [agent]'
assert "the line says how to reply" "$?" "$out"
[ "$(printf '%s\n' "$out" | grep --count '^\[pr-watch\]')" = "3" ]
assert "one line each" "$?" "$out"

out="$(once)"
[ -z "$out" ]
assert "a second read reports none of them again" "$?" "$out"

reset
cat >"$FIXTURES/issues-comments.json" <<'JSON'
[{"id":1,"created_at":"2026-12-01T09:00:00Z","body":"old","user":{"login":"lewis"},"html_url":"u1"},
 {"id":2,"created_at":"2026-12-01T11:00:00Z","body":"new","user":{"login":"lewis"},"html_url":"u2"}]
JSON
out="$(once --since 2026-12-01T10:00:00Z)"
has "$out" 'u2'
assert "with --since, a comment after that time is reported on the first read" "$?" "$out"
lacks "$out" 'u1'
assert "and one before it is not" "$?" "$out"

printf '\nTest group: checks are reported when they have all finished\n'

reset
echo '[{"name":"build","bucket":"pass"},{"name":"lint","bucket":"pending"}]' >"$FIXTURES/checks.json"
out="$(once)"
[ -z "$out" ]
assert "a check still running says nothing" "$?" "$out"

echo '[{"name":"build","bucket":"pass"},{"name":"lint","bucket":"fail"},{"name":"e2e","bucket":"cancel"}]' >"$FIXTURES/checks.json"
out="$(once)"
has "$out" 'checks failed on'
assert "failed checks are reported" "$?" "$out"
has "$out" 'lint, e2e'
assert "with the failed ones named" "$?" "$out"
has "$out" 'never force-push'
assert "and the line says never to force-push" "$?" "$out"
out="$(once)"
[ -z "$out" ]
assert "the same failure is not reported twice" "$?" "$out"

set_pr OPEN MERGEABLE bbb
out="$(once)"
has "$out" 'checks failed on'
assert "after a push the checks are reported again" "$?" "$out"

echo '[{"name":"build","bucket":"pass"},{"name":"lint","bucket":"skipping"}]' >"$FIXTURES/checks.json"
out="$(once)"
has "$out" 'all 2 checks passed'
assert "all passed is reported" "$?" "$out"

reset
echo '[]' >"$FIXTURES/checks.json"
out="$(once)"
[ -z "$out" ]
assert "no checks at all says nothing" "$?" "$out"

printf '\nTest group: a conflict or a branch behind its base is reported with what to do\n'

reset
set_pr OPEN CONFLICTING
out="$(once)"
has "$out" 'conflicts with main'
assert "a conflict is reported" "$?" "$out"
has "$out" 'git merge origin/main'
assert "and the line says to merge the base in" "$?" "$out"
has "$out" 'never rebase or force-push'
assert "and never to rebase or force-push" "$?" "$out"
out="$(once)"
[ -z "$out" ]
assert "a conflict that is still there is not reported again" "$?" "$out"
set_pr OPEN MERGEABLE
once >/dev/null
set_pr OPEN CONFLICTING
out="$(once)"
has "$out" 'conflicts with main'
assert "a conflict that came back is" "$?" "$out"

reset
echo '{"behind_by":3,"ahead_by":1}' >"$FIXTURES/compare.json"
out="$(once)"
has "$out" '3 commits behind main'
assert "a branch behind its base is reported" "$?" "$out"
out="$(once)"
[ -z "$out" ]
assert "once while it stays behind" "$?" "$out"
echo '{"behind_by":0}' >"$FIXTURES/compare.json"
once >/dev/null
echo '{"behind_by":1}' >"$FIXTURES/compare.json"
out="$(once)"
has "$out" '1 commits behind main'
assert "and again after it caught up and fell behind again" "$?" "$out"

reset
set_pr OPEN CONFLICTING
echo '{"behind_by":5}' >"$FIXTURES/compare.json"
out="$(once)"
lacks "$out" 'behind main'
assert "a conflict is reported rather than the branch being behind" "$?" "$out"

printf '\nTest group: a merged or closed pull request ends the watch\n'

reset
set_pr MERGED UNKNOWN
out="$(once)"; status=$?
has "$out" 'was merged - stop watching'
assert "merged is reported" "$?" "$out"
[ "$status" -eq 0 ]
assert "and exits 0" "$?" "status $status"
set_pr CLOSED UNKNOWN
once >/dev/null; status=$?
[ "$status" -eq 3 ]
assert "closed exits 3" "$?" "status $status"

reset
out="$(bash "$script" 2>&1)"; status=$?
[ "$status" -eq 2 ]
assert "no pull request given is a usage error" "$?" "status $status: $out"
rm -f "$FIXTURES/pr.json"
out="$(bash "$script" 99 --once 2>&1)"; status=$?
[ "$status" -ne 0 ]
assert "a pull request that cannot be read is an error" "$?" "status $status: $out"

printf '\nTest group: the watch listens for events and polls when it cannot\n'

reset
printf 'event\n' >"$FIXTURES/events"
echo '[{"name":"build","bucket":"fail"}]' >"$FIXTURES/checks.json"
(sleep 3; set_pr MERGED UNKNOWN) &
out="$(bash "$script" "$url" 2>&1)"; status=$?
wait
has "$out" 'listening for events'
assert "it says it listens" "$?" "$out"
has "$out" 'checks failed on'
assert "it reports what the first read finds" "$?" "$out"
grep --quiet --fixed-strings -- '--resource https://github.com/owner/repo/pull/7' "$FIXTURES/calls"
assert "it listens to the pull request by its URL" "$?" "$(cat "$FIXTURES/calls")"
grep --quiet --fixed-strings 'com.github.pull_request.merge_conflict.v1' "$FIXTURES/calls"
assert "for conflicts too" "$?" "$(cat "$FIXTURES/calls")"
grep --quiet --fixed-strings 'com.github.pull_request.check_suite.status.changed.v1' "$FIXTURES/calls"
assert "and for checks" "$?" "$(cat "$FIXTURES/calls")"
has "$out" 'event stream ended'
assert "and says when the stream ends and it polls instead" "$?" "$out"
has "$out" 'was merged'
assert "it stops when the pull request is merged" "$?" "$out"
[ "$status" -eq 0 ]
assert "with exit 0" "$?" "status $status"

reset
(sleep 3; set_pr CLOSED UNKNOWN) &
out="$(bash "$script" "$url" 2>&1)"; status=$?
wait
has "$out" 'event stream ended'
assert "a stream that cannot start falls back to polling" "$?" "$out"
[ "$status" -eq 3 ]
assert "and a closed pull request still ends it" "$?" "status $status: $out"

reset
(sleep 3; set_pr MERGED UNKNOWN) &
PR_WATCH_EVENTS=off bash "$script" "$url" >/dev/null 2>&1
wait
! grep --quiet --fixed-strings 'event listen' "$FIXTURES/calls"
assert "with events off it never listens" "$?" "$(cat "$FIXTURES/calls")"

printf '\nTest group: it writes nothing\n'

! grep --quiet --extended-regexp '(gh pr (comment|merge|edit|ready|review)|git push|--method|-X (POST|PUT|PATCH|DELETE))' "$script"
assert "the script has no command that writes to a pull request or a branch" "$?" "found one"
! grep --quiet --extended-regexp '^(pr (comment|merge|edit|ready|review)|api .* (-X|--method))' "$FIXTURES/calls"
assert "and called none" "$?" "$(cat "$FIXTURES/calls")"

printf '\n%d passed, %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
