# The development process

How a change gets from an idea to running in production, and what the team
does around it.

This document is the **procedure**. It says what happens, in what order, who
does it, and what must be true to move on. The reasoning behind each rule —
why it exists, and which platform mechanism enforces it — lives in
[collaboration.md](collaboration.md). Read that for the _why_; read this for the
_what_.

If you are joining the team, start at [Your first week](#your-first-week).

## How to read this

### Placeholders

Text in angle brackets is a placeholder. Replace them once, for your
organisation, and you are done:

| Placeholder  | What it means                              |
| ------------ | ------------------------------------------ |
| `<org>`      | your organisation login                    |
| `<repo>`     | the repository the work happens in         |
| `<team>`     | the team that owns it                      |
| `<area>`     | a path or area with its own owner          |
| `<trunk>`    | the branch everything merges into — `main` |
| `<teammate>` | a colleague who is not you                 |

### Requirement language

The words MUST, MUST NOT, SHOULD, SHOULD NOT and MAY are used as RFC 2119
requires: MUST and MUST NOT are absolute, SHOULD and SHOULD NOT are strong
recommendations with exceptions, and MAY is genuinely optional.

That distinction is the point of this document. A rule written as "the author
MUST open an issue before writing code" survives a team that disagrees with
it — the disagreement becomes a change to this document, not a quiet violation.
A rule written as "issues should be opened first" survives nothing.

A team MAY downgrade a SHOULD to a MAY, and SHOULD NOT to MUST NOT, by saying
so in this document. It SHOULD NOT silently ignore one.

### The two kinds of activity

Most of this document is about **one change**, moving through the flow. That is
where the work happens, and it is per-change.

Some work is not per-change and does not belong on that path. Planning decides
what the team will work on _next_. A release batches many changes. An incident
is an event, not a step. Access is reviewed on a calendar. Retiring a service
happens once.

Those live under [The recurring practices](#the-recurring-practices). Putting
them on the per-change path is the most common way a process document goes
wrong: the path stops describing one journey and starts describing everything.

### Roles

Four roles, and the definitions are in [The roles](#the-roles). In short: the
**author** writes the change, the **reviewer** approves it, the **releaser**
ships it, and the **area owner** is accountable for it. Every role has one
named holder at any moment. Nobody holds two of them for the same change.

### What "done" means

For a change: it is running in production and behaving, or it has been
deliberately not shipped and the decision is recorded.

For a phase of work that is not a change: the exit condition written on it.

There is no third meaning. If you cannot tell whether something is done, the
exit condition is missing — fix that, not the judgement.

## The flow at a glance

| #   | Step         | Artifact                         | Exit condition                                                      |
| --- | ------------ | -------------------------------- | ------------------------------------------------------------------- |
| 1   | **Intake**   | an issue                         | it states the problem, and it is not a duplicate                    |
| 2   | **Classify** | a tier on the issue              | the tier is set, and any decision record exists                     |
| 3   | **Plan**     | acceptance criteria on the issue | someone other than the author agrees with them                      |
| 4   | **Build**    | a branch and a pull request      | the pull request is open, and the checks have run                   |
| 5   | **Review**   | an approving review              | the review is `APPROVED`, and every thread is resolved              |
| 6   | **Verify**   | a green check run                | every required check passed on the current commit                   |
| 7   | **Ship**     | a deployment and a release       | the change is in production, or the release notes say why it is not |
| 8   | **Run**      | an observation                   | the change is behaving, or it is rolled back                        |

Two things decide how much of this a change goes through: its **tier** (step 2)
and whether it **touches production** (step 7).

## 1. Intake

A change arrives as an issue. Not a chat message, not a branch name, not a
todo in someone's head — an issue, because an issue is the only one of those
with an address, an owner and a way to be closed.

The issue is the place the change is described, argued about, and closed. If
the same work also exists in a chat, the two will diverge.

1. **Open the issue from the template.** The template decides what you must
   answer before you start. If the template is not asking the right questions,
   change the template — do not skip it.
2. **State the problem, not the solution.** What is wrong, who it is wrong for,
   and what it costs. The solution is a proposal and belongs in the discussion.
3. **Label it.** One category, one severity, and the label that says which
   **tier** it is. A triage taxonomy nobody applies is worse than none, because
   the filtered view then lies.
4. **Close duplicates — and point them at the survivor.** A duplicate is a
   real report. Closing it without a link throws away the reporter's context.

**Artifact:** an issue with a problem statement, labels, and an assignee.

**Exit condition:** the issue states a problem someone else can act on, and is
not a duplicate.

**If it stalls:** an issue that cannot be written down is usually a problem that
has not been agreed yet. That is a discussion, not an issue — see step 2.

**Typical commands:**

```bash
gh issue create --title "Export order report as CSV" --label "enhancement" --label "standard"
gh issue list --label "needs-triage" --state open
```

**Keywords:** [GitHub Issues](https://docs.github.com/en/issues) · [Issue types](https://docs.github.com/en/issues/tracking-your-work-with-issues/using-issues/managing-issue-types) · [Issue and pull request templates](https://docs.github.com/en/communities/using-templates-to-encourage-useful-issues-and-pull-requests/about-issue-and-pull-request-templates) · [Discussions](https://docs.github.com/en/discussions)

## 2. Classify

Before anyone writes code, the change gets a **tier**. The tier decides how
much process it gets, so that a typo fix does not pay for a schema change.

| Tier         | Who approves                        | Decision record                    | Release approval | Independent second reviewer    |
| ------------ | ----------------------------------- | ---------------------------------- | ---------------- | ------------------------------ |
| **Routine**  | one reviewer, or none for docs-only | no                                 | no               | no                             |
| **Standard** | one reviewer, other than the author | only if it changes how others work | no               | no                             |
| **Elevated** | one reviewer, other than the author | **yes**                            | **yes**          | **yes**, with domain knowledge |

**Elevated** covers, without limitation: changes to a data schema; changes to
authentication or authorisation; billing; secrets and credentials; customer
data; public API contracts; and anything that changes how other teams work.
**A security fix is always Elevated**, whatever else it touches.

A change can be Elevated because of _what it touches_ and never because of how
big it is. A three-line fix to an authorisation check is Elevated. A thousand-line
refactor of leaf code is not.

1. **Set the tier on the issue.** If it is wrong, change it — that is cheap
   before the work starts and expensive afterwards.
2. **Decide whether it needs a decision record.** If the change settles
   something the team will have to live with — an approach, a trade-off, a
   policy — write the record _before_ the change, not after. See
   [decision records](#decision-records).
3. **Decide whether it needs a design or proposal step.** Anything that changes
   a shared interface, a public contract, or the shape of the system gets a
   short proposal, reviewed before implementation.

**Artifact:** a tier on the issue, and a decision record if the tier requires one.

**Exit condition:** the tier is set, and anything the tier requires exists.

**If it stalls:** if nobody can agree on the tier, the change is not yet
understood. Start a discussion.

**Typical commands:**

```bash
gh issue edit 42 --add-label "elevated"
gh api repos/<owner>/<repo>/rulesets --jq '.[] | {id, name, target}'
```

**Keywords:** [Rulesets](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets) · [Protected branches](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-protected-branches/about-protected-branches) · [CODEOWNERS](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/customizing-your-repository/about-code-owners) · [About teams](https://docs.github.com/en/organizations/organizing-members-into-teams/about-teams)

## 3. Plan

The change is scoped before it is written. This is the step people skip, and
it is the one that makes the later steps cheap.

1. **Write the acceptance criteria on the issue.** Not the implementation — the
   observable conditions that will be true when it is done. Someone other than
   the author MUST be able to read them and tell whether they are met.
2. **Say what you are deliberately not doing.** The scope that you wrote down
   and did not do is the scope that does not get argued about later.
3. **Split it if it is more than one thing.** A change that fixes two things
   is two changes, and two changes get reviewed twice as fast. Where you split,
   the follow-up gets its own issue.
4. **Get agreement on the criteria.** A teammate other than the author MUST
   agree that the criteria describe the change. This is cheap now and
   expensive later.

**Artifact:** acceptance criteria on the issue, agreed by someone other than
the author.

**Exit condition:** the criteria are written, agreed, and could be checked by a
stranger.

**If it stalls:** if the criteria cannot be written, the change is too vague to
build. Go back to intake and state the problem more precisely.

**Typical commands:**

```bash
gh project item-add <project-number> --owner <org> --url https://github.com/<org>/<repo>/issues/42
gh issue edit 42 --add-milestone "v1.4"
```

**Keywords:** [About Projects](https://docs.github.com/en/issues/planning-and-tracking-with-projects/learning-about-projects/about-projects) · [Iteration fields](https://docs.github.com/en/issues/planning-and-tracking-with-projects/understanding-fields/about-iteration-fields) · [Customizing views](https://docs.github.com/en/issues/planning-and-tracking-with-projects/customizing-views-in-your-project) · [Planning and tracking work](https://docs.github.com/en/issues/tracking-your-work-with-issues/learning-about-issues/planning-and-tracking-work-for-your-team-or-project)

## 4. Build

The change is written on a branch, and offered for review.

1. **Branch from `<trunk>`, named for its kind and its issue.** For example
   `feat/42-export-report` or `fix/101-tax-rounding`. The convention MUST be
   enforced by a check, not agreed in a document — see
   [collaboration.md](collaboration.md).
2. **Commit in small, logical pieces.** Each commit does one thing and passes
   the checks on its own. A commit that only works after the next one is not
   reviewable and not revertible.
3. **Write the commit message in the house shape.** Type, optional scope, then
   a lowercase imperative subject. The subject states _what changed and, where
   it is not obvious, why_. A subject that only says what changed is a subject
   a reader has to guess at.
4. **Never put a credential on a branch.** Not even a test one. See
   [Security](#security).
5. **Open the pull request against `<trunk>`.** Title it in the house shape,
   and fill in the body: what changed, which issue it closes, how it was
   verified. The body is what a reviewer reads first.
6. **Link the issue.** The pull request MUST carry the machine-followable link
   that closes it when it merges. This is what makes "which change delivered
   this" a query rather than an investigation.

**Artifact:** a branch, a pull request with a filled body, and the linked issue.

**Exit condition:** the pull request is open, the link to the issue is present,
and the checks have run at least once.

**If it stalls:** if the change has grown past its criteria, stop and split it
rather than continuing. See step 3.

**Typical commands:**

```bash
git switch -c feat/42-export-report && git commit -am "feat: export the order report as CSV"
gh pr create --title "Export order report as CSV" --body "Fixes #42"
```

**Keywords:** [Branches](https://docs.github.com/en/pull-requests/reference/branches) · [Commits](https://docs.github.com/en/pull-requests/reference/commits) · [Push protection](https://docs.github.com/en/code-security/concepts/secret-security/push-protection) · [Linking a pull request to an issue](https://docs.github.com/en/issues/tracking-your-work-with-issues/using-issues/linking-a-pull-request-to-an-issue)

## 5. Review

A reviewer responds. This is a state machine, not a favour — see
[collaboration.md](collaboration.md) for what each state means.

1. **A reviewer picks it up.** Every engineer is eligible to review. The
   reviewer MUST be someone other than the author.
2. **The reviewer checks the change against the acceptance criteria**, not
   only against the code. A change that meets its criteria but does not solve
   the issue has failed.
3. **Inline comments go on the line.** The finding attaches to code that can
   change. The summary of what must change goes in the review body.
4. **"Request changes" means _not until this is fixed_.** It blocks the merge,
   and it leaves the author something to do.
5. **The author answers with code.** Push the fix with a test that fails
   without it, and get the same reviewer to approve. A comment explaining why
   the code is right is a conversation, not a fix.
6. **Every thread is resolved before the merge.** An unresolved thread is an
   unfinished review.

**Artifact:** an approving review, with every thread resolved.

**Exit condition:** the review is `APPROVED`, it is the last approval before
the merge, and no thread is open.

**If it stalls:** if the reviewer and the author cannot agree, the area owner
decides. The decision and its reason go on the pull request.

**Typical commands:**

```bash
gh pr review 42 --request-changes --body "the filter type is too loose"
gh pr review 42 --approve
```

**Keywords:** [Pull request reviews](https://docs.github.com/en/pull-requests/reference/pull-request-reviews) · [Required reviews](https://docs.github.com/en/pull-requests/how-tos/review-pull-requests/approving-a-pull-request-with-required-reviews) · [Commenting on a pull request](https://docs.github.com/en/pull-requests/how-tos/review-pull-requests/commenting-on-a-pull-request) · [CODEOWNERS](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/customizing-your-repository/about-code-owners)

## 6. Verify

The automated checks decide, not a person's confidence. A check that runs "when
someone remembers" is not a check.

1. **Every required check MUST pass on the current commit.** Not on an earlier
   commit of the branch.
2. **A required check that has not reported blocks the merge.** A check that is
   _skipped_ usually does not. If a required check can silently skip, it will.
3. **A new push invalidates the old approval.** The approval has to be the
   last one before the merge. This is why you push the fix and then get
   re-approved, rather than approving and then pushing.
4. **A check that fails intermittently is a bug in the test**, and is fixed as
   one. The triage procedure is in the runbook for it; the short version is
   that you find what the result depends on and remove the dependency.

**Artifact:** a green run of every required check, on the head commit.

**Exit condition:** every required check passed, and none is missing or
skipped.

**If it stalls:** if a check has been failing for everyone, the check is the
problem. Fix the check in its own pull request so it can be reviewed on its
own merits.

**Typical commands:**

```bash
gh run list --workflow ci.yml --branch feat/42-export-report
gh api repos/<owner>/<repo>/commits/<sha>/check-runs --jq '.check_runs[] | "\(.name) \(.conclusion)"'
```

**Keywords:** [GitHub Actions](https://docs.github.com/en/actions) · [Workflow syntax](https://docs.github.com/en/actions/reference/workflows-and-actions/workflow-syntax) · [Events that trigger workflows](https://docs.github.com/en/actions/reference/workflows-and-actions/events-that-trigger-workflows) · [Protected branches](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-protected-branches/about-protected-branches)

## 7. Ship

The change goes out. Most changes go out automatically; some need a human to
say yes.

**Two speeds, deliberately different:**

- **Every merged change is deployed to the non-production environment,
  automatically.** If that fails, the merge was not actually safe.
- **Production is a separate, manual step.** It waits for a named human to
  approve. A change reaches production only when somebody says so, and the
  fact that they said so is recorded.

1. **Merge.** The merge is itself the release of the change into the trunk.
   Squash it if your convention says so, so the trunk history stays readable.
2. **Deploy to the non-production environment automatically**, on every merge.
3. **For a production-bound change, dispatch the production deployment and
   wait for it to stop.** The wait is the gate working, not a stuck build.
4. **Approve it — as the person the environment names.** The environment names
   a reviewer. Approving as yourself does not satisfy it.
5. **Cut the release.** The release is a tagged artifact with notes. Its notes
   are generated from the merged pull requests, so the pull request titles are
   what the notes will say. A release is not a deployment and is not the same
   thing as it.

**Artifact:** a deployment record, and a release with notes.

**Exit condition:** the change is in production, or the release notes say
plainly why it is not.

**If it stalls:** if the production deployment is waiting, someone has to
approve or reject it. Rejecting is a normal outcome and is recorded as one.

**Typical commands:**

```bash
gh workflow run release.yml --ref main -f target=production
gh release create v0.1.2 --generate-notes --title "v0.1.2"
```

**Keywords:** [Managing environments](https://docs.github.com/en/actions/how-tos/deploy/configure-and-manage-deployments/manage-environments) · [Reviewing deployments](https://docs.github.com/en/actions/how-tos/deploy/configure-and-manage-deployments/review-deployments) · [About releases](https://docs.github.com/en/repositories/releasing-projects-on-github/about-releases) · [Automatically merging a pull request](https://docs.github.com/en/pull-requests/how-tos/merge-and-close-pull-requests/automatically-merging-a-pull-request)

## 8. Run

The change is in production. Now find out whether it is working.

1. **Watch the signals you shipped it with.** A change with no signal is a
   change you cannot learn from.
2. **Confirm it is behaving.** Compare against what the acceptance criteria
   said. If the criteria are not observable in production, that is a defect in
   the criteria, not in the change.
3. **Roll back if it is not.** A rollback is a normal pull request — see
   [Release management](#release-management). It goes through the same gate as
   any other change, because the gate does not know it is gating a rollback.
4. **Close the issue.** The merge closes it, if the link was there. If it is
   still open, the link was missing.

**Artifact:** an observation that the change is behaving, and a closed issue.

**Exit condition:** the change is behaving in production, or it has been rolled
back and the rollback is recorded.

**If it stalls:** if you cannot tell whether it is working, that is the first
thing to fix. See [Observability](#observability).

**Typical commands:**

```bash
gh api repos/<owner>/<repo>/deployments --jq '.[] | "\(.id) \(.environment) \(.created_at)"'
gh run list --workflow release.yml --limit 5
```

**Keywords:** [Viewing workflow run history](https://docs.github.com/en/actions/how-tos/monitor-workflows/view-workflow-run-history) · [Managing environments](https://docs.github.com/en/actions/how-tos/deploy/configure-and-manage-deployments/manage-environments) · [About releases](https://docs.github.com/en/repositories/releasing-projects-on-github/about-releases) · [Adding a security policy](https://docs.github.com/en/code-security/how-tos/report-and-fix-vulnerabilities/configure-vulnerability-reporting/add-security-policy)

## The concerns

Four things run alongside every change. They are not phases — a change does not
"enter" security and then leave it. Each concern states what it demands **at
each step**, because a concern that says what it demands "in general" is not a
constraint on anything.

### Security

The concern: a credential or a secret must not exist anywhere it can be read,
and a vulnerability must not reach production by being nobody's job.

- **Intake** — An issue describing a vulnerability is Elevated before any work
  starts, whatever else it touches.
- **Classify** — The tier is decided before implementation, not after.
- **Plan** — If the change touches authentication, authorisation, secrets or
  customer data, the acceptance criteria MUST include how it is verified, not
  only what it does.
- **Build** — No credential is written onto a branch, including a test one. The
  scanner runs on every push, not on a schedule.
- **Review** — The reviewer checks for the failure mode, not only the happy
  path.
- **Verify** — The secret scan and the dependency audit are required checks.
  They are not advisory.
- **Ship** — An Elevated change does not reach production until its release
  approval is given.
- **Run** — If a credential does leak, the order is fixed: **rotate first, then
  remove, then record.** See [Incident response](#incident-response).

**Keywords:** [Push protection](https://docs.github.com/en/code-security/concepts/secret-security/push-protection) · [Configuring advanced setup for code scanning](https://docs.github.com/en/code-security/how-tos/find-and-fix-code-vulnerabilities/configure-code-scanning/configuring-advanced-setup-for-code-scanning) · [Adding a security policy](https://docs.github.com/en/code-security/how-tos/report-and-fix-vulnerabilities/configure-vulnerability-reporting/add-security-policy)

### Quality

The concern: what shipped is what was tested, and the tests mean something.

- **Intake** — A bug report without a reproduction is still an issue, but it
  carries the label that says it cannot be reproduced yet.
- **Plan** — The acceptance criteria are the thing the tests will check. If
  they cannot be turned into assertions, they are not specific enough yet.
- **Build** — The fix for a defect comes with a test that fails without it. A
  fix without a test is half a fix.
- **Review** — The reviewer looks at the tests as well as the code: does this
  test fail if the change is reverted?
- **Verify** — The coverage of the changed lines is a required check. New
  behaviour gets a test; a changed behaviour gets a changed test.
- **Ship** — The artifact that is deployed is the one that was built and
  verified. It is promoted between environments, not rebuilt.
- **Run** — A check that fails intermittently is fixed as a bug in the test,
  not re-run until it is green.

**Keywords:** [GitHub Actions](https://docs.github.com/en/actions) · [Workflow syntax](https://docs.github.com/en/actions/reference/workflows-and-actions/workflow-syntax) · [Protected branches](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-protected-branches/about-protected-branches)

### Observability

The concern: you find out from the system's behaviour, not from a customer's
email.

- **Intake** — A report of a production symptom is an incident, and goes to
  [Incident response](#incident-response) as well as to intake.
- **Plan** — The acceptance criteria say what will be observable when this is
  done. If nothing will be observable, the change is not observable later
  either.
- **Build** — The change ships with the signal that would have caught it: a
  log line, a metric, a counter, a health check.
- **Review** — The reviewer asks what this change would look like from the
  outside, and whether anything would have noticed it going wrong.
- **Verify** — The build produces something that can be observed, not just
  something that compiles.
- **Ship** — The deployment is observable while it is happening, so a bad
  release is seen rather than inferred.
- **Run** — The signal is checked. A change with no signal is closed on the
  strength of the merge, which is not evidence.

**Keywords:** [Viewing workflow run history](https://docs.github.com/en/actions/how-tos/monitor-workflows/view-workflow-run-history) · [Managing environments](https://docs.github.com/en/actions/how-tos/deploy/configure-and-manage-deployments/manage-environments) · [Workflow commands](https://docs.github.com/en/actions/reference/workflows-and-actions/workflow-commands)

### Traceability and records

The concern: any question about who did what, when, and on whose authority has
an answer.

- **Intake** — The issue is the first record. It is never deleted; it is
  closed, with the reason.
- **Plan** — A decision that will outlive the conversation is written down
  where it can be found. See [decision records](#decision-records).
- **Build** — The commit says what changed and why, in the house shape.
- **Review** — The review is a review, not a comment. A comment carries no
  approval and blocks nothing.
- **Verify** — The check run is the evidence that the check happened.
- **Ship** — The deployment record and the release notes are the evidence that
  it shipped, and who authorised it.
- **Run** — The incident record, if there was one, names what happened and what
  was changed so it cannot happen the same way twice.

**Keywords:** [Linking a pull request to an issue](https://docs.github.com/en/issues/tracking-your-work-with-issues/using-issues/linking-a-pull-request-to-an-issue) · [About releases](https://docs.github.com/en/repositories/releasing-projects-on-github/about-releases) · [Pull request reviews](https://docs.github.com/en/pull-requests/reference/pull-request-reviews)

## The recurring practices

Work that is not per-change. Each of these has its own cadence, and each is a
place where the process itself gets maintained.

### Planning

Decides what the team will work on next. Runs on a cadence, not per change.

The planning practice MUST produce a list of changes with, for each one, the
issue it comes from, its tier, and the acceptance criteria already written.
A change entering the flow without acceptance criteria is a change that will
stall at step 3.

Planning also decides which Elevated changes need a decision record _before_
the sprint starts, not during it.

**Typical commands:**

```bash
gh project list --owner <org>
```

**Keywords:** [About Projects](https://docs.github.com/en/issues/planning-and-tracking-with-projects/learning-about-projects/about-projects) · [Iteration fields](https://docs.github.com/en/issues/planning-and-tracking-with-projects/understanding-fields/about-iteration-fields) · [Planning and tracking work](https://docs.github.com/en/issues/tracking-your-work-with-issues/learning-about-issues/planning-and-tracking-work-for-your-team-or-project)

### Release management

Batches changes into releases. A release is a tagged artifact with notes; a
deployment is a recorded act of deploying to an environment. They are separate
objects and separate commands.

- **What goes in a release** is decided, not accumulated. Changes go in
  because they are ready, not because the date arrived.
- **Release notes are generated from the merged pull requests.** The notes are
  therefore exactly as good as the pull request titles, which is one more
  reason the title convention is enforced by a check.
- **A release that is only documentation** is still a release, and is still
  tagged.
- **Rolling back** means reverting on `<trunk>` and shipping `<trunk>` again.
  It does not mean re-deploying an old tag: the production branch policy names
  the branch, and a tag is not that branch. The revert is a normal pull
  request and goes through the normal gate.
- **Deleting a release removes the record without changing what is running.**
  Edit the notes instead.
- **Roll back when the change was wrong; roll forward when it was right and
  something around it was not.** Say which one you did in the next release's
  notes.

**Typical commands:**

```bash
gh release create v0.1.2 --generate-notes --title "v0.1.2"
```

**Keywords:** [About releases](https://docs.github.com/en/repositories/releasing-projects-on-github/about-releases) · [Releasing projects on GitHub](https://docs.github.com/en/repositories/releasing-projects-on-github) · [Automatically merging a pull request](https://docs.github.com/en/pull-requests/how-tos/merge-and-close-pull-requests/automatically-merging-a-pull-request)

### Incident response

Production is broken. Runs per event.

1. **Establish the facts.** What is the symptom, when did it start, what
   changed just before.
2. **Stabilise.** Stop the bleeding. A rollback is a normal pull request and
   takes as long as the gate takes.
3. **If it is a security incident, the order is fixed: rotate, then remove,
   then record.** Removing the value from the repository while the credential
   is still valid leaves a working credential in somebody's hands with nothing
   left to show it was ever noticed. Rotation happens at the provider, and the
   new credential is issued before the old one is revoked.
4. **If it needs to ship before `<trunk>` can accept it**, there is an
   emergency path, and it is recorded. See [the emergency path](#the-emergency-path).
5. **Record it.** What broke, when, what was done, in what order, and what was
   changed so it cannot happen the same way twice.
6. **Own the corrective work.** A corrective action has one owner, an absolute
   date, and an entry in the normal backlog. A postmortem without a corrective
   action is a reading exercise.

**Typical commands:**

```bash
gh api repos/<owner>/<repo>/deployments/<id>/statuses --jq '.[] | "\(.state) \(.created_at)"'
```

**Keywords:** [Reviewing deployments](https://docs.github.com/en/actions/how-tos/deploy/configure-and-manage-deployments/review-deployments) · [Push protection](https://docs.github.com/en/code-security/concepts/secret-security/push-protection) · [Adding a security policy](https://docs.github.com/en/code-security/how-tos/report-and-fix-vulnerabilities/configure-vulnerability-reporting/add-security-policy)

### Access management and review

Who can do what, and what happens when someone leaves.

**Granting access:**

- Access is granted to a **team**, not to a person as an exception. The team
  holds the permission; the members hold the role. When the person leaves, the
  next person joins the team and nothing about the repository has to change.
- Every repository has an owner, including the paths nobody thought about.
  "No owner" is not a neutral state.
- Ownership is a file in the repository, so it is reviewed like code and cannot
  drift quietly from what the team agreed.
- Every owning team MUST contain somebody other than the pull request's
  author, and MUST have write access to the repository. An owning team that
  contains only the author can never approve anything, and the pull request is
  stuck.

**Reviewing access, on a calendar:**

- Compare the current membership of each team against the ownership map and
  the areas people actually work in.
- Remove anyone who has moved, and anyone who has left.

**Removing someone, in this order:**

1. **Capture a credential**, so you can prove the access is gone afterwards.
   You cannot act as them once it is gone.
2. **Remove the team memberships first, then the organisation membership.**
   The other order leaves the team memberships dangling and the next removal
   appears to have already happened.
3. **Prove the access is gone**, by asking the endpoints that answer about the
   membership. Reading a public repository proves nothing — everyone can read a
   public repository, and anyone can open an issue on one.
4. **Revoke the credential.** Revoking is not forgetting: a token issued
   outside the tooling is only removed locally, with a warning that it was not
   revoked.
5. **Re-invite, if the work needs a rerun** — the organisation membership
   first, then the acceptance, then the teams. A revoked credential cannot
   accept an invitation.

**Typical commands:**

```bash
gh api orgs/<org>/teams/<team>/members --jq '.[].login'
```

**Keywords:** [About teams](https://docs.github.com/en/organizations/organizing-members-into-teams/about-teams) · [Managing team access to an organization repository](https://docs.github.com/en/organizations/managing-user-access-to-your-organizations-repositories/managing-repository-roles/managing-team-access-to-an-organization-repository) · [Setting base permissions for an organization](https://docs.github.com/en/organizations/managing-user-access-to-your-organizations-repositories/managing-repository-roles/setting-base-permissions-for-an-organization)

### Deprecation

Retiring a thing: a service, a feature, a dependency, a repository.

1. **Announce it, with a date and a reason.** A deprecation nobody was told
   about is an outage later.
2. **Find the users.** The ownership map and the access review tell you who
   depends on what.
3. **Give a migration path**, and a real one.
4. **Keep the record.** Delete the code, keep the decision record that says why
   it was deleted and what replaced it.
5. **Do not rewrite history.** A published tag stays published. If something
   must be corrected, correct it forward and say so.

**Typical commands:**

```bash
gh api repos/<owner>/<repo>/environments --jq '.[].name'
```

**Keywords:** [About releases](https://docs.github.com/en/repositories/releasing-projects-on-github/about-releases) · [Managing environments](https://docs.github.com/en/actions/how-tos/deploy/configure-and-manage-deployments/manage-environments) · [Setting base permissions for an organization](https://docs.github.com/en/organizations/managing-user-access-to-your-organizations-repositories/managing-repository-roles/setting-base-permissions-for-an-organization)

## The roles

Four roles. Each has exactly one named holder for any given change, and no one
holds two of them for the same change.

**The author** — writes the change and owns it. The author MUST NOT approve
their own change, and MUST NOT be the only person who understands it. If the
author cannot finish, the change is handed over explicitly, with a comment on
the pull request saying so.

**The reviewer** — a colleague other than the author who reviews the change
and approves it. Every engineer is eligible to review; nobody needs a
permission to do it. The reviewer decides whether the change meets its
acceptance criteria and whether the code is fit to ship. A reviewer MAY
request changes, and that blocks the merge until it is addressed and approved
again. The reviewer MAY refuse to approve, and does not need a reason beyond
the one they give on the pull request.

**The releaser** — ships the change to production. The releaser MUST be
someone other than the author for an Elevated change. The releaser checks that
the release approval is in place, and that the release notes are right. The
releaser MAY decline to ship, and that is a normal outcome, recorded as one.

**The area owner** — accountable for an area of the system, and the person a
question about that area goes to. The area owner owns the ownership map for
their area, decides what needs a decision record, and is the tie-breaker when
a reviewer and an author cannot agree. The area owner MUST NOT be the only
person who can do their job — every role has a documented successor.

**Who can stop the line.** The author, the reviewer, the releaser and the area
owner can each stop a change. Stopping is not a failure of trust; it is the
mechanism working. Stopping MUST be recorded on the pull request, with the
reason.

## What we measure

Five measures, chosen because they are about outcomes rather than tools, and
therefore survive a change of technology:

| Measure                             | What it tells you                                                 |
| ----------------------------------- | ----------------------------------------------------------------- |
| **Change lead time**                | how long a change takes from commit to production                 |
| **Deployment frequency**            | how often changes reach production                                |
| **Failed deployment recovery time** | how long it takes to restore service after a failed deployment    |
| **Change fail rate**                | the share of deployments that cause an incident                   |
| **Deployment rework rate**          | the share of deployments that are unplanned work to fix something |

Measured over time, these five tell you whether the process is working. They
are deliberately independent of what the pipeline is built with.

A team MUST NOT set a target on any of them without agreeing first what the
target buys. A target on deployment frequency alone is a target on rushing.

## Changing this process

This document is maintained, not frozen. It states how work SHOULD be done; the
records of what was actually done are kept elsewhere, in the pull requests,
deployments and incident records, and they are never edited.

- **This document has one owner.** The area owner of the process itself, named
  in the same way as any other area.
- **A change to it is a pull request, reviewed like any other change.** The
  rules in here apply to it.
- **It moves through states: draft, in review, current, superseded.** A
  superseded version stays readable; it is not deleted. A rule that was once
  believed and is now wrong is worth keeping, because somebody will wonder.
- **Lowering a rule is as much a change as raising one.** If a team decides
  that a MUST is too strong, that decision goes in here, in the open, with the
  reason. It does not become an exception that lives in someone's head.
- **When a rule is not being followed, the first question is whether the rule
  or the world changed.** Fix the rule if the world changed. If the rule is
  right, fix the world, and expect the exception to show up in the records.

### Decision records

A decision that the team will have to live with gets a record, written when the
decision is made, with four parts and no more:

- **Context** — what was true at the time, written for someone who was not
  there.
- **Decision** — what was decided, in the active voice.
- **Consequences** — what this makes easy, what it makes hard, and what has to
  be remembered from now on.
- **Alternatives considered** — what else was on the table, and why it was not
  chosen. This is the part that stops the question being reopened every year.

Records are immutable once accepted. A decision that changes is superseded by a
new record that references the old one; the old one stays.

### Your first week

If you are new, you do not need to read this document end to end before you
start. You need three things:

1. **The flow**, which you have just read — steps 1 to 8 are what you will do
   for every change.
2. **Your access**, which is a team membership rather than a personal
   invitation. Ask for the team, not for yourself.
3. **Where the answers live**: the ownership map for who owns what, and the
   area owner for anything else. The area owner is the first person to ask
   when the documents do not answer it.

Your first change should be Routine. Start there.

<!-- produced-by: hand-authored -->
