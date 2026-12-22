# Release

How to ship, what a stuck deployment is waiting for, and what to do when a
release went out that should not have. Read this at 2am.

Two things are easy to confuse here: a **deployment** is a recorded act of
deploying a commit to an environment, and a **release** is a named, tagged
artifact with notes. They are separate objects, they are created by different
commands, and only one of them is gated by a human.

## Two paths

|                | staging                                    | production                                |
| -------------- | ------------------------------------------ | ----------------------------------------- |
| Trigger        | automatic, on every push to `main`         | manual `workflow_dispatch` only           |
| Job            | `deploy-staging`                           | `deploy-production`                       |
| Human approval | none                                       | one required reviewer: `lemonheadhs-mate` |
| Branch policy  | protected branches only (`main` qualifies) | one custom policy, `main`                 |
| Observed time  | ~11–27s                                    | 8m44s waiting for a human, then 10s       |

A push to `main` can **never** reach production. The job carries
`if: github.event_name == 'workflow_dispatch' && inputs.target == 'production'`,
so the trigger that staging listens to is one production refuses.

## What a deployment is here

`build` installs, tests, packages a tarball and uploads it as an artifact. The
deploy job downloads it and runs `ls -l orders-api.tgz`. Nothing is shipped to a
host: the artifact and the deployment record are the deliverable. The mechanism
is the point — an environment gate, a deployment history, and an approval trail.

Only a job carrying an `environment:` key produces a deployment object at all.
A job without it runs, succeeds, and leaves nothing in the history.

## Ship to staging

It already happened when you merged:

```
run 50951148015  push  success  ref=main
  build :: success
  deploy-staging :: success
  deploy-production :: skipped
```

To do it again without merging anything:

```bash
gh workflow run release.yml --ref main -f target=staging
```

## Ship to production

Four steps, and the third one is not yours.

**1. Dispatch.**

```bash
gh workflow run release.yml --ref main -f target=production
```

**2. Watch it wait.** The run goes to `waiting` on `deploy-production`. This is
the gate working, not a stuck build. The job has not started and will not start
until a reviewer approves it.

```bash
gh run list --workflow release.yml
gh api repos/lemonheadhs-emu/xghcollab/actions/runs/$RUN_ID/pending_deployments
```

**3. Approve it as the required reviewer.** The environment names
`lemonheadhs-mate`, so the approval has to come from that account. Approving as
yourself does not satisfy it. Use their token for the one command rather than
switching your session:

```bash
RUN_ID=$(gh run list --repo lemonheadhs-emu/xghcollab --workflow release.yml \
  --limit 1 --json databaseId --jq '.[0].databaseId')

GH_TOKEN="$(gh auth token --user lemonheadhs-mate)" gh api --method POST \
  repos/lemonheadhs-emu/xghcollab/actions/runs/$RUN_ID/pending_deployments \
  -f environment=production -f state=approved
```

**4. Watch it complete.** On run `50961595154` the deployment sat in `waiting`
from `03:16:56` to `03:25:40` — 8m44s of human, and then 10s of pipeline. The
waiting is the feature.

## Reject an accidental production deploy

Same dispatch, then the same call with `state=rejected`:

```bash
gh api --method POST repos/lemonheadhs-emu/xghcollab/actions/runs/$RUN_ID/pending_deployments \
  -f environment=production -f state=rejected
```

**A rejected deployment reads as a failure.** Run `50963630594` ended:

```
deploy-production :: failure
deployment 8746649257: waiting 03:30:33 -> failure 03:36:40
```

Three things follow, and each one looks wrong if you do not expect it:

- The run is **red**. The workflow conclusion is `failure`. A red run on the
  release workflow is what "nobody shipped that" looks like.
- **There are no step logs.** The job was rejected before it started, so
  `gh run view --log-failed` answers `log not found`. There is nothing to read,
  because no step ever ran.
- The deployment **stays in the history**, with a `failure` status. The record
  of the thing you did not ship is part of the audit trail, and that is
  intentional — do not delete it to make the history tidy.

## Who approved what

The deployment object does **not** record the approver. Its status list names
the workflow's _actor_, which is who triggered the run, not who said yes:

```
deployment 8746395747  success 03:25:50  by=lemonheadhs
```

The approval is a different object, on the workflow run:

```bash
gh api repos/lemonheadhs-emu/xghcollab/actions/runs/$RUN_ID/approvals \
  --jq '.[] | "\(.user.login) \(.state) \(.comment)"'
```

