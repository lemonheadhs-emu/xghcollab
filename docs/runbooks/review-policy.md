# Review policy

How a change gets reviewed here, what happens when a reviewer asks for
changes, and who is allowed to merge without an approval.

## Who reviews what

| Repository     | Who may approve                                               | Approvals required |
| -------------- | ------------------------------------------------------------- | ------------------ |
| `xghcollab`    | a `team-core` member who is not the author                    | 1                  |
| `platform-api` | a member with `push` on the repository, other than the author | 1                  |
| `shared-lib`   | a member with `push` on the repository, other than the author | 1                  |
| `web-app`      | a member with `push` on the repository, other than the author | 1                  |

The rules that apply to every pull request:

- **The author never approves their own pull request.** GitHub rejects the
  attempt, and rightly so — you cannot be an independent reviewer of your own
  work.
- **One approval is required.** More is welcome, not required.
- **The approver needs `push` on the repository.** `read` and `triage` cannot
  approve. `triage` lets someone comment and label, nothing more.
- **Only `APPROVED` counts.** `COMMENTED` is not an approval, and neither is a
  comment left in the conversation.
- **`CHANGES_REQUESTED` blocks the merge.** While a reviewer has asked for
  changes, the pull request cannot be merged until that reviewer approves it or
  dismisses their own review. That only bites once required-review protection
  is in place — see the Known gaps section at the end.

## What to do when a reviewer asks for changes

Requesting changes is not a stronger way of saying no. It means _not until this
is fixed_, and it leaves you with something to do.

1. **Answer with code, not with a message.** Replying in the thread to explain
   why the code is right is a conversation, not a fix. The reviewer has to be
   able to look at the diff and approve it.
2. **Push the fix as a commit.** The reviewer wants to see the change they
   asked for in the diff, not described in a message.
3. **Get the same reviewer to approve.** Pushing a commit does not clear the
   request. GitHub does not throw away an old review when you push, so that
   reviewer has to approve it again, or dismiss their own review.
4. **Do not merge the code into `main` while a reviewer has asked for
   changes.** The only way to merge it is for that reviewer to approve, or to
   dismiss their own review. Merging it anyway is not an option, and neither
   is closing this pull request and opening a new one from the same branch —
   that just starts over with no review history. The one exception is the
   bypass described below, and it has to be announced before the merge.

Inline comments are for the finding itself — attached to the line that should
change. Put the summary of what you want changed in the review body, where it
is read as a whole.

## Who may merge without an approval

Two things can merge a pull request that nobody approved. Both leave a record.

- **An admin, on a branch protected the classic way.** If a pull request has
  no approval, an admin can merge it anyway by using the admin override. The
  override shows up in the pull request's timeline and in the repository's
  audit trail.
- **Somebody named in a ruleset.** A ruleset applies to admins as well. The
  only people who can skip the gate are the roles and teams listed in its
  `bypass_actors` — the bypass has to be handed to them by name.

Under classic protection, `lemonheadhs` is the only person who can use the
override, because they are the only admin in the organization. Under a ruleset
that is no longer enough: the bypass has to be granted to somebody by name,
and an admin who is not on that list is bound like everyone else.

When you use it:

- A bypass is for an incident, not for a deadline.
- Say so in the pull request before the merge, with the reason.
- A merge that skipped the gate without saying why is a mistake, and the audit
  trail will show it.

## Reviewing from the command line

A review state is set by a **review**, not by a comment. `gh pr comment` adds a
message to the conversation and does nothing else — it has no review state, so
it never counts as an approval.

```bash
gh pr review <number> --approve
gh pr review <number> --request-changes --body "what needs to change"
gh pr review <number> --comment --body "a note, no state"

# An inline comment on a single line:

gh api --method POST repos/<owner>/<repo>/pulls/<number>/comments \
  -f body='...' -f commit_id=<sha> -f path=src/domain/tax.ts -f line=<n> -F side=RIGHT

# To act as another reviewer for a single command, use that account's token
# rather than switching your session:

GH_TOKEN="$(gh auth token --user <handle>)" gh pr review <number> --approve --repo <owner>/<repo>
```

## Known gaps

- **The gate is not enforced.** `main` has neither branch protection nor a
  ruleset, so a pull request can be merged with no review at all — which is
  exactly what happened to PR #26, merged with an empty review list. Until one
  of them is configured, every rule in this document is a convention the team
  follows rather than something the platform enforces, and nothing will show
  that the gate was skipped.
- **`platform-api`, `shared-lib` and `web-app` cannot get an approval at
  all.** `lemonheadhs` is an admin on all three. `lemonheadhs-mate` has `read`
  on the first two and `triage` on the third, and neither permission allows an
  approval. So the only person who could approve a pull request there is the
  person who wrote it — and nobody may approve their own work. The rule above
  cannot be met on those three repositories. Either give a team `push` on them,
  or take them out of the rule. Whichever you pick, write it here.

<!-- produced-by: Lab 04 — code-review -->
