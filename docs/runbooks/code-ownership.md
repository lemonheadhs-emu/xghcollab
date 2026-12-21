# Code ownership

Who owns which paths in this repository, how to find out, and why a pull
request can be approved by the person who wrote it.

Ownership is a file, not a Slack message. `.github/CODEOWNERS` is in the
repository, so it is reviewed like code, it changes in a pull request like
anything else, and it cannot quietly drift away from what the team agreed.

## The map

```
# Default owner for everything in this repository.
*                               @lemonheadhs-emu/team-platform

# Core money logic. Last match wins, so this overrides the rule above.
/src/domain/                   @lemonheadhs-emu/team-core

# Operational documentation.
/docs/runbooks/                @lemonheadhs-emu/team-platform

# The training overlay.
/curriculum/                   @lemonheadhs-emu/team-web
```

| Path              | Owner           | Accountable for                                    |
| ----------------- | --------------- | -------------------------------------------------- |
| `/src/domain/`    | `team-core`     | Pricing, tax, discount and order rules — the money |
| `/docs/runbooks/` | `team-platform` | Operational runbooks and policies                  |
| `/curriculum/`    | `team-web`      | The training material, which is not the product    |
| everything else   | `team-platform` | The default                                        |

The default owner matters as much as the specific rules. A path nobody
thought about is still owned by somebody, and it is owned by
`team-platform` rather than by nobody.

## How the patterns resolve

Two rules, and the second one surprises people.

**Within the file, the last matching pattern wins.** `/src/domain/` appears
after `*`, so a change to `src/domain/pricing.ts` is owned by `team-core` and
not by the default. Keeping a rule that a later rule deliberately overrides is
worth doing: it records that the override was intended rather than accidental.

**Between files, only one location is ever read.** GitHub looks for
`CODEOWNERS` in `.github/`, then in `docs/`, then in the repository root, and
stops at the first one it finds. A `CODEOWNERS` in the root does not add to the
one in `.github/` — it is never read at all.

To see which pattern applies, open a pull request that touches both
`src/domain/` and `docs/runbooks/` and read the **Reviewers** box. GitHub shows
the owner it resolved.

```bash
# the people and teams GitHub asked for review
gh api repos/<owner>/<repo>/pulls/<number>/requested_reviewers \
  --jq '.users[].login, .teams[].slug'
```

**That endpoint goes empty.** GitHub withdraws the request to a team as soon
as a member of that team approves, so on a pull request that has been reviewed
it answers `{"users":[],"teams":[]}` — and the team that was asked is no longer
visible anywhere in it. The request is still on the record, in the timeline:

```bash
gh api repos/<owner>/<repo>/issues/<number>/timeline \
  --jq '.[] | select(.event == "review_requested") | "\(.created_at) \(.requested_team.slug)"'
```

```
2026-12-21T05:42:02Z team-core
2026-12-21T08:05:39Z team-platform
```

Two requests, for two owners: `team-core` for the paths under `src/domain/`,
and `team-platform` for everything else in the same pull request. GitHub asks
for **every** owner any changed path has, not for the most specific one.

## Who to ask

| Team            | What it owns                       | Has `push` here |
| --------------- | ---------------------------------- | --------------- |
| `team-core`     | `src/domain/` — the money logic    | yes             |
| `team-platform` | Everything else, runbooks included | yes             |
| `team-web`      | `curriculum/` — the training kit   | no              |

An owner has to be able to push, not merely to read. `team-web` has no access
to this repository, so it is named as the owner of `curriculum/` but is never
actually asked to review anything here.

Two invariants matter more than the names:

- **Every team named in `CODEOWNERS` must contain somebody other than the pull
  request author.** If the owning team is only the author, no code-owner
  approval can ever be given, and the pull request is stuck.
- **An owner needs `push` on the repository.** `read` can comment; `triage`
  can comment and label. Neither can approve.

## What the platform enforces

| Behaviour                                              | Where it lives    | State here                      |
| ------------------------------------------------------ | ----------------- | ------------------------------- |
| GitHub asks the owning team to review                  | `CODEOWNERS`      | on                              |
| A pull request may not merge without an owner's review | branch protection | not switched on yet             |
| A ruleset that requires a code-owner review            | ruleset rule      | off — that rule is the paid one |

Auto-requesting and requiring are different things. Auto-requesting puts the
team in the **Reviewers** box, which is a request and can be ignored. Requiring
is what stops the merge button.

The native code-owner requirement lives in branch protection, not in the
ruleset, and it is available on a public repository on the Free plan. The
ruleset rule that does the same thing is the paid variant, and it is off here —
which is why this repository gets auto-requesting from the ruleset and
requiring from branch protection.

## The rule the platform cannot express

The native rule asks one question per path: _did an owner of this path
approve?_ It cannot ask the question the team actually cares about: _was that
owner somebody other than the author?_

Those look like the same question. They are not. The author is usually an
owner, so the platform ends up waiting for an approval that only the author
could give — and GitHub will not let the author approve their own pull
request. The pull request is then stuck with no error that explains why. The
rule is about _paths_; independence of review is a different property, and it
takes code to say it.

