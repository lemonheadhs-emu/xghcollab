# The collaboration process

This document is the process: how work moves from an idea to a running
deployment, who does what, and what the platform refuses to let through. It is
written to be adopted rather than admired. Replace the placeholders, argue with
the rules, and change them in a pull request like anything else.

Text in angle brackets is a placeholder — `<org>`, `<repo>`, `<team-core>`,
`<your-handle>`. Everything else is meant to be true as written.

## The three problems this solves

Every rule below answers one of three problems, and a rule that answers none of
them is decoration.

**Visibility.** Who is working on what, where it went, where it is stuck. The
answer is issues, a board, and discussions — objects with addresses, not
conversations that scroll away.

**Enforceability.** Rules that hold under deadline pressure, because the
platform applies them rather than a person remembering them. The answer is
branch protection, rulesets, required checks, and CODEOWNERS.

**Traceability.** From requirement to code to review to deployment, one query.
The answer is linked issues, recorded reviews, and an audit trail.

A collaboration process that solves only visibility produces a very well
organised queue of work nobody can ship. One that solves only enforceability
produces a well-gated pipeline nobody dares touch. Both are worse than nothing,
because both feel like progress.

## The principles

1. **If the platform does not refuse it, it will not survive a deadline.** A
   rule enforced by a person is a rule that holds until someone is in a hurry.
   Every rule below names the mechanism that refuses the operation.
2. **A record you can query beats a memory you have to trust.** "Who approved
   this?" should be a fact with a name and a timestamp, not a question for the
   person who was there.
3. **Access belongs to teams, ownership belongs to files.** A team outlives its
   members and can be audited in one query. A path-to-owner map in the
   repository is reviewed like code and cannot quietly drift.
4. **The emergency path must exist, must be short, and must leave a trace.** An
   informal emergency path is one nobody can reconstruct afterwards.
5. **Write it down where the next person will look** — in the repository, in a
   runbook, in a decision record. Not in a chat window.

---

## 1. Access and ownership

Access is granted to **teams**, never to people as an exception. The team
holds the permission; the members hold the role.

The reason is durability. If the team holds the grant and a person leaves, the
next person joins the team and nothing about the repository has to change — no
invitation is revoked, no grant is rewritten, no history is touched. If the
person holds the grant, every departure is a special case, and special cases
are where access leaks live.

Three consequences follow, and they are the whole of the access model:

- **Permissions are auditable in one query.** Listing a team's repository
  grants answers "what can this group reach, and how far" without asking
  anyone.
- **A team's permissions should be asymmetric on purpose.** Not every team
  should reach every repository. A team that can only triage is a team that can
  comment and label — a real capability with a real boundary.
- **Every repository has an owner, including the paths nobody thought about.**
  "No owner" is not a neutral state; it is an unowned path that anyone can
  change without anyone being asked.

### The ownership map

Ownership is a file in the repository — `CODEOWNERS` — mapping path patterns to
teams. Three rules make it behave predictably:

- **Within the file, the last matching pattern wins.** A specific pattern
  placed after a broad one overrides it.
- **Only one location is ever read.** GitHub looks for `CODEOWNERS` in
  `.github/`, then in `docs/`, then in the repository root, and stops at the
  first one it finds. A file in the root does not add to one in `.github/`; it
  is never read at all. Keep exactly one.
- **Every owning team must contain somebody other than the pull request's
  author, and must have push on the repository.** A team that holds only the
  author can never approve anything, and the pull request is stuck forever. A
  team that can only read cannot approve either. This is the single most
  common way an ownership map silently fails.

An exception to ownership is a change to the ownership map, made in a pull
request like any other. Name the path and the replacement owner, ask the team
you are taking ownership away from, and say why — because the next person to
read the file will find the rule and want to know if it is still needed.

## 2. Intake: one entry point per unit of work

Every unit of work has one canonical address. It is described there, argued
about there, and closed there. If the same work also exists in a chat message,
in someone's head, and in a branch name, it will eventually be closed in one
place and worked on in another.

**Issues are for work.** They have an owner, a state, and a close. The issue
template decides which questions you must answer before you start, so the
reviewer does not have to ask.

**Discussions are for questions.** "What are we doing about X" is not a task
with a title and no owner, and a task is not a place to have an argument. A
question that gets answered is worth keeping; that is what a discussion is.

