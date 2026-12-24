# Offboarding

Somebody is leaving. This is the checklist. **The order matters.**

Removing somebody is easy. Removing _all_ of somebody is not, because access
arrives in three separate layers and the layer people forget is the one that
keeps reading things open.

## What access actually exists

Three layers, and every grant in this organization belongs to exactly one of
them:

| Layer                    | Where it lives                             | What it grants here                                                                |
| ------------------------ | ------------------------------------------ | ---------------------------------------------------------------------------------- |
| **Direct collaborator**  | `repos/{o}/{r}/collaborators`              | `admin` on `xghcollab`, for `lemonheadhs` only                                     |
| **Team membership**      | `orgs/{o}/teams/{t}`                       | `team-core`, `team-platform`: push on `xghcollab`; `team-web`: triage on `web-app` |
| **Organization default** | `default_repository_permission` on the org | **`read` on every repository in the organization**                                 |

The third row is the one people forget. This organization's
`default_repository_permission` is `read`, so **every org member has read
access to every repository in the org** — including `platform-api` and
`shared-lib`, which no team reaches at all.

That is what the departing person's effective access looked like:

| Repository     | Effective permission | From                                 |
| -------------- | -------------------- | ------------------------------------ |
| `xghcollab`    | `write`              | `team-core` / `team-platform` (push) |
| `platform-api` | `read`               | the organization default             |
| `shared-lib`   | `read`               | the organization default             |
| `web-app`      | `triage`             | `team-web`                           |

So "remove them from the teams" alone would have left read access to three
repositories. The organization membership is what removes it, which is why
the order below puts it last.

## The order

1. **Capture** a credential, so you can prove the access is gone afterwards.
2. **Teams first**, then the organization.
3. **Prove** the access is gone.
4. **Revoke** the credential.
5. **Re-invite** them, if the labs need a rerun.

## 1. Capture a credential

```bash
TEACH_TOKEN="$(gh auth token --user "$TEACHME")"
```

You cannot "try an action as them" once the credential is gone, so the
credential has to outlive the removal — by exactly one step. Step 3 is what
uses it, and step 4 is what spends it.

## 2. Teams first, then the organization

```bash
gh api --method DELETE "orgs/$ORG/teams/$TEAM_CORE/memberships/$TEACHME"
gh api --method DELETE "orgs/$ORG/teams/$TEAM_PLATFORM/memberships/$TEACHME"
gh api --method DELETE "orgs/$ORG/teams/$TEAM_WEB/memberships/$TEACHME"
gh api --method DELETE "orgs/$ORG/memberships/$TEACHME"
```

**All three teams.** `team-platform` owns `*` and `/docs/runbooks/` in
`.github/CODEOWNERS`, and it is the only team besides `team-core` with push on
the main repository. Leave a departing person in it and the code-owner gate
silently loses its second reviewer. The walkthrough for this lab names only
`team-core` and `team-web`; that omission is a defect in the walkthrough, not
a decision — a colleague removed from `team-platform` is not really removed.

The order within the step matters too. Removing the organization membership
first leaves the team memberships dangling, and the next `DELETE` answers 404
— which reads like "already gone" and hides the fact that the team memberships
were never removed.

## 3. Prove the access is gone

**The check in the lab walkthrough cannot fail on a public repository.** It
reads the repository with the departing person's credential:

```bash
GH_TOKEN="$TEACH_TOKEN" gh api "repos/$REPO_SLUG" --jq .full_name
```

Every repository in this organization is `public`, so that read succeeds for
anyone at all — the credential's access is irrelevant to the outcome. The
command always answers, whether the person is a member or was removed an hour
ago. It is a check that cannot fail, and a check that cannot fail is not a
check.

Two rules fall out of that:

- **Reading a public repository is not evidence.** Everyone can.
- **Opening an issue on a public repository is not evidence either.** Issue
  creation is not gated by push access: a credential whose repository
  permission is `push: false` can still open one. A write against a public
  repository is not a privilege probe.

Ask the organization and the teams directly, because membership is the thing
being tested:

