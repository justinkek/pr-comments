---
name: review-comments
description: List the unresolved inline review comments on a pull request, label each one, and work through them one at a time. Use when the user wants to see, work through or address open review comments.
---

# Working through a pull request's review comments

Running this skill is the go-ahead for the read-only command below, and for
nothing else. Each fix, reply and resolve is asked for separately.

## Usage

```
/pr-comments-review-comments [<pull request URL or number>]
```

With no argument, the pull request is the one for the current branch.

## Listing the threads

Only review threads anchored to a line carry a resolved state, and the REST
API does not expose it, so the list comes from one GraphQL call:

```sh
gh api graphql --paginate \
  --field owner="$(gh repo view --json owner --jq .owner.login)" \
  --field repo="$(gh repo view --json name --jq .name)" \
  --field number="$(gh pr view --json number --jq .number)" \
  --raw-field query='query($owner:String!,$repo:String!,$number:Int!,$endCursor:String){repository(owner:$owner,name:$repo){pullRequest(number:$number){reviewThreads(first:100, after:$endCursor){pageInfo{hasNextPage endCursor} nodes{isResolved isOutdated path line originalLine comments(first:100){nodes{author{login} body url}}}}}}}' \
  --jq '.data.repository.pullRequest.reviewThreads.nodes[] | select(.isResolved==false)'
```

`--paginate` walks the pages only while the query keeps its `$endCursor`
variable and its `pageInfo{hasNextPage endCursor}` selection. Drop either and a
review past its first hundred threads is cut off with nothing to show for it.

Where `gh pr view` finds no pull request for the branch, say so and stop. Never
guess a number. Where the call is refused, say what was refused and stop.

## What to list

One entry per thread, keyed on its root comment, with every reply under it
collapsed to one line. Resolved threads are left out. Threads from bots are
kept.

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

Present thread one in full, then ask to go ahead or skip. Never move on by
yourself.

- On go ahead: make the change, report it, then stop and wait before the next
  thread.
- On skip: confirm, then present the next thread.

Threads keep their numbers throughout, so they can be steered by number at any
point.
