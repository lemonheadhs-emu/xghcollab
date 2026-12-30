# The AI assistance process

## What this document is

The procedure. It says what an AI assistant may do at each of the eight steps in
[sdlc.md](sdlc.md), what it must leave behind, and what stays with a human.

The reasoning behind those rules — why the assistant may do that much and not
more, and which platform mechanism holds the line — lives in
[ai-mechanics.md](ai-mechanics.md). Read that for the _why_; read this for the
_what_.

Neither [sdlc.md](sdlc.md) nor [collaboration.md](collaboration.md) is changed
by this one. This is a try-on — a draft of how the process would read with an
assistant in it, written so that it can be argued with before any of it is
adopted. Nothing here is in force until a team adopts it.

MUST, MUST NOT, SHOULD, SHOULD NOT and MAY are used as RFC 2119 requires, the
same as in [sdlc.md](sdlc.md). A rule written as "the author MUST open an issue
before writing code" survives a team that disagrees with it, because the
disagreement becomes a change to a document rather than a quiet violation.

## The three words these documents use

**Tool**, **actor** and **step** name the assistant's situation. The situation
is decided by one question: _under whose identity does the write happen, and
what can refuse it?_

**A tool is the assistant in the author's hands.** Claude Code in a terminal or
in the editor, with its harness around it — the skills, the hooks, the
`CLAUDE.md` that shape what it does. An engineer runs it at their desk; it reads
the repository, writes files, runs the tests. It acts under the engineer's own
identity and the engineer's own permissions, so GitHub records nothing but the
engineer's commits. There is no way to ask the platform "did a tool write this?"
— and so no way for the platform to refuse it.

**An actor is the assistant with its own identity** — its own name on the
platform, and its own permissions. The Claude GitHub App, installed on the
repository. You comment `@claude` on a pull request and the App answers. Its
review sits in the timeline under the App's name, beside a human reviewer's. The
platform treats the two the same — the only thing that tells them apart is who
submitted it. That identity is what lets the platform refuse it. The App's
permissions are its own, and the repository's merge gate — a ruleset or a branch
protection rule — applies to it like any other actor.

**A step is the assistant inside a workflow.** The agent job inside a compiled
agentic workflow — a workflow written in Markdown and compiled into an ordinary
GitHub Actions workflow file. It reads the repository, decides what to do, and
writes its plan into an artifact. It holds no write permission of its own — the
write happens later, in a different job, with an installation token. A job is
one step of the workflow. It appears in the trail — the record of what happened
— as a check run and a log. What it can do is bounded by the `permissions:`
block and by the safe outputs the workflow declares — the fixed set of things
the workflow is allowed to publish.

One product can occupy more than one of these, and the word you need is
whichever describes the thing doing the write. An agentic workflow contains a
step — the agent job inside it — and produces an actor, because the comment or
the review it publishes is attributed to the installation that ran it.

The distinction decides what the platform can refuse, which is most of the
content of [ai-mechanics.md](ai-mechanics.md). Here it is enough to know that an
actor and a step can be constrained by the platform, and a tool cannot.

## The rule

> **An assistant may block a change. It may never release one.**

An AI assistant MAY draft a tier, propose acceptance criteria, explain a failing
check, comment on a diff, request changes, open a pull request, or draft a
release note or an incident record. An AI assistant MUST NOT approve a pull
request, sign off a tier, grant a deployment approval, or be the reason a merge
gate opens.

The asymmetry is deliberate. Requesting changes stops a change and releases
nothing. Approving releases a change and stops nothing. An assistant that can
request changes but not approve can only ever hold a change back, never push one
through — and holding a change back is the safe direction.

The rule does not mean the assistant is useless at the gates. It means its
output is **input to a human decision**, never the decision. A model that finds
a security hole in a diff has done something valuable even though it cannot
approve the diff. What it has produced is a finding; what it has not produced is
an approval.

**Two rules apply at every step**, and are not repeated in each section below:

- **The tier never goes down.** The tiers are Routine, Standard and Elevated, in
  that order of strictness. A change is Elevated because of what it touches, not
  because of who or what wrote it. An assistant that edits an authorisation
  check has produced an Elevated change, and the assistant being fast and
  confident does not make it Routine.