```bash
GH_TOKEN="$TEACH_TOKEN" gh api "orgs/$ORG/memberships/$TEACHME"                        # 404
GH_TOKEN="$TEACH_TOKEN" gh api "orgs/$ORG/teams/$TEAM_CORE/memberships/$TEACHME"       # 404
GH_TOKEN="$TEACH_TOKEN" gh api "orgs/$ORG/teams/$TEAM_PLATFORM/memberships/$TEACHME"   # 404
GH_TOKEN="$TEACH_TOKEN" gh api "orgs/$ORG/teams/$TEAM_WEB/memberships/$TEACHME"        # 404
```

Each answers 404 — there is no membership to read. That is the proof, and it
is a proof about the membership rather than about a public read.

**What "gone" looks like.** With the org and team memberships removed, the
departing person's effective permission on every repository was nothing. The
read they still have on the public repositories is not an access grant:

```bash
gh api "repos/$REPO_SLUG/collaborators/$TEACHME/permission" --jq .role_name
# read
```

`read` there is the public read. The permission you want to see is `none` on a
private repository, and on a public one it is indistinguishable from `read` —
which is the same reason the walkthrough's check does not work.

## 4. Revoke the credential

Only once the access is proven gone:

```bash
gh auth logout --user "$TEACHME"
```

**This revokes, it does not merely forget.** `gh auth logout` deletes the
account's GitHub CLI OAuth token at GitHub, and copies of that token used
elsewhere stop working. A token issued outside the CLI — a personal access
token — is only removed locally, with a warning that it was not revoked.

That has a consequence for step 5, and it is the one the walkthrough does not
mention: **a revoked credential cannot accept an invitation.** If the
re-invite leaves the membership `pending`, accepting it needs a credential
that still works. Either accept before you revoke, or hold a separately
issued credential for that one call.

## 5. Re-invite them, if the labs need a rerun

The organization membership alone is not enough. The teammate must be back in
the teams too, or the review, the bypass and the code-owner approval all fail
on the next run.

```bash
gh api --method PUT "orgs/$ORG/memberships/$TEACHME" --jq .state
gh api --method PUT "orgs/$ORG/teams/$TEAM_CORE/memberships/$TEACHME"
gh api --method PUT "orgs/$ORG/teams/$TEAM_PLATFORM/memberships/$TEACHME"
gh api --method PUT "orgs/$ORG/teams/$TEAM_WEB/memberships/$TEACHME"
```

**Then check the state**, because a re-invited member can be left `pending`
until they accept:

```bash
gh api "orgs/$ORG/memberships/$TEACHME" --jq .state
```

In this drill it came back `active` immediately. Do not rely on that. A
`pending` member passes a check that only asks "active or pending", and still
**cannot approve a pull request** — which is exactly what the next pull
request needs.

If it is `pending`, accept it with the departing person's own credential,
while it still works:

```bash
GH_TOKEN="$TEACH_TOKEN" gh api --method PUT "user/memberships/orgs/$ORG"
```

Order: the organization membership first, then the acceptance, then the teams
— a team membership cannot become active while the organization membership is
still pending.

## The drill as performed here

| Step | Command                                   | Answer               |
| ---- | ----------------------------------------- | -------------------- |
| 1    | `gh auth token --user lemonheadhs-mate`   | a token              |
| 2    | `DELETE` the three teams, then the org    | all four removed     |
| 3    | `GET orgs/…/memberships/lemonheadhs-mate` | **404**              |
| 3    | `GET orgs/…/teams/team-*/memberships/…`   | **404** on all three |
| 4    | `gh auth logout --user lemonheadhs-mate`  | not run yet          |
| 5    | `PUT orgs/…/memberships/lemonheadhs-mate` | `active`             |
| 5    | `PUT orgs/…/teams/team-*/memberships/…`   | all three restored   |

And the state to confirm at the end:

```bash
gh api "orgs/$ORG/memberships/$TEACHME" --jq .state                                  # active
for t in team-core team-platform team-web; do
  gh api "orgs/$ORG/teams/$t/members" --jq '[.[].login] | join(", ")'
done
gh api "repos/$REPO_SLUG/collaborators/$TEACHME/permission" --jq .role_name         # write
```