**The link from requirement to code to closure has to be machine-followable.**
`Fixes #42` is not a courtesy. It is what makes "which pull request delivered
this issue" a query rather than an archaeology project. Write it in the pull
request body.

**Labels are only useful if the set is small, agreed, and applied.** A
taxonomy nobody applies is worse than none, because it produces a filtered view
that lies. Apply the category label and the severity label consistently, and
make duplicates a first-class outcome: a duplicate is a real report, and it
gets closed _and_ pointed at the issue that continues the conversation.

**A milestone gives a body of work a name.** "What is supposed to be in this
release, and how much of it is still open" is answerable when the issues carry
the milestone. Nothing happens when the date passes — the milestone is a
statement of scope, not a deadline that enforces itself.

## 3. Planning: one board, derived

One board, at the organisation level, over the issues and pull requests
themselves. Derived, not maintained by hand: a board whose cards are copies
drifts out of sync with the tracker within a week, and a board that has drifted
is worse than no board because it is confidently wrong.

- **The board's vocabulary is the team's own.** The fields and their options
  are how the team says things. A board configured in someone else's language
  is a board nobody updates.
- **Automate the transitions.** A status a human moves is a status that
  eventually gets forgotten. Wire the automation to the event that actually
  happened — an issue closed, a pull request merged — so the board is right by
  default.
- **Know how the board is addressed.** It has a URL and a number, and they are
  not interchangeable. The number is what the command-line tool takes; the URL
  is what a human sees.
- **Put an iteration on it.** A time box with dates is what turns a list of
  work into a plan.

## 4. Decisions: the record outlives the chat

A decision that will outlive the conversation needs a record. Write it when it
is made, not later: the reasoning is the part that is lost first.

A decision record has four parts, and no more:

- **Context** — what was true at the time. Written for someone who was not
  there.
- **Decision** — what was decided, in the active voice.
- **Consequences** — what this makes easy, what it makes hard, and what you now
  have to remember.
- **Alternatives considered** — what else was on the table, and why it was not
  chosen. This is the part that stops the question being reopened every year.

Two rules make the record set worth having:

- **A record is immutable once accepted.** Changing your mind is not editing
  the old record; it is writing a new one that says what changed and why. The
  old one stays, because the fact that you once believed it is part of the
  history.
- **Superseded, not deleted.** A new record references the one it replaces.

Keep them numbered, in one directory, with an index. A decision archive nobody
can find is a decision archive that does not exist.

## 5. Development: branch, commit, pull request

**One unit of work per branch, named for its kind and its issue.** The name is
not a style guide — a check reads it and fails the build when it does not
match, and then it is a rule:

```
^(feat|fix|docs|chore|hotfix|scope)/[a-z0-9-]+$
```

The exact set of kinds is yours. What matters is that it is closed, that it is
enforced by a check rather than agreed in a document, and that the check is
scoped so it does not judge branches it was not meant to judge — a
synchronisation pull request from the default branch into a feature branch is
not a feature change, and a check that fails it is measuring the wrong
population.

**Commit messages say what and why, in a fixed shape.**

```
^(feat|fix|refs|docs|test|chore|perf|ci)(\(.+\))?: .{1,72}$
```

The type list is closed and lowercase. The subject is imperative, lowercase, no
trailing full stop, and short — the platform's rule and any local linter must
agree on the length, or a message will pass one and fail the other.

**The pull request body is a form, and it is filled in.** What changed, which
issue it closes, how it was verified. A template with placeholders left in it
tells the reviewer nothing and trains everyone to skip it.

**Documentation rides along in the same pull request as the change it
describes.** A separate pull request for the documentation is a second thing to
review, and it will drift from the code it describes.

**Sometimes the right thing to do is to change nothing.** Code that looks wrong
is often deliberately wrong in a training exercise, or a workaround with a
reason that is not written down. Read before you fix.

## 6. Review: two seats, and a state machine

Review is a **state machine**, not a favour. Three states exist, and they are
not interchangeable:

- **Approved** — the reviewer says the change is good.
- **Changes requested** — a blocking state with an obligation attached. It
  means _not until this is fixed_, and it leaves the author something to do.
  The pull request cannot be merged while it stands, until that reviewer
  approves it or dismisses their own review.
- **Commented** — a note. It carries no approval and blocks nothing.

