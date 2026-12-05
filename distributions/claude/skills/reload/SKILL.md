---
name: reload
description: Print what pr-comments puts into a session at its start, when nothing printed it
---

# Reloading pr-comments

Rendered from pr-comments 0.2.0. Say that version when asked which one
is installed, and say it is the version this file was built from rather than one
read off disk.

## The steps for this install

One install serves several clients. Read the signatures, then follow the
steps under the one that matches.

### Claude Code, on your machine

A plugin directory under `~/.claude/plugins`, and a project directory you can
write to. Everything works, and settings persist.

The hook registers the script as `${CLAUDE_PLUGIN_ROOT}/hooks/load-rules.sh`, and
a shell cannot read that variable, so find the file and run it:

    find ~ -name load-rules.sh 2>/dev/null

    printf '{}' | <the path it finds>

### ZCode

A plugin cached under `~/.zcode`, and no `~/.claude/plugins`. Everything works
as it does on Claude Code, and settings persist, but the window that installed
it is ZCode's own.

The hook registers the script as `${CLAUDE_PLUGIN_ROOT}/hooks/load-rules.sh`, and
a shell cannot read that variable, so find the file and run it:

    find ~ -name load-rules.sh 2>/dev/null

    printf '{}' | <the path it finds>

### Claude Chat

Skills under `/mnt/skills/plugins/`, no plugin directory, and no
`~/.pr-comments` written by anything but you. No hook runs, so nothing
reads a settings file, and what a session start hook would print only arrives
when the reload skill prints it.

No hook runs here, so nothing speaks on its own and there is no script to run.
The copy below is what a session would have been given.

To have it from the first message instead, put it in a preference or a custom
style.

### Claude Cowork

A plugin directory under `~/.claude/plugins`, with `~/.pr-comments/state`
written this session. Every hook runs, and the container is discarded when the
session ends.

The hooks run here, so the session start hook has already printed. Run it again
with the script the plugin carries:

    find ~ -name load-rules.sh 2>/dev/null

    printf '{}' | <the path it finds>

## What a session is given, with every setting at its default

Where the steps above cannot be followed, follow this instead. It replaces
anything pr-comments printed earlier in this session.

# Working through review comments

Read only the unresolved inline threads, the ones anchored to a line and
carrying a resolved state. A top-level review summary has no such state and is
not one of these.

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
non-blocking. Where the reviewer wrote no decoration, read one from the thread
rather than treating it as blocking.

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
one decision and one commit. Say what the group is before asking.

## Writing the reply

- Reply in the thread and resolve it once the work it asked for is done. One reply, stating what you did or why you did not, and nothing else: no restating the comment, no thanks, no summary of the change. A thread you did not act on stays open, with your reason in it.

## Note

Generated by the ai-plugin-sdk build. Edit the plugin's own sources instead.