`write` on the main repository is correct: it is what `team-core` and
`team-platform` grant, and this person is in both.

## What a real enterprise runs

| Step                         | Why                                                                |
| ---------------------------- | ------------------------------------------------------------------ |
| Revoke the SSO session       | Their token stops working everywhere, not just in the repositories |
| Remove the IdP account       | The group membership is the source of truth, not the repository's  |
| Remove the repository access | The teams' repository grants, in the order above                   |
| Rotate the shared secrets    | A credential they had is a credential they still have              |
| Check the audit log          | What did they push, merge or download in their last week           |

On GitHub Enterprise with EMU, deprovisioning at the identity provider does
the first three steps automatically. Without EMU, "they still had access to
three repositories" is a real and common incident — and the audit log is how
you find out what they did with it.

## Known gaps

- **There is no audit log here.** The organization audit log answers 404 on
  the Free plan, so "what did they do in their last week" is not answerable
  from the platform in this organization. The reconstruction in
  `curriculum/scripts/audit-trail.sh` is the closest thing available, and it
  covers merges and deployments, not API reads.
- **The proof cannot distinguish "removed" from "public".** On a public
  repository, `role_name` is `read` whether the person is a member or not.
  Only the organization and team endpoints can tell the two apart, which is
  why they are the ones to ask.
- **`gh auth logout` revokes, so the re-invite and any acceptance have to be
  ordered around it.** A `pending` membership and a revoked credential
  together leave the person in an organization they cannot act in — a state
  that looks like success to a check that only asks "active or pending".
- **Nothing here checks this document.** The lab's verifier confirms the file
  exists and carries a provenance footer. It cannot tell whether the order
  above is the one you actually follow when somebody leaves.

## Command reference

```bash
# capture the credential before anything is removed
TEACH_TOKEN="$(gh auth token --user "$TEACHME")"

# teams first, then the organization
gh api --method DELETE "orgs/$ORG/teams/$TEAM_CORE/memberships/$TEACHME"
gh api --method DELETE "orgs/$ORG/teams/$TEAM_PLATFORM/memberships/$TEACHME"
gh api --method DELETE "orgs/$ORG/teams/$TEAM_WEB/memberships/$TEACHME"
gh api --method DELETE "orgs/$ORG/memberships/$TEACHME"

# prove it - ask about the membership, not about a public read
GH_TOKEN="$TEACH_TOKEN" gh api "orgs/$ORG/memberships/$TEACHME"
GH_TOKEN="$TEACH_TOKEN" gh api "orgs/$ORG/teams/$TEAM_CORE/memberships/$TEACHME"

# what access did they have, and where did it come from
gh api "orgs/$ORG" --jq .default_repository_permission
gh api "repos/$REPO_SLUG/collaborators/$TEACHME/permission" --jq .role_name
gh api "repos/$REPO_SLUG/collaborators?affiliation=direct" --jq '.[].login'
gh api "orgs/$ORG/teams/$TEAM_CORE/repos" --jq '.[] | "\(.full_name) \(.permissions.push)"'

# revoke - and remember that this revokes a CLI OAuth token
gh auth logout --user "$TEACHME"

# re-invite, accept, and restore every team
gh api --method PUT "orgs/$ORG/memberships/$TEACHME" --jq .state
GH_TOKEN="$TEACH_TOKEN" gh api --method PUT "user/memberships/orgs/$ORG"
gh api --method PUT "orgs/$ORG/teams/$TEAM_CORE/memberships/$TEACHME"
gh api --method PUT "orgs/$ORG/teams/$TEAM_PLATFORM/memberships/$TEACHME"
gh api --method PUT "orgs/$ORG/teams/$TEAM_WEB/memberships/$TEACHME"

# confirm the end state
gh api "orgs/$ORG/memberships/$TEACHME" --jq .state
gh api "orgs/$ORG/teams/$TEAM_PLATFORM/members" --jq '[.[].login] | join(", ")'
```

<!-- produced-by: Lab 12 — governance-drill -->