**Only an approval counts.** A comment that reads like an approval is not one,
and neither is a reaction. When the audit later asks "did anyone approve this",
the answer has to be a review state, not a sentiment.

**The author never approves their own work.** The platform refuses the
attempt, which is correct: you cannot be an independent reviewer of your own
work. A team of one therefore has a choice — find a second person, or record
in the review policy that the rule does not apply here. What it must not do is
pretend the rule holds.

**Comment on the line, not the person.** An inline comment attaches to code
that can change; a message to a human attaches to a moment. Put the summary of
what you want changed in the review body, where it is read as a whole.

**When changes are requested, answer with code.** Replying in the thread to
explain why the code is right is a conversation, not a fix. Push the fix as a
commit — with a test that fails without it — so the reviewer can look at the
diff and approve it. Pushing a commit does not clear the request; the same
reviewer has to approve again.

**Both seats.** You cannot learn what a review gate feels like from one side
of it. Review someone else's change before you ask for one.

## 7. The merge gate

The gate is where the process becomes real. It is a configuration in the
repository, reviewable in a diff, versioned, and applied identically to every
repository you put it in.

### Two mechanisms, two jobs

**Rulesets** are the expressive form. One ruleset can express:

- required approving reviews, with a count;
- dismissal of stale approvals when the branch is pushed;
- requirement that the last push is the one that was approved;
- required status checks;
- required review-thread resolution;
- a commit-message pattern;
- refusal of deletions and of force pushes;
- a bypass list.

**Classic branch protection** covers what a ruleset cannot: **push
restrictions** — naming the teams allowed to push to a branch directly. This
is why a repository usually has both. Two mechanisms expressing one policy is
worse than one mechanism expressing two, so decide which does what and do not
overlap them.

### Aggregation, not priority

**Rulesets have no priority.** When two rulesets apply to the same branch,
every applicable rule applies and **the most restrictive one wins**. A looser
ruleset can never relax a stricter one.

This is the rule that costs you an incident at 23:40 if you have not internalised
it. A ruleset targeting `hotfix/**` governs pushes to hotfix branches. It does
not touch the rules on `main`. A pull request into `main` is judged by the
`main` ruleset in full, whatever branch it came from. What a hotfix ruleset
can usefully buy is narrower than people expect — no force-push on the hotfix
branch, so the history under a review cannot be rewritten — and nothing else.

### Administrators are not exempt

**A ruleset applies to administrators.** There is no admin override on a
ruleset; the only exemptions are the actors named in its bypass list. The
admin override belongs to classic branch protection, and `--admin` to the
command-line tool only tells the tool not to refuse locally — the server
decides, and it decides because the token belongs to a listed actor.

### The bypass list

The bypass list is the emergency path, and its properties are the whole point:

- **It names a role, not a person**, so it covers whoever holds the role today.
- **It is short.** Emergency access that is recorded is different from
  emergency access that is not. A list long enough to be convenient is a list
  nobody audits.
- **It is bound to a shape of operation.** A bypass that applies to merges
  through a pull request does not grant permission to push to the branch
  directly. That distinction is what keeps the bypass from becoming a hole in
  the push restriction.
- **A team that contains the administrator is not a control.** If the bypass
  list names the team the repository's own administrator sits in, the gate
  does not stop the person most likely to break it. Name the specific role
  that needs it, or take the administrator out of the protected branch.
- **Every bypass is recorded** — in the pull request's timeline and in the
  audit trail. A bypass nobody can see is not a bypass, it is an incident.
- **A bypass is for an incident, not for a deadline.** If a rule needs
  bypassing often enough to be routine, the rule is what should change.

### Asking for an exception

An exception is a request with a shape, not a favour granted quietly:

1. Open an issue that states the change, the branch, and the rule in the way.
2. Name the rule — every refusal names its rule, so this is copy-paste.
3. Say why the exception is safe: what evidence replaces the rule you want
   skipped.
4. The decision is made by whoever administers the repository, and applied by
   adding an actor to the bypass list — not by relaxing the rule for
   everyone. A named, temporary, recorded exemption beats a rule nobody has to
   satisfy.
5. If it was granted for an incident, say so in the pull request before
   merging, with the reason.

### Reading a refusal

Every refusal names the rule that refused it. That is the whole reason to
write gates as configuration: the error message tells you which rule you hit,
so you fix that rule rather than guessing. Learn to read it. "Changes must be
made through a pull request" is a different problem from "the commit message
does not match the pattern", and they have different fixes.

