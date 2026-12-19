---
name: watch-pull-request
description: Watch a pull request in the background after opening it, and act on each new comment, finished check, merge conflict, fall behind its base, or merge. Use right after opening a pull request or pushing to one, or when the user asks to keep an eye on one.
---

# Watching a pull request

Start the watcher once, in the background, right after the pull request is opened. It reads the pull request and the branch and writes nothing to either. It prints one line for each thing that needs you, and each line says what to do.

## Start it

```sh
bash <scripts folder>/pr-watch <pull request URL or number>
```

The rules this plugin prints at the start of a session name the scripts folder, as `<folder>/pr-watch`. Where they are not in the session, run `/pr-comments-reload` to print them again. Run it as a background command, or through whatever the client offers for a long-running process that sends its output lines back to you, and keep going with other work. One watch per pull request: a second one says so and exits.

It listens with `gh event listen`, and reads the pull request again after each event and every five minutes. Where `gh` cannot listen, it says so and reads the pull request every minute instead. Comments already on the pull request when it starts are not reported; `--since <ISO 8601 UTC time>` reports those written after that time too.

## What each line asks of you

| The line says | Do |
| --- | --- |
| `comment`, `inline comment` or `review (...) by @name` | Read it with `gh api` or `/pr-comments-review-comments`. Answer it, or tell the user what it asks. Make the fix if it is clear, commit and push. |
| `checks failed` | Read the failed logs with `gh run view --log-failed`, fix them on the branch, commit and push. Where you have no fix left, tell the user and stop. |
| `all N checks passed` | Nothing. |
| `conflicts with <base>` | `git fetch origin`, `git merge origin/<base>`, resolve the conflicts, run the tests, push. |
| `N commits behind <base>` | The same merge, without conflicts to resolve. |
| `was merged` | Stop. The watch has ended by itself. |
| `was closed without a merge` | Stop, and tell the user. The watch has ended by itself. |

After acting on a line, leave the watch running. It reports a thing again only once it has changed: a failure after a new push, a conflict that came back.

## Rules

- Never force-push, never rebase a branch that is pushed. A branch that fell behind or conflicts takes the base in with a merge commit, so the review comments stay where they are.
- Start every comment, reply and review you write on the pull request with `[agent] `. You write as the person's account, and the watcher skips what starts with that marker, so your own reply does not come back to you as a new comment. `PR_WATCH_AGENT_MARKER` changes the marker.
- A comment that asks for a change of approach is the person's decision, not yours. Say what it asks and wait.
- A fix is pushed, then the watch is left alone. Do not restart it.

## Settings

Environment variables, all optional.

| Variable | Default | What it does |
| --- | --- | --- |
| `PR_WATCH_EVENTS` | on | `off` reads the pull request on a timer and never listens |
| `PR_WATCH_INTERVAL` | `60` | seconds between reads when polling |
| `PR_WATCH_FALLBACK_INTERVAL` | `300` | seconds between reads while listening, in case an event was missed |
| `PR_WATCH_SETTLE` | `2` | seconds to wait for more events before reading |
| `PR_WATCH_AGENT_MARKER` | `[agent]` | what an agent's own comments start with |
| `PR_WATCH_GH` | `gh` | the program to run in place of `gh` |
| `PR_WATCH_STATE_DIR` | a folder under the temp folder | where what was already reported is kept |
