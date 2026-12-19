# pr-watcher

One way to read a review comment, one recommendation per thread, and a watch on a pull request.

## What it does

It prints a short set of rules into a session, once at the start. They say how
to read an unresolved review thread, how to label it, and what to write before
acting on it.

- Read the whole thread, not its first comment. A reply may have answered the
  question, narrowed the ask or withdrawn it.
- Label it as [Conventional Comments](https://conventionalcomments.org) does:
  `issue`, `todo`, `suggestion`, `question`, `nitpick`, `chore`, `praise`,
  `thought` or `note`, with `blocking`, `non-blocking` or `if-minor`. What the
  thread says about how much it matters is kept, and a question is blocking
  only where its answer would force a change before the merge.
- Write one line per thread before acting on it, carrying the label, the
  anchor, what the thread asks for, and one recommendation of four: fix it,
  reply and wait, answer it, or leave it.
- Before a fix, write its likely root cause, the fix, how it could have been
  caught before review, and what would keep it from coming back.
- Work threads that share a root cause as one group, under one decision and
  one suggested commit.

## The skill

`/pr-watcher-review-comments` lists the unresolved threads on a pull request,
labelled and with a recommendation each, then works through them one at a
time, asking before each change and waiting before the next thread. It takes a
pull request's number or URL, or reads the one for the current branch, in the
repository the checkout belongs to.

The listing is one read-only GraphQL call, because the REST API does not say
whether a thread is resolved. Review summaries and comments in the
conversation are not threads and are not listed.

As installed, a reply is written in a thread, and the thread resolved, only
once you approved that thread and its work is done. Turn `ANSWER_THREADS` off
and nothing is written to the pull request at all.

## Watching a pull request

`/pr-watcher-watch-pull-request` starts `scripts/pr-watch` in the background after you open a pull request. It prints one line for each of these, and each line says what to do next:

- a new comment, inline comment or review from someone other than the agent
- the checks on the head commit all finished, passed or failed
- a merge conflict with the base, or the branch falling behind it: the line says to merge the base in, never to rebase or force-push
- the pull request merged (exit 0) or closed (exit 3), which ends the watch

It listens with `gh event listen`, reads the pull request afresh after each event so a repeated or missed one is harmless, and reads it every five minutes besides. Where `gh` cannot listen it polls every minute. It writes nothing to the pull request or the branch. Comments that start with `[agent]` are the agent's own and are skipped. Its settings are environment variables, listed in the skill.

## Settings

| Setting | Default | What it does |
| --- | --- | --- |
| `ANSWER_THREADS` | `on` | `on` replies in a thread and resolves it once you approved that thread and its work is done; `off` writes nothing to the pull request |

Change it with `/pr-watcher-settings`. In 0.3.0 alone the default was `off`.

### Renamed from pr-comments

The plugin was called pr-comments until 0.6.0, so its commands were `/pr-comments-*`, its settings `PR_COMMENTS_*` and its folder `~/.pr-comments`. Where `~/.pr-watcher/settings.json` is missing and `~/.pr-comments/settings.json` is there, a session start copies it across once and leaves the old folder alone. A `PR_COMMENTS_*` variable in your environment still counts where the `PR_WATCHER_*` one is not set.

## What it costs

| When | Tokens |
| --- | --- |
| A session starts | about 1,000 |
| Every prompt | 0 |
| The skills listed in the menu, every session | about 115 |

It calls no model.

## Installing

<!-- ai-plugin-sdk install -->

Copy/paste into your CLI prompt:

```text
Install the pr-watcher plugin from https://github.com/justinkek/pr-watcher, refer to the repo's INSTALL.md for instructions.
```

Or 🔗 [check the installation instructions](INSTALL.md).

See 🔗 [product compatibility](COMPATIBILITY.md) for what installation,
hooks and reloads support on each product and surface.

<!-- ai-plugin-sdk install end -->