## 8. Continuous integration: quality as a gate

A check that runs when someone remembers is not a gate. The checks that belong
in the gate are the ones nobody should have to remember: build, lint, type
check, tests, coverage, dependency audit, secret scan, and — where it exists —
static analysis.

**The ruleset refers to checks by name, and the name it refers to is not always
the job name you wrote.** Read the context GitHub reports, not the name in your
workflow file.

**A required check that is never reported blocks forever.** A required check
that is _skipped_ usually does not. Name and configure checks so that they
always report a conclusion, including on paths where they have nothing to do —
otherwise a pull request can be blocked by a check that will never run.

**A red step hides the steps after it.** The first red step is not necessarily
the first real problem, and clearing one red step often uncovers the next. Fix
them in order and expect more than one.

### When a check fails intermittently

Three questions, in this order. They cost minutes and save hours.

1. **Can the diff explain the failure?** If the change that produced the
   failure could not possibly cause it, the failure is not about the change.
   Look at what the failing assertion actually depends on.
2. **Does the same commit give the same answer twice?** Re-run it. A real
   failure reproduces; a flake does not. This is the check most people skip,
   and it is the one that settles the question.
3. **Does the assertion mention the value it depends on?** If the assertion is
   a fixed literal while the input is a variable, the test asserts one case
   while pretending to assert another.

Then fix the assumption the test was making. The repairs to avoid:

| Repair                   | Why it is wrong                                                                                                |
| ------------------------ | -------------------------------------------------------------------------------------------------------------- |
| Re-run until it is green | Hides the defect. The next person to touch that code inherits a test that fails for reasons nobody wrote down. |
| Seed the randomness      | Makes it reproducible and leaves the assertion wrong. The test still checks one arbitrary member of a set.     |
| Delete the test          | The rule still needed asserting.                                                                               |
| Change the working code  | It was never wrong. Changing working code to satisfy a bad test is how a real bug gets introduced.             |

**A test may not depend on a value it picked at random.** Assert over the
whole set, or take the value as a parameter. Keep the assertion and the input
it depends on in the same expression. Name the test after what it asserts, not
after how it picks its input — a name that survives a change to the test's
mechanics is a name that will not mislead the next reader.

**Lint the pipeline itself, and pin third-party actions to a commit SHA.** A
workflow that triggers on a pull request is a workflow that has never run
before it merges.

## 9. Ownership as an enforced rule

The ownership map decides who is _asked_. A second thing decides who is
_required_ — and they are different.

**Auto-requesting and requiring are different things.** Auto-requesting puts
the owning team in the reviewers box; it is a request, and it can be ignored.
Requiring is what stops the merge button.

**Two native mechanisms exist, and they are not the same price.** The
branch-protection setting "require review from code owners" is available on
public repositories on the Free plan. The ruleset rule that does the same
thing is the paid variant, and on Free and Team plans rulesets give you
auto-requesting only. That gap is exactly why it can be worth writing the check
yourself.

**The rule the platform cannot express** is this: _an approving review, on
this pull request, from a member of the owning team, who is not the pull
request's author._ The native rule is about paths; independence of review is a
different property, and it takes code.

If you write that check:

- **It must read the ownership map from the base branch, not from the pull
  request.** A job that runs the pull request's own copy of the script is
  running the author's code, and the author could edit it to pass.
- **It must fail loudly when it cannot see the team.** A missing credential and
  an empty member list look the same to a careless script — "nobody approved" —
  and they are different failures. The second hides a broken gate; the first is
  the gate working.
- **It has to be a required check.** A check nobody waits for is a report. A
  pull request with the ownership job red must not be able to merge.
- **The script has to be on the default branch before the pull request that
  turns the gate on.** A job that does not exist cannot run.

## 10. Release and deployment

**Two objects, two commands, one gate.** A **deployment** is a recorded act of
deploying a commit to an environment. A **release** is a named, tagged
artifact with notes. They are separate objects, they are created by different
commands, and only one of them is gated by a human. Confusing them is how a
release gets shipped without approval, or a rollback gets attempted by
re-deploying a tag.

**Environments are gates, not folders.** Each environment carries its own
protection rules, its own branch policy, and its own deployment history.

