# pr-comments

One way to read a review comment, and one recommendation per thread.

## What it does

It prints a short set of rules into a session, once at the start. They say how
to read an unresolved review thread, how to label it, and what to write before
acting on it.

- Read the whole thread, not its first comment. A reply may have answered the
  question, narrowed the ask or withdrawn it.
- Label it as [Conventional Comments](https://conventionalcomments.org) does:
  `issue`, `todo`, `suggestion`, `question`, `nitpick`, `chore`, `praise`,
  `thought` or `note`, with `blocking`, `non-blocking` or `if-minor`.
- Write one line per thread before acting on it, carrying the label, the
  anchor, what the thread asks for, and one recommendation of four: fix it,
  reply and wait, answer it, or leave it.

It never fetches a thread, posts a reply or resolves anything itself. It sets
out how to do those, and the session does them.

## Settings

| Setting | Default | What it does |
| --- | --- | --- |
| `ANSWER_THREADS` | `on` | whether to reply in the thread and resolve it, or only recommend |

Change it with `/pr-comments-settings`.

## What it costs

| When | Tokens |
| --- | --- |
| A session starts | about 700 |
| Every prompt | 0 |
| The skills listed in the menu, every session | about 90 |

It calls no model.

## Installing

<!-- ai-plugin-sdk install -->

Copy/paste into your CLI prompt:

```text
Install the pr-comments plugin from https://github.com/justinkek/pr-comments, refer to the repo's INSTALL.md for instructions.
```

Or 🔗 [check the installation instructions](INSTALL.md).

See 🔗 [product compatibility](COMPATIBILITY.md) for what installation,
hooks and reloads support on each product and surface.

<!-- ai-plugin-sdk install end -->