The `codeowner-approval` job in CI says it in one line:

> an approving review, on this pull request, from a member of the owning team,
> **who is not the pull request author**.

It works like this:

- it resolves the owner of every path the pull request touched, using the same
  last-match-wins rule the file uses;
- it resolves that team to its members;
- it fails unless an approving review came from one of those members, and that
  member is not the author.

Two details make it a gate rather than a report:

- **It reads `CODEOWNERS` from the base branch, not from the pull request.** A
  job that runs the pull request's own copy of the script is running the
  author's code, and the author could edit the script to exit 0. The pull
  request's number and author still come from the event, so the check is still
  about _this_ pull request.
- **It fails loudly when it cannot see the team.** A missing credential and an
  empty member list look the same to a careless script — "nobody approved" —
  and they are different failures. The second one hides a broken gate; the
  first one is the gate working.

## How to request an exception

An exception is a change to `.github/CODEOWNERS`, made in a pull request like
any other. It is not a comment on a pull request and it is not a message to
somebody. The point is that it is visible, reviewable, and dated.

1. **Name the path and the replacement owner.** "Let this one through" is not
   an exception; "/src/domain/pricing.ts is owned by team-core" is.
2. **Ask the team you are taking ownership away from.** A change to the map
   that the losing team never saw is a change to the map that does not hold.
3. **Keep it in the file, and take it out again.** A `CODEOWNERS` entry is
   permanent until somebody removes it, and it applies to every later pull
   request as well as this one. If the exception is for one pull request,
   either make the entry specific enough to say so, or open a follow-up pull
   request that reverts it.
4. **Say why in the pull request.** The next person to read the file will find
   the rule and want to know whether it is still needed.

If the exception is "this pull request should merge without a review at all",
that is the ruleset bypass, not `CODEOWNERS`. `team-core` has one, in
`pull_request` mode. Use it for an incident rather than for a deadline, and
announce it in the pull request before the merge — the audit trail shows it
either way.

## Known gaps

- **The native code-owner requirement is not on `main` yet.** Until it is, the
  map decides who is _asked_, not who is _required_, and the CI job is the
  only thing that fails a pull request for an ownership reason.
- **Both ownership jobs are red on every pull request.** They check out the
  base branch and run `curriculum/scripts/check-codeowners.sh` and
  `check-branch-name.sh` from it — which is the point, because a job that runs
  the pull request's own copy of the script is running the author's code. The
  consequence is that **the script has to be on `main` before the pull request
  that turns the gate on**. While it is not, both jobs die the same way:
  ```
  bash: curriculum/scripts/check-codeowners.sh: No such file or directory
  ##[error]Process completed with exit code 127.
  ```
  Exit 127 is a missing file, not a failed gate, and a job that fails for a
  reason that has nothing to do with the change is a job people learn to
  ignore.
- **`ORG_TOKEN` is not set, so the team call cannot work yet.** `GITHUB_TOKEN`
  is scoped to one repository and answers 404 for
  `orgs/<org>/teams/<team>/members`. Team membership is an organization
  question, so the job reads it with the `ORG_TOKEN` secret:
  ```bash
  gh auth token | gh secret set ORG_TOKEN --repo lemonheadhs-emu/xghcollab
  ```
  Refreshing the `gh` token issues a new one and revokes the old, so the secret
  has to be set again whenever that happens.
- **Neither new job is a required check.** The ruleset still requires only
  `verify (24)`, `verify (25)` and `pr-title`, so a pull request with both
  ownership jobs red can still merge — which is exactly what PR #32 did. A gate
  nobody waits for is a report.
- **The job judges a pull request by the map that was already on `main`.** That
  is deliberate — a pull request that changes the map is reviewed under the old
  one — but it means the pull request that _adds_ `CODEOWNERS` is judged by
  whatever owned those paths before it existed.
- **Nothing here checks this document.** The lab's verifier confirms that the
  file exists and carries a provenance footer. It cannot tell whether the map
  is right, or whether the rules above are the ones the team follows.

## Command reference

```bash
# who GitHub asked for review
gh api repos/<owner>/<repo>/pulls/<number>/requested_reviewers \
  --jq '.users[].login, .teams[].slug'

# who GitHub asked for review, including the requests it has withdrawn
gh api repos/<owner>/<repo>/issues/<number>/timeline \
  --jq '.[] | select(.event == "review_requested") | "\(.created_at) \(.requested_team.slug)"'

# the reviews on a pull request, with their states
gh api repos/<owner>/<repo>/pulls/<number>/reviews \
  --jq '.[] | "\(.user.login) \(.state)"'

# the paths a pull request touched
gh api repos/<owner>/<repo>/pulls/<number>/files --jq '.[].filename'

# the members of a team
gh api orgs/<org>/teams/<team>/members --jq '.[].login'

# who the ruleset requires, and who may bypass it
gh api repos/<owner>/<repo>/rulesets \
  --jq '.[] | {id, name, bypass_actors}'
```

<!-- produced-by: Lab 07 — ownership-codeowners -->