**Two speeds.** Staging deploys automatically on every merge to the default
branch. Production is a manual dispatch that waits for a named reviewer. The
mechanism that separates them is the trigger: the production job listens to an
event the staging job does not, so a push to the default branch can never reach
production. Staging is where you find out that the build is broken; production
is where a human says yes.

**Only a job carrying an environment produces a deployment record.** A job
without one runs, succeeds, and leaves nothing in the history. If you want the
history to be a record, the job has to carry it.

**The gate's real value is proved by triggering it on purpose and rejecting
it.** Do this once, deliberately, at a time when nothing is on fire. The
rejected deployment reads as a failure, the run is red, and there are no step
logs to look at. That is not a bug: **the record of the thing you did not ship
is part of the audit trail.** Do not delete it to make the history tidy.

**The deployment object does not record who approved it.** The approver is on
the workflow run, reachable through the deployment's status list. And once a
deployment is no longer pending, asking the pending endpoint finds nothing —
so that silence is not evidence that nobody approved it. Ask the run.

**Release notes are generated from merged pull requests.** Each bullet is a
pull request title, its author, and its link. So the notes are exactly as good
as the pull request titles — which is one more reason the title convention is
enforced by a check rather than agreed in a document.

### Rolling back

Three different things can be wrong, and they are undone by three different
mechanisms. Mixing them up is how a rollback becomes an outage.

| Thing                          | What it is                                    | How it is undone                                               |
| ------------------------------ | --------------------------------------------- | -------------------------------------------------------------- |
| A commit on the default branch | the code that was shipped                     | revert it and push — the pipeline does the rest                |
| A deployment                   | a recorded act of deploying to an environment | deploy the previous state; there is no "un-deploy"             |
| A release                      | a tag and a set of notes                      | nothing — a release is a record, not a pointer to what is live |

**Rolling back the code means reverting on the default branch and shipping that
branch again.** It does not mean re-deploying the old tag: the production
branch policy names the branch, a tag is not that branch, and the deployment is
refused. The tag answers "what did we ship?" — it is a record of a decision, and
decisions are not edited after the fact.

**Revert, do not reset.** A reset rewrites the default branch, and the branch
is protected.

**A rollback goes through the ordinary gate.** One approving review, the
required checks, the conventional commit message. The gate does not know that
the thing it is gating is a revert. A rollback that cannot pass its own
pipeline is a rollback you cannot complete.

**Deleting a release removes the record without changing what is running**, and
the release is often the only artefact that says what you shipped. If the
release needs to say something about what happened afterwards, edit the notes.

**Roll back when the change itself was wrong. Roll forward when it was right
and something around it was not.** Say which one you did in the notes of the
next release.

## 11. Incidents: the emergency path

Production is broken. The default branch is mid-sprint and not releasable. Fix
it now — without pretending the emergency did not happen, and without tearing
down governance for everyone else.

The hard part is not shipping the fix. It is shipping it without quietly
removing the protections on every other change, and leaving behind a record
somebody can check afterwards.

**Predict before you touch anything.** Write down what you think the rules will
do. The aggregation rule — most restrictive wins, no priority — is trivia until
it costs you an incident.

**Two paths, and each costs something:**

|                               | Merge to the default branch             | Ship from the hotfix branch            |
| ----------------------------- | --------------------------------------- | -------------------------------------- |
| What ships                    | the default branch at the hotfix commit | the hotfix branch, unreconciled        |
| Needs                         | an approval or a bypass                 | a branch policy for production         |
| The default branch afterwards | has the fix                             | does **not** have the fix              |
| Reconciliation                | none                                    | required                               |
| The audit shows               | a merge on the default branch           | a release tagged off the hotfix branch |

**The procedure:**

1. Branch `hotfix/<ticket>-<slug>` off the default branch.
2. **Cut the release before you merge.** Merging can delete the branch, and
   then there is nothing left to tag. Tagging the branch first is what makes
   the release identify itself as a hotfix release rather than a normal one.
3. Merge as a bypass actor, using the token of an actor named in the bypass
   list.
4. **Announce it in the pull request before the merge, with the reason.** The
   audit trail shows the bypass either way; saying so is what separates a
   recorded decision from a mystery.
5. Reconcile afterwards: merge the default branch into the sprint branch, once
   the sprint work has landed. One merge, one set of conflicts — never a
   cherry-pick, which puts the same change on the branch twice under two
   different identifiers.

