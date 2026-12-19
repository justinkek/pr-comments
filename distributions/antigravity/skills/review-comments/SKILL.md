---
name: review-comments
description: List the unresolved inline review comments on a pull request, label each one, and work through them one at a time. Use when the user wants to see, work through or address open review comments.
---

# Working through a pull request's review comments

Running this skill is the go-ahead for the read-only commands below, and for
nothing else. Each fix is asked for separately. Nothing is written to the pull
request, no reply and no resolve, unless the rules this plugin prints say to
and the person has said to go ahead on that thread.

## Usage

```
/pr-comments-review-comments [<pull request URL or number>]
```

With no argument, the pull request is the one for the current branch. Only the
pull request in the repository the checkout belongs to is read, not one in a
fork of it.

## Listing the threads

Only review threads anchored to a line carry a resolved state, and the REST
API does not expose it, so the list comes from one GraphQL call:

```sh
pull_request="" # the URL or number the skill was given, or empty for the current branch

gh api graphql --paginate \
  --field owner="$(gh repo view --json owner --jq .owner.login)" \
  --field repo="$(gh repo view --json name --jq .name)" \
  --field number="$(gh pr view $pull_request --json number --jq .number)" \
  --raw-field query='query($owner:String!,$repo:String!,$number:Int!,$endCursor:String){repository(owner:$owner,name:$repo){pullRequest(number:$number){reviewThreads(first:100, after:$endCursor){pageInfo{hasNextPage endCursor} nodes{isResolved isOutdated path line originalLine comments(first:100){nodes{author{login} body url}}}}}}}' \
  --jq '.data.repository.pullRequest.reviewThreads.nodes[] | select(.isResolved==false)'
```

`--paginate` walks the pages only while the query keeps its `$endCursor`
variable and its `pageInfo{hasNextPage endCursor}` selection. Drop either and a
review past its first hundred threads is cut off with nothing to show for it.

Where `gh pr view` finds no pull request, for the branch or for what was given,
say so and stop. Never guess a number. Where the call is refused, say what was refused and stop.

## What to list

One entry per thread, keyed on its root comment, with every reply under it
collapsed to one line, in the order the call returned them. Resolved threads
are left out. Threads from every author are kept, bots included. A review's
summary and a comment in the conversation are not threads and are not listed.

The call's output is raw material. Write each entry out in the form below, and
work the label out yourself from the whole thread.

Label and recommend as the rules this plugin prints say. One entry reads:

```
1. issue (blocking) src/pay.ts:42 (outdated)
   [@reviewer](https://github.com/owner/repo/pull/123#discussion_r...)
   > the comment, quoted
   ↳ @author: the reply, on one line
   - asks for: the refund path to handle a zero amount
   - recommend: fix it
```

`(outdated)` only where the anchored code has changed since. After the list,
give the count on one line. Where there are none, say the pull request has no
unresolved inline comments.

## Working through them

Right after the list, present thread one in full: its number out of the total,
its label, its anchor, its link, the whole comment and every reply under it,
and the recommendation. Then ask:

> Go ahead, or skip?

Weigh the whole thread before asking. A reply may have answered the question,
narrowed what is asked or withdrawn it.

- On go ahead: write the four lines the rules ask for before a fix, make the
  change, report it, then stop and wait before the next thread. Where the
  recommendation is an answer or a reply rather than a fix, give its words
  instead and change no code.
- On skip: confirm, then present the next thread and change nothing.

Never move on by yourself, and never resolve a thread the person did not ask
you to resolve.

Threads that share a root cause and a fix are presented as one named group,
under one go ahead or skip. Make its changes together, suggest one commit for
the group, and wait for the person to confirm before the next thread.

Threads keep their numbers throughout, so they can be steered by number at any
point, as in "skip 3" or "do 5 next". Every time a thread is presented, its
link is with it.