```
lemonheadhs-mate approved
```

and for the rejected one, `lemonheadhs-mate rejected`. This is the endpoint that
answers "who approved the production deploy at 3am". Once a deployment is no
longer pending, `pending_deployments` is empty — so asking the pending endpoint
after the fact finds nothing, and that silence is not evidence that nobody
approved it.

## Publish a release

```bash
gh release create v0.1.2 --generate-notes --title "v0.1.2" --repo "$REPO_SLUG"
```

`--generate-notes` builds the notes from **merged pull requests**, not from
commits. Each bullet is a PR title, its author, and its link:

```
* [Lab 06] feat: extend ci with more gates by @lemonheadhs in .../pull/30
```

Two commits in one pull request produce one bullet, and the commit messages
themselves appear only behind the **Full Changelog** link. So the notes are
exactly as good as the PR titles, which is what the `pr-title` required check is
protecting.

The first release is a special case. With no earlier _release_ to diff against,
the notes list every merged pull request back to #1 and the Full Changelog link
is a plain commit list rather than a compare. A tag that has no release attached
does not count as a previous release.

## Roll back

Revert on `main` and dispatch again. Production's branch policy allows `main`,
so the way to ship an earlier state is a revert commit on that branch, not a
re-dispatch at an old tag — see Known gaps for why the latter is untested.

## Known gaps

- **An admin can still deploy to production without a reviewer.** Both
  environments answer `can_admins_bypass: true`, which is the "Allow
  administrators to bypass configured protection rules" setting and is on by
  default. The rule that stops a merge does not necessarily stop a deploy. We
  have not exercised the bypass; it is documented here because it is the one
  hole in "production must never ship without a human saying yes".
- **The release pipeline never runs on a pull request.** It triggers on `push`
  to `main` and on dispatch, so the first time a change to `release.yml` runs is
  after it has merged. Lint it before merging — `actionlint` and `zizmor` both
  read it locally.
- **Dispatch takes a target, not a version.** There is no input for "deploy this
  tag". `gh workflow run --ref <tag>` would select an older ref, but production's
  branch policy names `main` and a tag is not `main`, so that path is expected
  to be refused by the policy. Untested; if you need it, test it and write down
  what happened.
- **The kit's audit script does not record approvals.**
  `curriculum/scripts/audit-trail.sh` reads deployments and their creators. The
  approver lives on the run's `approvals` endpoint, which that script does not
  query, so its report cannot answer who approved a deploy.
- **Nothing here checks this document.** The lab's verifier confirms the file
  exists and carries a provenance footer. It cannot tell whether the procedure
  above is the one you actually follow.

## Command reference

```bash
# ship
gh workflow run release.yml --ref main -f target=staging
gh workflow run release.yml --ref main -f target=production

# what is running, and what is waiting
gh run list --workflow release.yml
gh api repos/$REPO_SLUG/actions/runs/$RUN_ID/pending_deployments

# approve or reject, as the required reviewer
GH_TOKEN="$(gh auth token --user "$TEACHME")" gh api --method POST \
  repos/$REPO_SLUG/actions/runs/$RUN_ID/pending_deployments \
  -f environment=production -f state=approved

# the deployment history
gh api repos/$REPO_SLUG/deployments \
  --jq '.[] | "\(.id) \(.environment) \(.ref) \(.creator.login)"'

# one deployment's status history
gh api repos/$REPO_SLUG/deployments/<id>/statuses --jq '.[] | "\(.state) \(.created_at)"'

# who approved, and who rejected
gh api repos/$REPO_SLUG/actions/runs/$RUN_ID/approvals \
  --jq '.[] | "\(.user.login) \(.state)"'

# the environments and their gates
gh api repos/$REPO_SLUG/environments/production \
  --jq '{can_admins_bypass, deployment_branch_policy, rules: [.protection_rules[] | .type]}'
gh api repos/$REPO_SLUG/environments/production/deployment-branch-policies

# publish
gh release create <tag> --generate-notes --title "<tag>" --repo "$REPO_SLUG"

# regenerate notes against a chosen baseline
gh api --method POST repos/$REPO_SLUG/releases/generate-notes \
  -f tag_name=<tag> -f previous_tag_name=<earlier-tag> --jq .body
```

<!-- produced-by: Lab 08 — release-environments -->
