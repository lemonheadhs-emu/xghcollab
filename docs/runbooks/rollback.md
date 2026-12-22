# Rollback

Undoing a release that should not have shipped, or should not have shipped in
the state it shipped in.

Three different things can be wrong, and they are undone by three different
mechanisms. Mixing them up is how a rollback turns into an outage.

| Thing              | What it is                                    | How it is undone                                               |
| ------------------ | --------------------------------------------- | -------------------------------------------------------------- |
| A commit on `main` | the code that was shipped                     | revert it, and push — the pipeline does the rest               |
| A deployment       | a recorded act of deploying to an environment | deploy the previous state; there is no "un-deploy"             |
| A release          | a tag and a set of notes                      | nothing — a release is a record, not a pointer to what is live |

The third one is the one people get wrong. Deleting a release does not change
what is running anywhere, and the release is usually the only artefact that
says what you shipped.

## Where things stand right now

| Tag      | Commit     | Cut from              | Notes                                    |
| -------- | ---------- | --------------------- | ---------------------------------------- |
| `v0.1.2` | `ea0656a4` | `main`                | the last release deployed to production  |
| `v0.1.3` | `68e0c21d` | `hotfix/tax-rounding` | the hotfix; tagged off the hotfix branch |

| Environment  | Last deployment | Commit                          |
| ------------ | --------------- | ------------------------------- |
| `staging`    | `8750867847`    | `11873426` (post-hotfix `main`) |
| `production` | `8746395747`    | `ea0656a4` (v0.1.2)             |

Staging carries the hotfix and production does not. That gap is a fact about
the two environments, not a bug, and it is the thing to check first when you
decide whether a rollback is needed at all.

## Roll back the code

Revert on `main`. The push is the whole deployment: the release workflow's
`push` trigger builds and deploys to staging without asking anybody.

```bash
git switch main
git pull origin main
git revert 68e0c21          # undo just the hotfix
# or, to undo the merge itself:
# git revert -m 1 11873426
git push origin main
```

The revert commit is an ordinary commit, so it goes through the ordinary gate:
one approving review, `verify (24)`, `verify (25)`, `pr-title`, and the
conventional-commit message rule. A rollback that cannot pass its own pipeline
is a rollback you cannot complete.

`git revert` rather than `git reset` — a reset rewrites `main`, and `main` is
protected by a ruleset that will refuse the push.

## Roll back production

The revert does not touch production. Production only ships when somebody
dispatches it and somebody else approves:

```bash
gh workflow run release.yml --ref main -f target=production
```

Then the required reviewer approves it, the same way a normal production
deploy does — see `release.md`. The approval is not a formality that a
rollback gets to skip: the gate does not know that the thing it is gating is a
revert.

## Why you cannot simply re-deploy the old tag

The obvious shortcut — "deploy v0.1.2 again" — is not available here, for two
reasons that are separate:

- **Production's branch policy names `main`.** A deployment whose ref is a tag
  does not match the policy, so it is refused. To ship from somewhere else you
  have to add that ref to the policy, which for `main` you do not want to do.
- **The dispatch takes a target, not a version.** The workflow's input is
  `target: staging | production`. There is no "deploy this tag" input.
  `gh workflow run --ref <tag>` would select an older ref to run the workflow
  from, and the resulting deployment would carry that ref — which the branch
  policy would then refuse.

Neither path is exercised in this repository. If you need one, test it and
write down what the platform actually answered.

The practical consequence: **rolling back means putting the old code back on
`main` and shipping `main` again.** The tag is a label on a piece of history,
not a deployment target.

## The release stays

After a revert, `v0.1.3` still exists and still points at `68e0c21` — a commit
that `main` no longer contains. That is correct, and it is the point:

- The tag is the answer to "what did we ship?". It is a record of a decision,
  and decisions are not edited after the fact.
- Deleting the release removes the record without changing what is running,
  which loses the only evidence that the hotfix ever happened.
- The notes are generated from merged pull requests, so they describe what the
  platform knew at the time. They will not mention a revert that came later.

If the release must say something about what happened afterwards, edit the
notes rather than deleting the release:

```bash
gh release edit v0.1.3 --repo lemonheadhs-emu/xghcollab --notes-file notes.md
```

## What a revert does not undo

- **Configuration and environment state.** A revert changes code. A flag that
  was flipped in production, a secret that was rotated, an environment's
  protection rules — none of them come back.
- **Data.** A migration that ran stays run. A revert that assumes the schema
  is back is a revert that will fail at runtime in a way that looks like a
  code bug.
- **Artifacts.** The tarball published as `v0.1.3` is still downloadable and
  still installable, because it is addressed by its own name.
- **The hotfix branch.** `hotfix/tax-rounding` still exists and still carries
  the fix. If the hotfix is abandoned, leave the branch and the tag in place
  and say so in the release notes; deleting a published tag is rewriting
  history for everybody else to read.

## Roll forward instead

Sometimes the fix is not the revert. If the problem is a configuration value, a
dependency, or something that needs a second change, the cheaper path is a new
commit on `main` that corrects it, shipped the same way.

Roll back when the change itself was wrong. Roll forward when it was right
and something around it was not. The release notes of the next release should
say which one you did.

## Known gaps

- **A rollback is a normal pull request here, and it is slow.** It waits for an
  approving review and for both `verify` legs. That is the cost of not having
  a break-glass path for deployments, and this repository has one for merges
  (the `team-core` bypass) but not for deployments — `can_admins_bypass` is on
  for the environments, but it bypasses the _reviewer_, not the pipeline.
- **There is no version input on the dispatch**, so "ship the previous
  release" is not expressible. See above.
- **Reverting a merge and reverting a commit are different operations.**
  `git revert -m 1 <merge>` takes the whole branch; `git revert <commit>`
  takes the one change. With a single-commit hotfix they coincide, which is
  not true in general.
- **Nothing here checks this document.** The lab's verifier confirms the file
  exists and carries a provenance footer. It cannot tell whether the procedure
  above is the one you actually follow.

## Command reference

```bash
# what is deployed where, right now
gh api repos/lemonheadhs-emu/xghcollab/deployments?per_page=20 \
  --jq '.[] | "\(.id) \(.environment) \(.ref) \(.sha[0:8])"'

# the tags, and what each one points at
gh api repos/lemonheadhs-emu/xghcollab/releases \
  --jq '.[] | "\(.tag_name) \(.target_commitish) \(.created_at)"'

# undo the code, and ship it
git switch main && git pull origin main
git revert <commit>
git push origin main

# ship the revert to production
gh workflow run release.yml --ref main -f target=production

# say something about it in the notes, rather than deleting the release
gh release edit v0.1.3 --repo lemonheadhs-emu/xghcollab --notes-file notes.md
```

<!-- produced-by: Lab 09 — hotfix-path -->
