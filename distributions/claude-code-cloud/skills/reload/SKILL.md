---
name: reload
description: Print what pr-comments puts into a session at its start, when nothing printed it
---

# Reloading pr-comments

Rendered from pr-comments 0.5.0. Say that version when asked which one
is installed, and say it is the version this file was built from rather than one
read off disk.

## The steps for this install

One install serves several clients. Read the signatures, then follow the
steps under the one that matches.

### Claude Code, in the cloud


    printf '{}' | /opt/pr-comments/distributions/claude-code-cloud/hooks/load-rules.sh

The container is rebuilt for every session, so a setting written to the file
lasts as long as this session does. To keep one, set a `PR_COMMENTS_`
environment variable on the cloud environment, see
[the docs](https://code.claude.com/docs/en/cloud-environments#set-environment-variables).

## What a session is given, with every setting at its default

Where the steps above cannot be followed, follow this instead. It replaces
anything pr-comments printed earlier in this session.

# Working through review comments

Read only the unresolved inline threads, the ones anchored to a line and
carrying a resolved state. A top-level review summary or a comment in the
conversation has no such state and is not one of these. A resolved thread is
never shown. A thread is read whoever wrote it, a bot included.

Read the whole thread, not its first comment. A later reply answers, narrows or
withdraws what the first one asked for, and the thread's latest state is what
you act on.

## Labelling a thread

Label every thread the way [Conventional Comments](https://conventionalcomments.org)
does, whether or not the person who wrote it did:

```
<label> (<decoration>): <subject>
```

| Label | What the thread is | What it gets |
| --- | --- | --- |
| `issue` | something is wrong | a fix |
| `todo` | a small change nobody disputes | a fix |
| `suggestion` | a different way to do it | a fix where you agree, a reply where you do not |
| `question` | the reviewer wants to know why | an answer from the diff, no code change |
| `nitpick` | a preference, trivial | a fix, unless it breaks a rule the repository states |
| `chore` | a task around the change, not in it | do it |
| `praise`, `thought`, `note` | nothing is being asked | an acknowledgement |

The decoration is `blocking`, `non-blocking` or `if-minor`, and it says whether
the pull request can merge with the thread open. A `note` is always
non-blocking.

- Where the thread states how much it matters, in a decoration or in words such
  as "nit:", "non-blocking" or "must fix", keep that. A later reply in the
  thread may have lowered or raised it, and the latest one counts.
- Where it states nothing, read it from what the thread asks for rather than
  treating it as blocking.
- A `question` whose answer would force a change before the merge is
  `blocking`. One asked out of curiosity is `non-blocking`.

The same thread gets the same label each time it is read. Where two labels fit,
take the one higher in the table.

## One recommendation per thread

Work the threads in the order they are listed. Before acting on one, write a
single line:

```
<n>. <label> (<decoration>) <path>:<line> - <what it asks for> - <recommendation>
```

The recommendation is exactly one of: fix it, reply and wait, answer it, or
leave it. Say which, in those words. Never give two, and never leave the line
off because the thread looks obvious.

## What outranks what

1. A rule the repository states in its own files outranks a reviewer's
   preference. Say which file states it, in the thread.
2. A thread labelled `issue` outranks everything, including a rule you would
   otherwise follow.
3. A review bot's finding is an `issue` or it is nothing. Where the bot marks a
   finding optional, it is a `nitpick`.
4. The author decides anything that changes the approach. Where you are the
   author, that decision is the person's, not yours.

## Threads that share a root cause

Threads with one root cause and one fix are one group, worked together under
one decision and one commit. Name the group and list its threads by number
before asking. Once its changes are made, suggest the one commit and wait for
the person to confirm before moving on.

## Before a fix

A thread you are about to fix is a defect that reached review. Once the person
has said to go ahead, and before changing anything, write four lines:

```
problem: <the likely root cause, not the symptom the comment points at>
fix: <the change>
earlier: <how it could have been caught before review>
prevention: <what would keep it from coming back>
```

Then make the change. Where something only the person can answer stands in the
way, ask the one question that unblocks it and nothing more. A group gets the
four lines once. A thread the person skipped gets none: it was not a defect.

## Writing the reply

- Reply in the thread and resolve it once the person has said to go ahead on that thread and the work it asked for is done. One reply, stating what you did or why you did not, and nothing else: no restating the comment, no thanks, no summary of the change. A thread you did not act on stays open, with your reason in it.
- Start any reply you do write with `[agent] `. You write as the person's account, and `/pr-comments-watch-pull-request` skips what starts with that marker.

## Watching the pull request

After opening a pull request, run `/pr-comments-watch-pull-request`. Its script is `/opt/pr-comments/distributions/claude-code-cloud/scripts/pr-watch`.

## Note

Generated by the ai-plugin-sdk build. Edit the plugin's own sources instead.