- **An assistant is not a role.** The four roles in [sdlc.md](sdlc.md) — author,
  reviewer, releaser, area owner — stay human. A pull request opened by an App
  identity MUST have a **named human sponsor** — the person who owns the change
  — and that sponsor is the author for every purpose in this document.

## The flow at a glance

| #   | Step         | The assistant is              | What the assistant may do                                                  | What it leaves behind       | What stays human                                   |
| --- | ------------ | ----------------------------- | -------------------------------------------------------------------------- | --------------------------- | -------------------------------------------------- |
| 1   | **Intake**   | a **step**                    | propose labels, spot duplicates                                            | a label, a linked duplicate | the triage decision                                |
| 2   | **Classify** | a **step**                    | propose a tier (how much process the change gets), draft a decision record | a comment                   | the tier                                           |
| 3   | **Plan**     | a **step**                    | draft acceptance criteria, spot a split                                    | a comment                   | the agreement on the criteria                      |
| 4   | **Build**    | a **tool**, then an **actor** | write the change, run the tests, open the pull request                     | a branch and a pull request | the author                                         |
| 5   | **Review**   | a **step**                    | comment, request changes                                                   | a `COMMENTED` review        | the review state                                   |
| 6   | **Verify**   | a **step**                    | explain a failure, propose a test, decline                                 | a comment, or a check run   | the required checks                                |
| 7   | **Ship**     | a **step**                    | draft the release notes                                                    | the release notes           | the merge, the deployment approval and the release |
| 8   | **Run**      | a **step**                    | draft the incident record                                                  | a draft issue               | the record and the corrective action               |