The reconciliation pull request runs in the opposite direction — default branch
into the feature branch. It is a synchronisation, not a change, and a naming
check scoped to feature branches should not judge it.

## 12. Security incidents: rotate, remove, record

A credential has leaked. The instinct is to delete it first — delete the
branch, close the pull request, rewrite the commit, say it is handled. That
order is wrong, and it is wrong in a way that leaves the credential working.
The removal is the tidiest part of the response and the least important part.

**Rotate. Then remove. Then record.** The order is not negotiable.

1. **Rotate.** Issue a new credential at the provider and revoke the old one.
   This is the only step that stops it. Rotation happens at the provider, not
   in the repository — the platform can tell you where a credential is, it
   cannot invalidate one. Issue the new one first, then revoke the old one:
   revoking first leaves you with no working credential and an outage, and
   issuing first means both are briefly valid, which is the smaller window.
2. **Remove.** Take the value out of the branch, the history, the logs.
   Clean-up, and safe to do slowly. Three levels, in increasing cost: delete
   the branch; rewrite the history, which changes every identifier and means
   every clone and fork is fixed by hand; and ask the provider to expire the
   credential, which is step one, not step three.
3. **Record.** What leaked, where, when, and for how long it was valid; what
   you did, in order; what you changed so it cannot happen the same way
   twice.

**Assume it was harvested.** From the moment the value reaches the platform it
is on the platform's servers, in the event stream, in the protection logs, and
in whatever clone the pusher had. A credential that has been removed from the
repository but is still valid at the provider is still a leak.

**A removed commit stays fetchable by identifier.** The platform keeps
unreachable objects and serves them to anyone who asks. That is why rotation
is the step that matters, and why rewriting history is clean-up.

**Push protection is a control in the write path, not a rule you can list.**
It acts when content is ingested, not when a reference is updated, which is
why the refusal comes back from the blob endpoint rather than from the push.
It scans every commit in the push, not the final state — so deleting the value
in a later commit does not clear the block; you have to amend, so that no
commit in the push carries it.

**Measure the control; do not read a field.** A settings field that reports
"disabled" for a public repository is not measuring anything. Offer the server
a fabricated credential and read the answer. Expect the pattern matcher to be
narrower than it looks: it matches known provider formats, and a value one
character away from a known pattern is not a known pattern.

**Run more than one engine.** The platform's matcher covers its partner list;
a secret scanner in the pipeline covers what you commit; a rule you write
covers what neither knows about. None is sufficient alone.

**A fix without a test is half a fix.** Every pattern that catches a mistake
should also be a check that runs on every pull request.

## 13. Offboarding: the order matters

Somebody is leaving. Removing them is easy. Removing _all_ of them is not,
because access arrives in three separate layers, and the layer people forget is
the one that keeps reading things open.

| Layer                                            | What it grants                                                                             |
| ------------------------------------------------ | ------------------------------------------------------------------------------------------ |
| Direct collaborator                              | direct access to one repository                                                            |
| Team membership                                  | whatever the team's grants are, across every repository the team reaches                   |
| The organisation's default repository permission | a baseline on **every** repository in the organisation, whether or not any team reaches it |

That third layer is the one that surprises people. "Remove them from the
teams" alone leaves the baseline access intact across repositories no team ever
touched. Removing the organisation membership is what removes it.

**The order:**

1. **Capture a credential**, so you can prove the access is gone afterwards.
   You cannot act as them once the credential is gone.
2. **Teams first, then the organisation.** Removing the organisation
   membership first leaves the team memberships dangling, and the next delete
   answers "not found" — which reads like "already gone" and hides the fact
   that the teams were never removed.
3. **Prove the access is gone.** Ask the endpoints that answer about the
   _membership_, not about a public resource. Reading a public repository is not
   evidence — everyone can. Opening an issue on a public repository is not
   evidence either; issue creation is not gated by write access. A write
   against a public repository is not a privilege probe.
4. **Revoke the credential.** Revoking is not forgetting: a token issued
   outside the tooling is only removed locally, with a warning that it was not
   revoked.
5. **Re-invite, if the work needs a rerun.** The organisation membership
   first, then the acceptance, then the teams — a team membership cannot
   become active while the organisation membership is still pending. And a
   revoked credential cannot accept an invitation, so accept before you revoke
   or hold a separately-issued credential for that one call. A membership left
   pending passes a check that only asks "active or pending", and still cannot
   approve a pull request.