Every step but one runs the assistant as a **step** — an agent job inside a
workflow — and the write it produces is published under the App's name, which
makes it an **actor**. The platform sees that identity, so it can refuse it.
Build is the exception: the code is written by a **tool** in the author's hands,
so GitHub records only the author's commits, and the platform can refuse
nothing of it. The workflows named for each step are in
[ai-mechanics.md](ai-mechanics.md#which-workflow-for-which-step).

The **Keywords** line at the end of each section names what implements the
step for the assistant: the gallery task, and the workflows that belong to
it. The GitHub documentation for the step itself is in
[sdlc.md](sdlc.md), and is not repeated here. Build is the exception: it has
no gallery task, because it is the one step a **tool** carries, so its names
are the tools instead.

## 1. Intake

**What the assistant may do.** Propose a category label, a severity label and a
tier. Detect likely duplicates and link them. Point out that a bug report has no
reproduction. Draft a discussion when an issue is really a question. Summarise a
backlog.

**Artifact:** a label, a linked duplicate, or a comment — each recorded on the
issue, each queryable, each visible to the human who triages.

**Stays human:** the triage decision. A proposed label is only a proposal. The
label that ends up on the issue is set by a person, or by an automation the team
has explicitly trusted with that particular label.

**Exit condition:** the issue carries labels the team applies consistently, and
no label has been removed by the assistant.

**If it goes wrong:** an assistant that labels aggressively produces a label set
nobody trusts, and a set of labels nobody applies is worse than none. The
failure is not imprecision but shrink: a label set that can lose labels will
lose them.

**Held by:** an allow-list of labels the assistant may apply, checked before the
label is applied, and no way for the assistant to remove a label. See
[ai-mechanics.md](ai-mechanics.md#the-label-allow-list).

**Keywords:** [Issue Triage](https://github.github.com/gh-aw/gallery/ai-issue-triage/) · [auto-triage-issues](https://github.com/github/gh-aw/blob/main/.github/workflows/auto-triage-issues.md) · [issue-triage-agent](https://github.com/github/gh-aw/blob/main/.github/workflows/issue-triage-agent.md) · [aw-issue-clustering](https://github.com/github/gh-aw/blob/main/.github/workflows/aw-issue-clustering.md)

## 2. Classify

**What the assistant may do.** Propose a tier from the issue's content and the
paths it touches. Flag a change that matches the Elevated list in
[sdlc.md](sdlc.md#2-classify). Draft a decision record for a decision the team
has already made.

**Artifact:** a comment explaining the proposal.

**Stays human:** the tier itself, and the decision record. The tier decides how
much process a change gets, so it is the last thing that should be set by
something that cannot be held responsible for it, and the assistant cannot be.

**Exit condition:** the tier is set, and the assistant's proposal has either
been applied by a human or corrected by one.

**If it goes wrong:** a proposed tier that is never corrected becomes the actual
tier, because a label the assistant set is one nobody bothers to check. Then an
authorisation change proposed as Standard ships as Standard.

**Held by:** the tier label is simply not on the assistant's allow-list, so a
proposal can only be a comment. See
[ai-mechanics.md](ai-mechanics.md#the-label-allow-list).

**Keywords:** [Issue Triage](https://github.github.com/gh-aw/gallery/ai-issue-triage/) · [issue-triage-agent](https://github.com/github/gh-aw/blob/main/.github/workflows/issue-triage-agent.md)

## 3. Plan

**What the assistant may do.** Draft acceptance criteria from the issue. Point
out criteria that cannot be checked by a stranger — that is, criteria that
cannot be turned into an assertion. Propose a split when a change is two
changes.

**Artifact:** a comment containing a draft, so the criteria live next to the
issue rather than in a chat window.

**Stays human:** the agreement. [sdlc.md](sdlc.md) requires that someone other
than the author agrees the criteria describe the change. That agreement is a
human act, and it cannot be delegated to the assistant.

**Exit condition:** the criteria are written, agreed by a human other than the
author, and could be checked by a stranger.

**If it goes wrong:** drafted criteria are usually _plausible_ rather than
_observable_, and plausible criteria are much harder to write tests against.
They read like acceptance criteria and quietly become a checklist nobody can
fail. The tell is a criterion with no number in it.

**Held by:** nothing. There is no constraint that makes a drafted criterion
good, and the document should not pretend otherwise. What makes the human's
review cheap is a required shape for every proposal, so a criterion arrives with
its observable check and what the change deliberately leaves out. Intake has the
same kind of control: a fixed shape the assistant cannot step outside.

**Keywords:** [Labels](https://docs.github.com/en/issues/using-labels-and-milestones-to-track-work/managing-labels) · [Repository Maintenance](https://github.github.com/gh-aw/gallery/maintaining-repos/) · [aw-issue-clustering](https://github.com/github/gh-aw/blob/main/.github/workflows/aw-issue-clustering.md) · [daily-issues-report](https://github.com/github/gh-aw/blob/main/.github/workflows/daily-issues-report.md)

## 4. Build

**What the assistant may do.** Write the change on a branch. Run the tests.
Iterate. Open the pull request that carries the change.

**Artifact:** a branch and a pull request. The code is written as a tool, under
the author's identity; the push is made as an actor, under the App's. A tool
leaves no trace of its own in the platform's record — with one exception,
described in [ai-mechanics.md](ai-mechanics.md#the-tool-kind).

**Stays human:** the author. And the obligation that goes with it — the sponsor
of an assistant-authored change MUST be able to explain every line of it.
[sdlc.md](sdlc.md) already says the author must not be the only person who
understands the change; an assistant-authored change is the sharpest test of
that rule, because nobody hand-wrote the code.

**Exit condition:** the pull request is open, the checks have run, and the
sponsor can explain the change line by line.

**If it goes wrong:** two ways, and the second is the one that bites.

The first is the ordinary one: the change looks right, passes the tests, and the
author cannot explain why the assistant wrote it that way. The line was there
for a reason and the reason is not in the diff.

The second is a **CI that never runs**. GitHub does not trigger workflows for
commits pushed with the default `GITHUB_TOKEN` — the token GitHub gives a
workflow automatically. If an assistant pushes with the default token, **no
workflow starts, no check run is reported, and the change reaches the merge gate
having never been tested.**

This lands exactly on the edge case [collaboration.md](collaboration.md) warns
about: a required check that is never reported blocks forever, while a required
check that is skipped usually does not. So the failure is silent — the gate
opens, and the thing it was supposed to measure did not happen.

**Held by:** two controls — the token and the workflow triggers that must match
it, and the permissions the assistant runs with. The assistant MUST push with an
App installation token (a token issued to the installed App) rather than the
default token. The CI workflow's triggers MUST include the events that such a
push produces. The assistant's own permissions are constrained separately — it
may read the repository, and it may not write to the working tree without an
explicit permission grant. See
[ai-mechanics.md](ai-mechanics.md#the-claude-engine).

**Keywords:** [Claude Code](https://code.claude.com/docs/en/overview) · [Claude Code GitHub Actions](https://code.claude.com/docs/en/github-actions) · [superpowers](https://github.com/obra/superpowers) · [test-driven-development](https://github.com/obra/superpowers/tree/main/skills/test-driven-development) · [tdd](https://github.com/mattpocock/skills/tree/main/skills/engineering/tdd)

## 5. Review

**What the assistant may do.** Comment on the diff. Point at a line. Flag a
failure mode the author did not consider. Check the change against its
acceptance criteria. Request changes.

**Artifact:** a `COMMENTED` review with inline comments and a footer saying it
was machine-written.

**Stays human:** the review state. Only a human review may be `APPROVED`.

**Exit condition:** the review is `COMMENTED`, it is against the current head
commit, and the pull request still shows zero approvals from the assistant.

**If it goes wrong:** an assistant review submitted as `APPROVED` counts toward
the required approvals, because a GitHub App with write access on the repository
is not distinguished from a human by the platform. There is no setting in a
ruleset that says approvals must come from humans.

**Held by:** the review event type — the kind of review the platform records.
The assistant's reviews MUST be `COMMENTED`, MUST NOT contribute to the required
approving review count, and MUST be against the current head commit so a stale
review cannot be mistaken for a current one. See
[ai-mechanics.md](ai-mechanics.md#the-review-constraint).

**Keywords:** [Pull Request Review](https://github.github.com/gh-aw/gallery/automated-pr-review/) · [pr-code-quality-reviewer](https://github.com/github/gh-aw/blob/main/.github/workflows/pr-code-quality-reviewer.md) · [pr-specification-reviewer](https://github.com/github/gh-aw/blob/main/.github/workflows/pr-specification-reviewer.md) · [security-review](https://github.com/github/gh-aw/blob/main/.github/workflows/security-review.md)

## 6. Verify

**What the assistant may do.** Explain why a check failed. Propose a fix. Write
a test. Propose that a flaky test is a bug in the test. **Decline to act** when
the evidence is not there.

**Artifact:** a comment on the failing check, a proposed test, or a check run
carrying the analysis.

**Stays human:** the checks. Every required check MUST stay deterministic — the
same commit must always get the same answer. An assistant-generated check MUST
NOT be a required check, because it cannot keep that promise — and a required
check that is flaky blocks forever, which is worse than no check at all.

**Exit condition:** every required check passed on the current commit, and none
is missing or skipped. An assistant check MAY be informative; it MUST NOT be
what the merge waits on.

**If it goes wrong:** an assistant-written test for an assistant-written fix can
be circular: the test asserts what the fix does, and the fix passes because the
test asserts it. The question from [collaboration.md](collaboration.md) — _does
this test fail if the change is reverted?_ — is the whole defence. A human has
to ask it, because the assistant that wrote both the test and the fix is not
going to volunteer that it is testing itself.

**Held by:** an abstention rule — a rule that lets the assistant decline. The
assistant MUST be able to decline, and the decline MUST be recorded as a
decision rather than as silence — the difference between "there is nothing to
do" and "I do not know" is the difference between a skipped run and a silent
one. See [ai-mechanics.md](ai-mechanics.md#abstaining).

**Keywords:** [CI Failure Investigation](https://github.github.com/gh-aw/gallery/ci-failure-investigation/) · [aw-failure-investigator](https://github.com/github/gh-aw/blob/main/.github/workflows/aw-failure-investigator.md) · [test-quality-sentinel](https://github.com/github/gh-aw/blob/main/.github/workflows/test-quality-sentinel.md) · [ci-coach](https://github.com/github/gh-aw/blob/main/.github/workflows/ci-coach.md)

## 7. Ship

**What the assistant may do.** Draft the release notes.

**Artifact:** the release notes — which reach the release only through the pull
request titles.

**Stays human:** the merge, the deployment approval, and the release. An
assistant MUST NOT hold the production deployment approval. In
[collaboration.md](collaboration.md), the production environment names a
reviewer; that name MUST be a human, and the mechanism that grants the approval
MUST NOT be reachable by the assistant's identity.

**Exit condition:** the change is in production, or the release notes say
plainly why it is not — and a reader of the notes can tell that it was
assistant-authored.

**If it goes wrong:** two things, and the first is a documentation problem that
turns into an audit problem.

**Release notes are generated from pull request titles.** If the marker that
says "this change was assistant-authored" lives only in the pull request body or
only in a label, it never reaches the release notes. The trail stops at the
merge. There is one thing that reaches the notes and it is the title, so the
title has to carry the marker — or the release has to be generated from
something else.

**An assistant that can approve a pending workflow run can open the production
gate.** The same mechanism that lets an assistant approve a pull request review
lets it approve a deployment that is waiting for a reviewer. If the assistant's
identity is the environment's required reviewer, or has access to the approval,
the production gate has a second, silent keyholder. That keyholder is another
identity, and it can open the gate without a human being seen to open it.

**Held by:** two specific capabilities, which MUST NOT be enabled on a
repository with a merge gate — merging a pull request, and approving a pending
workflow run. Each one is a gate in everything but name. See
[ai-mechanics.md](ai-mechanics.md#the-gates-that-must-not-be-enabled).

**Keywords:** [Repository Reporting](https://github.github.com/gh-aw/gallery/ai-release-notes/) · [release](https://github.com/github/gh-aw/blob/main/.github/workflows/release.md)

## 8. Run

**What the assistant may do.** Draft the incident record — the note of what
broke, when, and what was done. Correlate an alert with the change that shipped
near it. Propose the corrective action — the follow-up work that stops it
happening again.

**Artifact:** a draft issue.

**Stays human:** the incident record, and the corrective action's owner.
[collaboration.md](collaboration.md) requires a corrective action to have one
owner and an absolute date. An owner is a person.

**Exit condition:** the record is filed by a human, and the corrective action
has a named owner and a date.

**If it goes wrong:** an assistant correlating an alert with a recent change is
doing exactly the thing that is easy to do wrongly — it will find a correlation,
and it will be confident. The record it drafts will look finished. The human has
to check the correlation rather than read it.

**Held by:** a cap on the workflow. One incident record per workflow run, so a
runaway correlation cannot become a hundred filed incidents.

**Keywords:** [Repository Maintenance](https://github.github.com/gh-aw/gallery/maintaining-repos/) · [deployment-incident-monitor](https://github.com/github/gh-aw/blob/main/.github/workflows/deployment-incident-monitor.md) · [daily-security-observability](https://github.com/github/gh-aw/blob/main/.github/workflows/daily-security-observability.md)

## The concerns

The four concerns from [sdlc.md](sdlc.md) do not change shape. What changes is
what each of them demands of an assistant-authored change. The mechanism that
holds each demand is in [ai-mechanics.md](ai-mechanics.md); this section is only
the demand.

### Security

- **Intake** — The assistant reads an issue body, which anybody can write. That
  is untrusted text, and the assistant acts on it.
- **Classify** — The tier is decided before implementation, not after. The
  assistant does not decide it.
- **Plan** — If the change touches authentication, authorisation, secrets or
  customer data, the acceptance criteria MUST include how it is verified.
- **Build** — No credential is written onto a branch, including a test one. The
  assistant's own credentials are scoped and their lifetime is bounded.
- **Review** — The reviewer checks for the failure mode, not only the happy
  path, and an assistant review is a comment rather than an approval.
- **Verify** — The secret scan and the dependency audit remain required checks.
- **Ship** — The assistant MUST NOT be the environment's required reviewer.
- **Run** — If a credential leaks, the order is fixed: rotate, then remove, then
  record.

Two demands are new. The assistant's identity is a **fourth kind of grant** —
not a person, not a team, and not the organisation's default permission. So it
needs an owner, a permission set, and an entry in the offboarding order. And
removing a secret is not revoking a credential; the credential is revoked at the
provider.

**Held by:** content filtering by author trust, a detection job that runs
between the agent and the write, protected files, a custom App with the
narrowest permissions, and an owner for the identity. See
[ai-mechanics.md](ai-mechanics.md#security).

### Quality

- **Plan** — The acceptance criteria are the thing the tests will check. If they
  cannot be turned into assertions, they are not specific enough yet.
- **Build** — The fix for a defect comes with a test that fails without it.
- **Review** — The reviewer looks at the tests as well as the code.
- **Verify** — The coverage of the changed lines is a required check.
- **Ship** — The artifact that is deployed is the one that was built and
  verified.
- **Run** — A check that fails intermittently is fixed as a bug in the test.

One demand sharpens. A lesson the assistant learned has two forms. The
mechanical one — a test that must fail without the fix, a lint rule, a coverage
floor — becomes a **check that runs**. The judgement one — what a good test for
this change looks like — becomes a **coding standard** in a file the team reads.
Neither stays in the conversation, because a lesson that stays in the
conversation is a rule only the assistant remembers. See
[ai-mechanics.md](ai-mechanics.md#from-a-lesson-to-a-check).

### Observability

- **Plan** — The acceptance criteria say what will be observable when this is
  done.
- **Build** — The change ships with the signal that would have caught it.
- **Review** — The reviewer asks what this change would look like from the
  outside.
- **Ship** — The deployment is observable while it is happening.
- **Run** — The signal is checked.

The demand is unchanged; the practice is harder. When the signal fires, the
first question — _who wrote this?_ — now has the answer "an assistant did, and
the human sponsor is here".

### Traceability

- **Plan** — A decision that will outlive the conversation is written down where
  it can be found.
- **Build** — The commit says what changed and why.
- **Review** — The review is a review, not a comment.
- **Ship** — The deployment record and the release notes are the evidence.
- **Run** — The incident record names what happened and what changed so it
  cannot happen the same way twice.

One question is new, and it needs a definite answer, not a guess: **was this
assistant-authored?**

## The roles

The four roles do not change. What changes is the edge case each of them now has
to handle.

**The author.** MUST NOT be an assistant identity. A pull request opened by an
App MUST carry a named human sponsor, and that person is the author for
accountability. They are the one the audit asks, the one who can stop the line,
and the one who must be able to explain every line.

**The reviewer.** MUST be a human. A review submitted by an assistant is
evidence, not a review state — it MUST be `COMMENTED`, and it MUST NOT
contribute to the required approving review count. The reviewer's obligation
does not change: check the change against the acceptance criteria, not only
against the code.

**The releaser.** MUST be a human. The production deployment approval MUST NOT
be reachable by an assistant identity. This is worth checking rather than
assuming. An environment's required reviewer can be a team, and a team can
contain an identity you did not think of as an actor.

**The area owner.** Unchanged, and now owns one more thing: the policy for what
assistants may do in their area. That policy belongs in the repository, in this
document or its successor, and it changes like anything else — in a pull
request, reviewed the same way.

## The evidence

A rule that says "the trail must answer whether this was assistant-authored"
needs a marker, in three places, because each answers a different question.

| Where                                    | What it carries                                                | The question it answers                                     |
| ---------------------------------------- | -------------------------------------------------------------- | ----------------------------------------------------------- |
| **A label** on the issue or pull request | `ai-assisted` and, where useful, the tool and the step         | Which changes were assistant-authored?                      |
| **A section** in the pull request body   | What the assistant did, which tool, and what the human checked | What exactly was machine-made, and what was verified?       |
| **A prefix** in the pull request title   | A short marker, e.g. `[ai]`                                    | What did we ship? — release notes are generated from titles |

The third one is not optional, and it is the awkward one. Release notes are
generated from merged pull request titles, and the notes are therefore exactly
as good as the titles — [collaboration.md](collaboration.md) says so. If the
marker is not in the title, it does not reach the notes, and the trail stops at
the merge.

**The rule.** An assistant-authored change MUST be identifiable from the pull
request alone, without opening it, and MUST remain identifiable in the release
notes.

**The queries that have to work.** These are the audit questions from
[collaboration.md](collaboration.md), plus one:

- Which pull requests were assistant-authored?
- Which pull requests were approved by an assistant? — the answer must be
  _none_, and you have to be able to ask it.
- Which assistant-authored changes reached production, and which of those were
  later reverted?

That last one is only answerable if the marker survives into the release. It is
also the question you will be asked first, and it is the one that makes the
marker worth having.

**A label is not enough on its own,** and the reason is worth stating: labels
are mutable, and a label that can be removed will be. The marker in the title is
harder to remove by accident, and the marker in the body is the one that says
what was actually verified.

**What the platform gives you**, and where it falls short of this rule, is in
[ai-mechanics.md](ai-mechanics.md#the-evidence-mechanics). One fact belongs here
because it narrows the rule: **a review carries no machine-readable provenance
marker.** An assistant's _review_ is therefore identifiable only by its visible
footer, which is why the visible footer MUST be on for reviews and MUST NOT be
turned off.

## Adopting it

The order matters, and it is the same order [collaboration.md](collaboration.md)
uses for a new gate: prove the control by making it refuse something, before you
rely on it.

1. **One workflow, one step.** Intake is the right place to start: the outputs
   are labels and comments, both reversible, and the worst a wrong triage can do
   is a mislabelled issue. Nothing configured at this step can merge anything.
2. **Report-only.** The workflow reports and writes nothing.
3. **Staged.** The workflow runs fully, but the writes appear in the run summary
   instead of happening. Read the previews until you can predict them.
4. **Verify the review constraint.** Configure the assistant to comment only,
   have it review a pull request, and **read the review it submitted**. Confirm
   the state is `COMMENTED` and that the pull request still shows zero
   approvals. A control you have not seen refuse something is a control you are
   assuming.
5. **Shadow evaluation**, for when the staged preview is not enough. Use it when
   the question is whether the real write path behaves, rather than what the
   workflow intends to do.
6. **Production.**

The rungs, what each one is for, and what staged mode does not contain are in
[ai-mechanics.md](ai-mechanics.md#rolling-it-out).

**Not first: the Build step.** Letting an assistant open pull requests is the
most useful thing on the list and the most likely to go wrong quietly, because
of the CI trap described under Build above. If you do it early, check that a
push by the assistant actually starts the workflow.

## What this does not settle

- **How much of the process an assistant should touch at all.** This document
  assumes the answer is "most of it, with the authority withheld". A team may
  reasonably decide that the Build step is where assistants belong and the rest
  is not, and that is a defensible answer.
- **Whether an assistant-authored change should carry a different tier.** The
  argument here is that the tier follows what the change touches. The
  counter-argument — that a change nobody hand-wrote deserves more scrutiny, not
  less — is not answered by this document.
- **Whether the durable record belongs in the repository or in the issue
  tracker.** The two skill toolkits — the two sets of agent skills compared in
  [ai-mechanics.md](ai-mechanics.md#the-tool-kind) — disagree, and neither is
  wrong: one commits its specs and plans, the other publishes its specs and
  tickets to the tracker. Both keep the working half out of the repository. A
  team has to choose, and this document does not.
- **How much a team should govern the tool kind — the assistant acting under the
  author's own identity — at all, or only constrain it.** The grades of
  enforceability — the ranking of what a control can actually enforce, set out
  in [ai-mechanics.md](ai-mechanics.md#the-grades-of-enforceability) — say what
  can be enforced. They do not say how much should be.
- **What happens when the assistant and the human disagree.** Not because it is
  rare, but because every rule above assumes the human can judge the assistant's
  output. That assumption costs more as the assistant gets more autonomy.
- **Cost.** The five measures in [sdlc.md](sdlc.md) are about delivery, not
  about tooling. The credit ceilings and rate limits are documented; the
  arithmetic is the team's.
- **Whether these rules belong in [sdlc.md](sdlc.md), in
  [collaboration.md](collaboration.md), or in a third document.** The ledger
  below proposes an answer, and it is a proposal.

## The amendment ledger

If this try-on is adopted, this is what would change, and where. Each row is a
change to a named place in an existing document, and each names the mechanism
that would enforce it. Nothing else in those documents moves.

| Where                                 | The amendment                                                                                                          | Held by                                       |
| ------------------------------------- | ---------------------------------------------------------------------------------------------------------------------- | --------------------------------------------- |
| `sdlc.md` — the flow table            | A note under the eight steps recording that an assistant may feed a step but never satisfy it                          | —                                             |
| `sdlc.md` — Build                     | The sponsor rule: an assistant-authored change MUST have a named human sponsor who can explain every line              | —                                             |
| `sdlc.md` — Build                     | The CI trap: an assistant push MUST use an installation token, and the CI triggers MUST include the events it produces | the installation token; the trigger events    |
| `sdlc.md` — Review                    | An assistant review MUST be `COMMENTED` and MUST NOT contribute to the required approval count                         | the review event type                         |
| `sdlc.md` — Ship                      | The production deployment approval MUST NOT be reachable by an assistant identity                                      | the two capabilities that must not be enabled |
| `sdlc.md` — the title convention      | A marker in the pull request title, so the marker reaches the release notes                                            | the title prefix                              |
| `sdlc.md` — The roles                 | An assistant is not a role; a sponsor is named for assistant-authored changes                                          | —                                             |
| `sdlc.md` — What we measure           | Optionally: assistant-authored changes as a dimension of the change-fail-rate measure                                  | the audit report                              |
| `sdlc.md` — Security                  | The integrity default differs between public and private repositories, and the team chooses                            | content filtering by author trust             |
| `collaboration.md` — §6 Review        | An App approval counts toward required reviews, and there is no humans-only setting — so the control is the event type | the review event type                         |
| `collaboration.md` — §7 The gate      | The bypass list and App identities: an assistant's identity in a bypass list is a keyholder, not a control             | —                                             |
| `collaboration.md` — §8 CI            | An assistant push MUST start the workflow, or the check it was supposed to run never runs                              | the installation token; the trigger events    |
| `collaboration.md` — §13 Offboarding  | The offboarding order gains the assistant's credentials, and the credential is retired at the provider                 | —                                             |
| `collaboration.md` — §14 Traceability | The trail gains one question: was this assistant-authored?                                                             | the execution marker; the workflow-id search  |
| `curriculum/feature-glossary.md`      | The Copilot entry is joined by entries for the assistant and for agentic workflows                                     | —                                             |
| `docs/README.md`                      | These two documents are indexed                                                                                        | —                                             |

Two rows in that ledger are worth flagging before anything else is written,
because they are the ones that will change people's day-to-day: the title
convention, and the fact that an App approval counts toward the required
approvals.

## Where this came from

These two documents are a try-on, written as one. They were drafted with AI
assistance and then read, argued with and edited by a human before anything was
committed. The provenance footer says `hand-authored` because
`curriculum/scripts/check-docs.sh` accepts exactly two forms: a lab number, or
`hand-authored`. Naming a lab that did not produce the document would be a lie
the audit trail then repeats.

That gate is itself a small finding: a repository that asks where every document
came from has no way to record that a document was machine-assisted. If this
try-on is adopted, the honest fix is a third footer form, and that change
belongs to the curriculum rather than to these documents.

The claims about platform behaviour come from GitHub's own documentation, from
the `github/gh-aw` and `anthropics/claude-code-action` repositories, and from
Claude Code's documentation. The claims about what the platform will and will
not refuse were checked against the product documentation rather than inferred,
because the difference between them is the entire content of the rule above.

Two research notes hold the evidence for the material that was not already here.
[The skill-toolkit note](research/ai-tooling-skills.md) covers the tool kind and
the grades of enforceability, and
[the agentic-workflows note](research/github-agentic-workflows.md) covers the
actor and the step. Where either document states that a control is enforced, it
means the product's own documentation says so. That is a different claim from
"it was observed refusing something". The rule is the one this document already
gives for gates: see the control refuse something before relying on it.

<!-- produced-by: hand-authored -->