On an enterprise plan with identity-provider-managed accounts, the first three
steps happen automatically at the identity provider. Without it, "they still
had access to three repositories" is a real and common incident.

## 14. Traceability: the audit questions

Every question an audit asks should have an answer the platform already holds,
findable by a query rather than by a week's archaeology:

- Which pull requests touched this path?
- Who approved each one?
- Which merges bypassed a rule — and which rule, and who bypassed it?
- Which commits reached the default branch?
- Which approval unblocked each production deployment?

**Attribute per rule.** "A rule was bypassed" is not an answer. "This rule was
bypassed, by this person, at this time, because the merge carried no approving
review" is.

**Label every document with where it came from.** A provenance footer on each
document — naming the exercise, the author, or the process that produced it —
means "which document governs this?" is a grep rather than an investigation.

**Know what the trail cannot tell you, because the platform will not tell you
either.** Some of it is the platform's shape and some of it is your plan:

- A pull request **list** endpoint returns "merged by" as null for every merge.
  Only the single-pull-request endpoint carries the name, so "who merged this"
  costs one call per pull request. A script that reads the list endpoint alone
  will look like it is working and answer nothing.
- A **ruleset** list endpoint returns neither the rules nor the conditions. A
  ruleset cannot be asked what it requires until it has been read in full.
- A **deployment** does not record its approver. The approver is on the
  workflow run.
- On the free plan there is **no organisation audit log and no bypass-event
  endpoint**, so the trail is a reconstruction rather than a record. A bypass is
  inferred from a merge that carries no approving review — which is the same
  signal an administrative merge leaves. If you need the difference between
  "reviewed and merged anyway" and "never reviewed", you need the audit log.
- The trail says what was **merged and deployed**. It does not say what was
  **read**. An abandoned pull request leaves no trace.

## 15. The definition of done

A change is done when all of these are true:

- It reached the default branch **through a pull request**, with at least one
  approving review from someone other than the author.
- Every required check passed, and every review thread is resolved.
- The commit subject matches the convention, and the branch name matches the
  convention.
- The documentation that describes the change is **in the same pull request**.
- The issue is closed **by the merge**, not by hand, through a link the
  platform can follow.
- The board reflects it, by automation rather than by hand.
- Where the change is a decision, a decision record exists and is indexed.

## Where the platform differs by plan

The rules above hold on any plan. The mechanisms do not all exist on all
plans, and a team adopting this needs to know which ones they have. These are
the features that are Enterprise-only or paid, and what to do without them:

| Capability                                         | Without it                                                                                                                                                                                                                                 |
| -------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| Organisation-wide rulesets                         | Every new repository starts unprotected until somebody applies the rulesets. Script the application; it is one file per repository and it will not be applied by hand every time.                                                          |
| Required code-owner review in a ruleset            | Use the branch-protection setting, which is free on public repositories, and/or write the check yourself.                                                                                                                                  |
| Organisation audit log                             | Reconstruct from the API. Budget for it: some questions become one call per pull request, and one — whether a reviewed merge was then merged administratively — becomes unanswerable.                                                      |
| Merge queue                                        | Merge on a branch that has moved underneath you and your checks are against the wrong commit. Re-run the pipeline when the base branch moves, and dismiss stale approvals on push so a merge cannot ride an approval of an earlier commit. |
| Secret scanning on private repositories            | Use a scanner in the pipeline, and know that it runs after the push rather than before it.                                                                                                                                                 |
| Internal repositories                              | Cross-team contribution goes through a fork and an upstream pull request, with the coordination cost that implies.                                                                                                                         |
| SAML SSO, identity-provider-managed accounts, SCIM | Provisioning and deprovisioning are manual, and the offboarding order in section 13 is not optional.                                                                                                                                       |

Measure what you have rather than reading a settings field. Offer the platform
a fabricated credential and read the answer; trigger a gate on purpose and
reject it; push to a protected branch and see what refuses you. A control you
have never seen refuse anything is a control you are assuming.

---

## Where this came from

This document is a template. The rules in it are not invented; each one is a
consequence of something that went wrong, or was nearly allowed to go wrong,
in a real pass through this process. In this repository, the hands-on companion
lives in the `curriculum/` directory, where each rule is exercised rather than
asserted.

<!-- produced-by: hand-authored -->
