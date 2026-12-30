# AI assistance in the process — a try-on

## What this document is

A try-on.

[sdlc.md](sdlc.md) describes how a change moves from an idea to running in
production: eight steps, four concerns, four roles. [collaboration.md](collaboration.md)
explains why each rule in there is shaped the way it is, and which platform
mechanism refuses the operation when the rule is broken.

**Neither file is changed by this one.** This document walks the same process
again with an AI assistant in the frame, and proposes what would have to be
different for that process to still hold.

It is not a proposal to adopt anything. It is a question asked in the shape of
a document — _if AI assistance were part of this process, what would the
process have to say?_ — so that the answer can be argued with before any of it
is written into the process.

## What this document is not

It is not a tutorial for any product. It names Claude Code, GitHub Actions and
GitHub Agentic Workflows, because a document that says "the AI" is a document
nobody can act on, and because the mechanisms that make AI assistance safe are
not visible unless you look at a specific product's permission model. Every
rule below is stated independently of the product. The product appears only
where it is the cheapest way to be concrete about a mechanism.

It is also not a replacement for the two documents it overlays. If it is
adopted, most of its content merges into them and this file becomes a record of
why. See [the amendment ledger](#the-amendment-ledger) for what would go
where.

## How to read this

### Placeholders

Text in angle brackets is a placeholder, and it means the same thing it means
in [sdlc.md](sdlc.md): `<org>`, `<repo>`, `<team>`, `<trunk>`. Replace them
once, for your organisation.

Derive `<org>` from the repository's own owner rather than writing it down. A
forked repository has a different owner than the one it was forked from, and
an organisation name written into a document is one that will be wrong the
first time somebody forks it.

### Requirement language

MUST, MUST NOT, SHOULD, SHOULD NOT and MAY are used as RFC 2119 requires, the
same as in [sdlc.md](sdlc.md). The distinction is the point: a rule written as
"the author MUST open an issue before writing code" survives a team that
disagrees with it, because the disagreement becomes a change to a document
rather than a quiet violation.

### Three registers

There are three ways a rule can be written down, and they are not the same
thing. Mixing them is the most common way a process document about assistants
misleads its own readers.

| Register      | What it looks like                                  | Who enforces it                          | What "must" means                   |
| ------------- | --------------------------------------------------- | ---------------------------------------- | ----------------------------------- |
| **Normative** | RFC 2119 in this document, in [sdlc.md](sdlc.md)    | The team, by review                      | A rule, revisable in a pull request |
| **Platform**  | a ruleset, `CODEOWNERS`, a permission, a constraint | The platform                             | A refusal                           |
| **Prompt**    | a `SKILL.md`, a system prompt, a checklist          | Nobody — the model is asked to honour it | A suggestion                        |

The third is easy to quote in the first's voice. A line lifted from a skill
file and presented as MUST reads as a rule the team enforces. It is not. Every
quotation in this document is marked with the register it comes from, and where
it comes from a particular toolkit it is attributed to that toolkit rather than
to the process.

## The three kinds of AI

Most writing about AI in a development process treats "the AI" as one thing.
It is not one thing, and the difference is not philosophical — it decides
whether the platform can refuse it.

|                              | **The tool**                                                                     | **The actor**                                                            | **The step**                                                   |
| ---------------------------- | -------------------------------------------------------------------------------- | ------------------------------------------------------------------------ | -------------------------------------------------------------- |
| What it is                   | An assistant in the author's own editor or terminal                              | A bot with its own platform identity — a GitHub App installation         | An agent job inside a workflow                                 |
| Identity                     | **The author's.** It uses the author's credentials and the author's access       | **Its own.** It appears in the timeline as itself                        | **The workflow's token**, scoped by the `permissions:` block   |
| What the platform can refuse | **Nothing.** It can do anything the author can do                                | A great deal: permissions, rulesets, who is allowed to trigger it        | A great deal: `permissions:`, the ruleset, the required checks |
| What the trail shows         | The author's commits — and, if it writes anything down, a file in the repository | An actor-shaped record: a comment, a review, a check run, a workflow run | A job-shaped record: a check run and a log                     |
| Where it is configured       | The engine and the tools it is given                                             | The safe outputs it is permitted to cause                                | The permissions of the job that executes those outputs         |

The first principle of [collaboration.md](collaboration.md) is that _if the
platform does not refuse it, it will not survive a deadline._ Sorting the
assistants by that question sorts them by how much of this process they can
actually change.

**The tool** is the most powerful and the least governable by the platform,
because it is indistinguishable from the author in every record the platform
keeps. There is no way to ask GitHub "did a tool write this commit?" — so
there is no way to enforce anything about it through GitHub. That does not
leave it ungovernable; it moves it to a different kind of governance, which is
[the grades](#the-grades-of-enforceability) below.

**The actor** and **the step** are governable, because they have identities
the platform can see and permissions the platform can constrain. Everything in
this document that says "the platform refuses it" is about these two.

The rest of this document uses the three words — **tool**, **actor**, **step** —
in that sense.

### The vocabulary the product uses

An assistant inside a workflow is configured by three blocks, and the
distinction between them carries most of the process weight.

| Block               | What it decides                                                                                                                         |
| ------------------- | --------------------------------------------------------------------------------------------------------------------------------------- |
| **`engine:`**       | Which model runs, and under what permission mode. `claude`, `copilot`, `codex`, `gemini`, `pi`.                                         |
| **`tools:`**        | What the agent can _reach_ — which GitHub API surfaces, which commands, which MCP servers, and which content it is even allowed to see. |
| **`safe-outputs:`** | What the agent is allowed to _cause_. Every write the agent wants to make is a request here, executed by a separate job.                |

The third block is the important one, and it is where this document's rule
lives. Safe outputs separate the request from the action:

> Safe outputs separate action requests from execution: the agent requests
> actions through structured output, and separate permission-controlled jobs
> execute permitted requests. This separation limits the agent's direct
> permissions and supports validation, auditability and per-operation limits.
>
> — GitHub Agentic Workflows, Safe Outputs reference

Three properties follow, and each maps onto something
[collaboration.md](collaboration.md) already requires:

- **The agent cannot write.** The agent job runs read-only; the write is
  performed by a different job holding the token.
- **Every output has a cap.** `max:` bounds how many of each action a run may
  request. A runaway loop is bounded by configuration.
- **A request is not an action.** The record says "requested"; the executor
  says "done". Two facts, separately auditable.

## The grades of enforceability

This is the axis that decides what a team can actually rely on, and it is not
the same axis as the three kinds above. Every rule in a process that involves
an assistant lives at one of three grades.

| Grade | What holds it                                                                                              | Who reviews it                | What it can refuse                                                            |
| ----- | ---------------------------------------------------------------------------------------------------------- | ----------------------------- | ----------------------------------------------------------------------------- |
| **1** | The platform: rulesets, branch protection, `permissions:`, safe-output constraints                         | Nobody — it refuses by itself | A merge, an approval, a write, a deployment                                   |
| **2** | A file the team reviews: `CLAUDE.md`, `docs/agents/*.md`, committed plans, PR templates, the ownership map | The team, in a pull request   | Nothing by itself — it changes what the agent does, and a reviewer can see it |
| **3** | Prompt text: a skill file, a system prompt, a checklist in a chat window                                   | Nobody                        | Nothing. It is a request to a model                                           |

**The rule that follows:** a rule the team wants to survive a deadline MUST
live at grade 1 or grade 2. Grade 3 is a preference, and it is exactly the
failure mode [collaboration.md](collaboration.md)'s first principle is written
against.

This is a sharp cut, and it is sharper than it first looks, because the three
kinds of AI do not have equal reach:

- The **actor** and the **step** reach grade 1. A safe-output job is in the
  workflow history; an App's review is in the timeline. Both are refusals the
  platform performs.
- The **tool** reaches grade 2, and only where the team has done the work to
  put it there. It never reaches grade 1.

That last sentence is the reason [the tool kind](#the-tool-kind-materialised)
has a section of its own. The tool is not unenforceable; it is enforceable in
a different place, and the discipline is in finding it.

### The tool's three layers

A skill toolkit — a collection of `SKILL.md` files — has three layers, and
they are not equally real.

| Layer              | What it is                                   | What it can refuse                | Is it reviewed                      |
| ------------------ | -------------------------------------------- | --------------------------------- | ----------------------------------- |
| **The skill text** | Prose in a `SKILL.md`                        | **Nothing**                       | No — it is prompt text              |
| **The harness**    | Hooks, frontmatter markers, plugin manifests | Some things                       | No — it is the tool's configuration |
| **The repository** | `CLAUDE.md`, `docs/agents/`, committed plans | Everything, if it is written down | **Yes**                             |

The skill text is what these collections are mostly made of, and it is the
weakest layer. A `SKILL.md` is an instruction the model is asked to honour.
There is no permission rule, no hook and no script in either of the two widely
used toolkits that can veto a code write, a commit, or a skipped step.

Where a toolkit does try to close the gap, it substitutes something other than
a gate. One of them keeps a session-start hook that re-injects its own
instructions as high-priority context, and re-arms it after every context
reset. That is an **arming mechanism, not a gate**: it cannot refuse anything,
it only ensures the model has been told the rules. It also degrades silently —
its wrapper exits successfully when its own toolchain is broken, so a broken
installation removes the whole enforcement layer without an error.

The substitute for a gate, in the absence of one, is a **rationalisation
table** — a list of the model's own likely excuses and the answer to each:

> "This is just a simple question" → Questions are tasks. Check for skills.
>
> "The skill is overkill" → Simple things become complex. Use it.
>
> "Let me first look at the code" → Skill check comes BEFORE exploring.

That device works far better than it has any right to, and it is still only
grade 3.

## The rule everything follows from

> **An assistant may block a change. It may never release one.**

An AI assistant MAY draft a tier, propose acceptance criteria, explain a
failing check, comment on a diff, request changes, or open a pull request. An
AI assistant MUST NOT approve a pull request, sign off a tier, grant a
deployment approval, or be the reason a merge gate opens.

The asymmetry is deliberate. Requesting changes is a blocking state that only
stops things. Approving is a state that only releases them. An assistant that
can request changes but not approve is dangerous in exactly one direction,
and that direction is the safe one.

### Why the rule exists

Two reasons, and the second is the dangerous one.

**The first: a required check must be deterministic.** A required check is a
gate, and a gate is a promise that the same commit always gets the same
answer. A check that consults a model does not make that promise — it makes a
different promise each time, and a gate that behaves differently under load is
a gate nobody can reason about. This is the same rule
[collaboration.md](collaboration.md) already applies to a flaky test, applied
to a source of flakiness that never goes away.

**The second: the platform will not tell you which kind of review it was.**
A pull request review submitted by a GitHub App with write access on the
repository **counts toward the required approving reviews**, exactly as a
human's does. The platform records it as `APPROVED`, in the same list, with
the same shape.

There is no ruleset setting and no branch-protection setting that says
_approvals must come from humans._ The closest thing is the bypass list, which
accepts GitHub Apps and Dependabot — and a bypass skips **every** rule in the
ruleset, which is the opposite of what you want here.

So "the author never approves their own work", which
[collaboration.md](collaboration.md) treats as a principle the platform
enforces, is silently false the moment an App with pull-request write access
is installed on the repository. This is not a hypothetical: it is what happens
when you install an assistant that can review code.

### The three controls that actually enforce it

Because the platform will not do it for you, the rule has to be enforced
somewhere else. There are exactly three places, and a policy that names none
of them is a policy that will not hold.

| Control                        | Grade | What it stops                                                                                                          | The configuration                                                                       |
| ------------------------------ | ----- | ---------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------- |
| **Constrain the review event** | 1     | The assistant submits `COMMENTED` reviews, never `APPROVED`. A comment carries no approval and blocks nothing.         | `submit-pull-request-review.allowed-events: [COMMENT]`                                  |
| **Constrain the identity**     | 1     | The assistant's App does not hold the permission the gate depends on, or holds it somewhere the gate is not reachable. | A custom GitHub App with only Contents, Issues and Pull requests                        |
| **Constrain the write path**   | 1     | The assistant requests writes; a separate job with scoped permissions executes them. A request is not an action.       | `permissions: read-all` on the agent job, with `safe-outputs:` naming what it may cause |

A fourth control belongs here, and it is the one that makes the rule survive
contact with the platform:

| Control                   | Grade | What it stops                                                          | The configuration                      |
| ------------------------- | ----- | ---------------------------------------------------------------------- | -------------------------------------- |
| **Constrain the content** | 1     | The agent reads a stranger's issue body and treats it as instructions. | `tools.github.min-integrity: approved` |

### What the rule does not mean

It does not mean the assistant is useless at the gates. It means its output is
**input to a human decision**, never the decision.

The distinction is worth stating because it is easy to collapse: a model that
finds a security hole in a diff has done something valuable even though it
cannot approve the diff. What it has produced is a finding. What it has not
produced is an approval, and the difference between those two things is the
whole content of this rule.

## The amendments, step by step

This is the walk. For each of the eight steps in [sdlc.md](sdlc.md), it states
what an assistant may do, what it leaves behind and where that lands, what
stays with a human, the specific way it can go wrong, and the configuration
that holds the rule.

Two rules apply to all eight and are not repeated in each:

- **The tier never goes down.** A change is Elevated because of what it
  touches, not because of who or what wrote it. An assistant that edits an
  authorisation check has produced an Elevated change, and the assistant being
  fast and confident does not make it Routine.
- **An assistant is not a role.** The four roles in [sdlc.md](sdlc.md) —
  author, reviewer, releaser, area owner — stay human. A pull request opened
  by an App identity MUST have a **named human sponsor**, and the sponsor is
  the author for every purpose in this document.

### 1. Intake

**What the assistant may do.** Propose a category label, a severity label and
a tier. Detect likely duplicates and link them. Point out that a bug report
has no reproduction. Draft a discussion when an issue is really a question.
Summarise a backlog.

**What it leaves behind.** A label, a linked duplicate, a comment. All of them
are recorded on the issue, all of them are queryable, and all of them are
visible to the human who triages.

**What stays human.** The triage decision. A proposed label is a proposal; the
label that ends up on the issue is set by a person or by an automation the
team has explicitly trusted with that particular label.

**How it goes wrong.** An assistant that labels aggressively produces a label
set nobody trusts, and a taxonomy nobody applies is worse than none —
[collaboration.md](collaboration.md) says so, and the assistant makes it
easier, not harder, to get there.

**The configuration that holds it.** The allow-list is not an instruction to
be careful; it is a field, and it is evaluated before the label is applied.

```yaml
safe-outputs:
  add-labels:
    allowed: [bug, feature, enhancement, documentation, question]
    blocked: ['~*', '*[bot]']
    max: 5
    item-schema:
      type: object
      required: [name, rationale, confidence]
      additionalProperties: false
```

`blocked` is evaluated first and a match is rejected even if it also matches
`allowed`. The upstream documentation states the reason plainly: this provides
infrastructure-level protection against prompt-injection attacks in
repositories with many labels where maintaining an exhaustive allow-list is
impractical. **The assistant never removes a label** — `remove-labels` is a
separate output with its own allow-list, and the team leaves it off. A
taxonomy that can shrink is a taxonomy that will.

`item-schema` requires the assistant to carry its own reasoning and a
confidence value for every label it proposes. It cannot add fields the
built-in schema does not have, but it can require the existing ones — which is
enough to make an unreasoned label unrepresentable.

**Keywords:** [Auto-triage issues](https://github.com/github/gh-aw) ·
[Issue types](https://docs.github.com/en/issues/tracking-your-work-with-issues/using-issues/managing-issue-types)

### 2. Classify

**What the assistant may do.** Propose a tier from the issue's content and
the paths it touches. Flag a change that matches the Elevated list. Draft a
decision record for a decision the team has already made.

**What it leaves behind.** A label, and a comment explaining the proposal.

**What stays human.** The tier itself, and the decision record. The tier
decides how much process a change gets, so it is the last thing that should
be set by something that cannot be held responsible for it.

**How it goes wrong.** A proposed tier that is never corrected becomes the
actual tier, because nobody reads a label they did not set. Then an
authorisation change that was proposed as Standard ships as Standard.

**The configuration that holds it.** Tier is not a label an assistant may
apply. If the team wants the assistant to propose one, the proposal goes in a
comment and a human applies the label — the same allow-list mechanism applies,
with the tier label simply not on the assistant's list.

### 3. Plan

**What the assistant may do.** Draft acceptance criteria from the issue.
Point out criteria that cannot be checked by a stranger — that is, criteria
that cannot be turned into an assertion. Propose a split when a change is two
changes.

**What it leaves behind.** A comment containing a draft, so the criteria live
next to the issue rather than in a chat window.

**What stays human.** The agreement. [sdlc.md](sdlc.md) requires that someone
other than the author agrees the criteria describe the change. That agreement
is a human act and it cannot be delegated to a draft.

**How it goes wrong.** Drafted criteria are usually _plausible_ rather than
_observable_, and plausible criteria are much harder to write tests against.
They read like acceptance criteria and quietly become a checklist nobody can
fail. The tell is a criterion with no number in it.

**The configuration that holds it.** Nothing — and that is the honest answer.
There is no constraint that makes a drafted criterion good. The control here is
the human reading it, and the only thing that makes that cheap is the
`item-schema` mechanism from step 1: a comment with a schema can require the
criterion, its observable check, and what it deliberately excludes.

### 4. Build

**What the assistant may do.** Write the change. Run the tests. Iterate.
This is where an assistant is most useful and where the platform cannot see
the tool at all.

**What it leaves behind.** Whatever the author commits. The tool leaves no
trace of its own — with one exception, in [the tool kind](#the-tool-kind-materialised).

**What stays human.** The author. And the specific obligation that goes with
it: the sponsor of an assistant-authored change MUST be able to explain every
line of it. [sdlc.md](sdlc.md) already says the author must not be the only
person who understands the change; an assistant-authored change is the
sharpest test of that rule, because nobody hand-wrote the code.

**How it goes wrong.** Two ways, and the second is the one that bites.

The first is the ordinary one: the change looks right, passes the tests, and
the author cannot explain why the assistant wrote it that way. The line was
there for a reason and the reason is not in the diff.

The second is a **CI that never runs**. GitHub does not trigger workflows for
commits pushed with the default `GITHUB_TOKEN`. If an assistant pushes with
the default token, **no workflow starts, no check run is reported, and the
change reaches the merge gate having never been tested.**

This lands exactly on the edge case [collaboration.md](collaboration.md) warns
about: a required check that is never reported blocks forever, while a required
check that is skipped usually does not. So the failure is silent — the gate
opens, and the thing it was supposed to measure did not happen. The assistant
must push with an **App installation token**, not the default token, and the
CI workflow's triggers must include the events that push produces.

**The configuration that holds it.** Three things, and the third is the one
that is easy to miss.

```yaml
engine:
  claude
  permission-mode: dontAsk

tools:
  edit: false
```

- `permission-mode: dontAsk` is the default: an action that would require
  approval is denied rather than performed. It is overridable — `bypassPermissions`
  exists — and `engine.permission-mode` takes precedence over a `--permission-mode`
  flag passed through the engine's arguments.
- `tools.edit: false` denies repository edits even when the permission mode is
  overridden explicitly. It is a second lock on the same door.
- **Safe outputs grant MCP access, not file-write access.** An agent that can
  publish a pull request is not thereby able to write to the working tree.

**Keywords:** [Claude Code GitHub Actions](https://code.claude.com/docs/en/github-actions) ·
[Workflow syntax](https://docs.github.com/en/actions/reference/workflows-and-actions/workflow-syntax)

### 5. Review

**What the assistant may do.** Comment on the diff. Point at a line. Flag a
failure mode the author did not consider. Check the change against its
acceptance criteria. Request changes.

**What it leaves behind.** A `COMMENTED` review with inline comments and a
footer saying it was machine-written. A comment carries no approval and
blocks nothing — which is exactly right, because it should be read by the
human reviewer, not obeyed by the gate.

**What stays human.** The review state. Only a human review may be
`APPROVED`.

**How it goes wrong.** An assistant review submitted as `APPROVED` counts
toward the required approvals. See [the rule](#the-rule-everything-follows-from).
The control is to configure the assistant's review to `COMMENT` only — and to
verify that by reading a review the assistant actually submitted, because a
configuration setting you have not seen refuse anything is a setting you are
assuming.

**The configuration that holds it.** This is the single most important block
in the document.

```yaml
safe-outputs:
  submit-pull-request-review:
    allowed-events: [COMMENT]
    footer: 'always'
    required-labels: [ai-assisted]
    require-fresh-snapshot: true
    supersede-older-reviews: true
```

- `allowed-events: [COMMENT]` — the assistant comments; it cannot approve.
  The upstream documentation recommends exactly this: _"Prefer
  `allowed-events: [COMMENT]` so bot reviews stay informative and
  non-blocking."_
- `require-fresh-snapshot: true` — a review must be against the current head
  SHA. This is the stale-approval rule from [collaboration.md](collaboration.md),
  enforced mechanically: if either SHA changed, the review is skipped rather
  than published against a commit nobody reviewed.
- `supersede-older-reviews: true` — a clean `COMMENT` review dismisses older
  blocking reviews from the same workflow. Without it, a stale blocker from
  the assistant's own earlier run keeps a change stuck forever.
- `required-labels` — the assistant reviews only pull requests that have
  declared themselves assistant-authored, which keeps the trail honest in both
  directions.

**Keywords:** [Pull request reviews](https://docs.github.com/en/pull-requests/reference/pull-request-reviews) ·
[Required reviews](https://docs.github.com/en/pull-requests/how-tos/review-pull-requests/approving-a-pull-request-with-required-reviews)

### 6. Verify

**What the assistant may do.** Explain why a check failed. Propose a fix.
Write a test. Propose that a flaky test is a bug in the test. **Decline to
act** when the evidence is not there.

**What it leaves behind.** A comment on the failing check, or a proposed test.
A check run, if the team chooses to surface one.

**What stays human.** The checks. Every required check MUST remain
deterministic. An assistant-generated check MUST NOT be a required check,
because it cannot make the promise a required check makes — and a required
check that is flaky blocks forever, which is worse than no check at all.

**How it goes wrong.** An assistant-written test for an assistant-written fix
can be circular: the test asserts what the fix does, and the fix passes because
the test asserts it. The question from [collaboration.md](collaboration.md) —
_does this test fail if the change is reverted?_ — is the whole defence, and it
is a question a human has to ask, because the assistant that wrote both sides
of the assertion is not going to volunteer that it is testing itself.

**The configuration that holds it.** An assistant check run exists and is
useful — it surfaces the analysis in the checks panel without anyone having to
open a comment thread. It is informative, not required.

```yaml
safe-outputs:
  create-check-run:
```

**And the abstention rule.** The honest answer to "what should the assistant
do when it is not sure?" is a third option that is neither act nor abstain
blindly. The mechanism is a list of questions the harness evaluates before
each invocation, each of which returns `deny`, `allow` or `unknown`:

```yaml
skip-if-decision:
  - >-
    Do the changed files and the test diff conclusively establish that no
    supported behavioural test changed and no hard guideline violation
    exists? Abstain for unavailable, stale or truncated evidence.
```

`deny` skips the invocation. `unknown` abstains — and the upstream behaviour
is fail-safe: unavailable models, timeouts, malformed responses and
unreadable files all abstain without retrying. Questions are screened for
credential patterns, and a match withholds the question as `unknown` rather
than sending it.

This is experimental, and the compiler warns on a non-empty list. It is still
the right shape, because it is the only configuration that lets an assistant
say "I do not know" in a way the platform records. The avoided invocations
are counted separately from retries in the audit report, which makes abstention
a measurable behaviour rather than a mood.

### 7. Ship

**What the assistant may do.** Draft the release notes. Prepare the release.
Open the pull request that carries the change.

**What it leaves behind.** A pull request, an author identity that is the
assistant's, and release notes generated from pull request titles.

**What stays human.** The merge, the deployment approval, and the release.
An assistant MUST NOT hold the production deployment approval. In
[collaboration.md](collaboration.md), the production environment names a
reviewer; that name MUST be a human, and the mechanism that grants the
approval MUST NOT be available to the assistant's identity.

**How it goes wrong.** Two things, and the first is a documentation problem
that turns into an audit problem.

**Release notes are generated from pull request titles.** If the marker that
says "this change was assistant-authored" lives only in the pull request body
or only in a label, it never reaches the release notes. The trail stops at the
merge. There is one thing that reaches the notes and it is the title, so the
title has to carry the marker — or the release has to be generated from
something else. This is a real amendment to the title convention in
[sdlc.md](sdlc.md), and it is in [the amendment ledger](#the-amendment-ledger).

**An assistant that can approve a pending workflow run can open the
production gate.** The same mechanism that lets an assistant approve a pull
request review lets it approve a deployment that is waiting for a reviewer. If
the assistant's identity is the environment's required reviewer, or has access
to the approval, the production gate has a second, silent keyholder.

**The configuration that holds it.** Two outputs must not be enabled, and they
are the two that are gates in everything but name.

| Output                 | What it does                                                   | Why it is forbidden           |
| ---------------------- | -------------------------------------------------------------- | ----------------------------- |
| `merge-pull-request`   | Merges the pull request once policy gates pass                 | It is the merge gate          |
| `approve-workflow-run` | Approves a pending workflow run in the "action required" state | It is the deployment approval |

**Do not enable either on a repository with a merge gate.** If one of them is
enabled anywhere, the amendment ledger below does not apply to that
repository.

### 8. Run

**What the assistant may do.** Draft the incident record. Correlate an alert
with the change that shipped near it. Propose the corrective action.

**What it leaves behind.** A draft, in a place where a human has to accept it.

**What stays human.** The incident record, and the corrective action's owner.
[collaboration.md](collaboration.md) requires a corrective action to have one
owner and an absolute date. An owner is a person.

**How it goes wrong.** An assistant correlating an alert with a recent change
is doing exactly the thing that is easy to do wrongly — it will find a
correlation, and it will be confident. The record it drafts will look
finished. The human has to check the correlation rather than read it.

**The configuration that holds it.**

```yaml
safe-outputs:
  create-issue:
    max: 1
```

One incident record per run, and no possibility of the assistant filing a
hundred. If the team wants a draft it must be a draft, the output is bounded,
and the record is a comment on an issue rather than a file nobody reads.

## The tool kind, materialised

Everything above is about the actor and the step, which the platform can
refuse. This section is about the tool, which the platform cannot — and it is
where the material from the skill-toolkit research applies.

### The trace the tool leaves, and where it lands

The naive statement is that an assistant in the author's terminal leaves no
trace. That is true of GitHub's record and false of the working tree.

Two of the most widely used skill toolkits write durable artefacts, and they
split them deliberately:

|           | Superpowers                                                      | mattpocock/skills                                            |
| --------- | ---------------------------------------------------------------- | ------------------------------------------------------------ |
| Durable   | Design specs and plans, **committed** to the repository          | The spec and the tickets, **published to the issue tracker** |
| Ephemeral | Task briefs, implementer reports, review diffs — **git-ignored** | The working half — **not** in the repository                 |

Both keep the working half out of the repository, and both are explicit about
why. Superpowers keeps a progress ledger because of an observed failure:
conversation memory does not survive compaction, and controllers that lost
their place re-dispatched entire completed task sequences — _"the single most
expensive failure observed."_

So the tool kind does leave a trace. The question is whether the trace is in
the repository, where a team can review it, or in a scratch directory, where
only the assistant can read it.

### Where the tool's rules have to live

This gives the practical rule, and it is the central finding of the toolkit
research:

> **The tool kind's rule has to be written twice** — once as prompt text the
> model will read, and once as a file the team will review. The first is for
> the agent; the second is for the audit.

The reason is the grade table above. Prompt text is grade 3 and cannot refuse
anything. But a repository file is grade 2: it does not refuse anything
either, and it does not need to — it changes what the agent does, and a
reviewer can see that it changed.

Both toolkits say the same thing about where this belongs, in different words.
One keeps its project-specific material in a separate plugin rather than in
core. The other says `CLAUDE.md` and `AGENTS.md` _"are pushed to the context
window of any agent working in this repo. They should be used incredibly
sparingly, usually only for **navigation pointers** to other files."_

**This repository has already done the team half.** Four tracked files:

| File                           | Role                                                                     |
| ------------------------------ | ------------------------------------------------------------------------ |
| `CLAUDE.md`                    | The navigation pointer — an `## Agent skills` block                      |
| `docs/agents/issue-tracker.md` | Translates skill phrases into `gh` commands                              |
| `docs/agents/triage-labels.md` | Maps the toolkit's vocabulary onto this repository's labels              |
| `docs/agents/domain.md`        | Says which domain documents to read, and what to do when they are absent |

The adapter files are the interesting part, because they are where an abstract
skill becomes a concrete instruction. `docs/agents/triage-labels.md` has a
table headed **"Label in mattpocock/skills" | "Label in our tracker"**.
`docs/agents/issue-tracker.md` says _"When a skill says 'publish to the issue
tracker' → Create a GitHub issue"_ and carries a toggle:

> **PRs as a request surface: no.** _(Set to `yes` if this repo treats
> external PRs as feature requests; `/triage` reads this flag.)_

That toggle is the whole answer to "how does a team make an assistant's
behaviour configurable": the flag lives in a tracked file, the skill reads it,
and changing it is a pull request like any other.

### The precedence ladder

A skill cannot outrank another skill. A user instruction can. One of the
toolkits states the ladder explicitly:

> User instructions (CLAUDE.md, AGENTS.md, GEMINI.md, etc, direct requests)
> take precedence over skills, which in turn override default behavior.

So a rule that decides between two skill collections MUST live in `CLAUDE.md`
or a rules file, not in a third skill. Put it in a skill and it is a
suggestion that happens to sit beside a rule it cannot overrule.

This is not hypothetical. The composition of the two toolkits in use on one
machine lives in a routing table that is **in no repository at all** — the
user's own configuration directory is not under version control — and that
table has already drifted: it routes to a skill that was archived and deleted
upstream, and nothing in the system noticed. The upstream documentation names
this failure mode exactly: _"a new skill it never mentions, or a stale one it
still routes to, is a router that lies."_

**A routing table is a reviewable artefact and must be reviewed like one.** If
the table says which skill to use for which kind of work, it belongs in the
repository, and it belongs in a change that goes through review.

### From a lesson to a check

One of the toolkits has a retrospective skill, and it does something the
others do not: it does not propose changes to the code. It proposes changes to
the agent's **environment** — navigation pointers, automated checks, coding
standards, steering files.

> **Mechanical mistakes become deterministic checks; judgement calls become
> coding standards.** The next build then starts from a better environment.

That is the materialisation principle in one sentence, and it is the answer to
the question this document keeps asking:

> A lesson learned by an assistant is worthless until it becomes a check that
> runs or a rule the team reads — and until then it is a rule only the
> assistant remembers.

So a process that involves assistants needs a **route for what the assistant
learns**. The route is: assistant observes → the lesson is written into a file
the team reviews → the file becomes a check, a label, a template, or an entry
in `docs/agents/`. A lesson that stays in the conversation is grade 3 and dies
with the conversation.

### The protected-files lock

There is one more mechanism, and it belongs here because it closes the loop
on everything above.

Agentic workflows ship a static protection layer for files that control how
software is built, tested and deployed: dependency manifests, CI
configuration, and — the one that matters for this section — **the agent's own
instruction files**. `CLAUDE.md`, `AGENTS.md`, `.claude/settings.json` and
`.agents/` are all protected by default.

When a proposed change touches a protected file, the default remediation is to
open the pull request and submit a `REQUEST_CHANGES` review listing the files
touched, so a human must approve before merge.

**The assistant cannot rewrite the rules that govern it.** The team layer —
the grade 2 file that makes the tool kind governable at all — is itself
protected from the tool. That is the discipline of writing a rule twice
built into the mechanism, and it is worth more than any sentence in this
document could be.

## The concerns

The four concerns from [sdlc.md](sdlc.md) do not change shape. What changes is
what each of them demands of an assistant-authored change.

### Security

**The assistant reads untrusted text and then acts.** An assistant triggered by
an issue body or a pull request comment is executing text that anybody can
write. That is a prompt-injection surface, and the mechanism that answers it
is not "be careful" — it is a filter that removes the text before the model
sees it.

Integrity filtering decides what the agent is allowed to read **by trust
rather than by permission**, using the author association of the issue, pull
request or comment, and whether it has been merged:

| Level        | What qualifies                                                                                                         |
| ------------ | ---------------------------------------------------------------------------------------------------------------------- |
| `merged`     | Pull requests that have been merged, and commits reachable from the default branch                                     |
| `approved`   | Authors with `OWNER`, `MEMBER` or `COLLABORATOR`; non-fork pull requests on public repositories; trusted platform bots |
| `unapproved` | Authors with `CONTRIBUTOR` or `FIRST_TIME_CONTRIBUTOR`                                                                 |
| `none`       | Everything else, including `FIRST_TIMER` and authors with no association                                               |
| `blocked`    | Authors in `blocked-users` — always denied, and not promotable                                                         |

```yaml
tools:
  github:
    min-integrity: approved
    blocked-users: []
    trusted-users: []
    approval-labels: []
    refusal-labels: []
```

The gateway checks the integrity of every item a GitHub tool call returns and
**removes the items below the configured minimum before the model sees them**.
Each removal is logged as a `DIFC_FILTERED` event. The agent is not merely
advised to distrust a stranger's comment; the comment is not there.

**Two defaults a team must know about.**

`min-integrity` defaults to `approved` on **public** repositories and `none`
on **private and internal** ones. A private repository therefore gets no
integrity filtering at all unless the team turns it on. This repository is
public; a team's private repository is not, and the difference is the whole
control.

`blocked` is not configurable. It is always denied, even when `min-integrity`
is `none`. That is the one level a team cannot talk itself out of.

**Threat detection sits between the agent and the write.** When safe outputs
are configured, a detection job runs automatically **after the main job and
before safe outputs are applied**. It looks for prompt injection, secret
leaks and malicious code patches.

```yaml
safe-outputs:
  threat-detection:
    continue-on-error: false # block all safe outputs on detection
```

The default is warning mode, in which a detected threat aborts non-reviewable
outputs, converts a branch push into a review pull request, and annotates the
reviewable ones without blocking them. Setting `continue-on-error: false` makes
a detection fail the job and block every safe output.

There is a fail-closed edge case worth knowing: **if the activation prompt is
unavailable, the detection job fails and safe outputs are blocked even in warn
mode.** A missing input stops the writes.

**The App's permissions are a bundle you cannot split.** The Claude GitHub App
grants one permission set covering every Claude feature — Actions, Checks,
Contents, Issues, Pull requests, Workflows, Repository hooks and more, all at
read and write. GitHub does not offer a subset. An organisation that needs
least privilege has to build a **custom GitHub App** with only Contents,
Issues and Pull requests, and that custom app then covers only that one
feature.

This collides directly with the access model in [collaboration.md](collaboration.md),
which grants to teams and expects auditability. An assistant's identity is a
fourth kind of grant — it is not a person, not a team, and it does not leave
when someone does. It needs an owner, a permission set, and an entry in the
offboarding order.

**Deleting the secret is not revoking the credential.** Removing a repository
secret removes the reference; the credential at the provider stays valid until
it is revoked there. [collaboration.md](collaboration.md) already says this,
in the security-incident section and again in the offboarding order, and it
applies unchanged to an assistant's credentials. Rotate at the provider first.

**One authentication difference to know before porting.** The standalone
Claude Code GitHub Action accepts a subscription OAuth token. The Claude
engine inside an agentic workflow does not — it takes an API key or workload
identity federation. A team moving between the two needs to know this before
the workflow fails on its first run.

**Fork pull requests get no secrets.** So an assistant reviewing a fork's pull
request sees no secrets and can use no credentials. That is the right default,
and it means assistant review of fork contributions is silently less capable
than assistant review of internal ones.

### Quality

**The assistant writes the test and the fix.** The rules in
[collaboration.md](collaboration.md) — a fix comes with a test that fails
without it, a test may not depend on a value it picked at random, assert over
the whole set — are harder to satisfy when both sides are generated. A human
has to check that the test fails without the fix. That check does not
delegate.

**A test that asserts what the code does is not a test.** The specific
failure the assistant produces is a test that mirrors the implementation: the
same condition, the same order, the same edge cases. It passes. It would also
pass after a change that broke the behaviour, because it never asserted the
behaviour.

**The grade-2 route applies here too.** The mechanical version of this — a
test that must fail without the fix, a linter rule, a coverage floor — is a
check that runs. The judgement version — what a good test for this change
looks like — is a coding standard, and it belongs in the file the team
reviews. See [from a lesson to a check](#from-a-lesson-to-a-check).

### Observability

Unchanged in its demand, harder in its practice. The change still ships with
the signal that would have caught it. The difference is that when the signal
fires, the first question — _who wrote this?_ — has an answer that is now
"an assistant did, and the human sponsor is here".

### Traceability

The trail has to answer one more question than it used to: **was this
assistant-authored?** Not "maybe" — a query that returns a definite answer.

See [the evidence](#the-evidence).

## The roles

The four roles do not change. What changes is the edge case each of them now
has to handle.

**The author.** MUST NOT be an assistant identity. A pull request opened by
an App MUST carry a named human sponsor, and that person is the author for
accountability: they are the one the audit asks, the one who stops the line,
and the one who must be able to explain every line.

**The reviewer.** MUST be a human. A review submitted by an assistant is
evidence, not a review state — it MUST be `COMMENTED`, and it MUST NOT
contribute to the required approving review count. The reviewer's obligation
does not change: check the change against the acceptance criteria, not only
against the code.

**The releaser.** MUST be a human. The production deployment approval MUST NOT
be reachable by an assistant identity. This is worth checking rather than
assuming, because an environment's required reviewer can be a team, and a team
can contain an identity you did not think of as an actor.

**The area owner.** Unchanged, and now owns one more thing: the policy for
what assistants may do in their area. That policy belongs in the repository,
in this document or its successor, and it changes like anything else — in a
pull request, reviewed like anything else.

## The evidence

A rule that says "the trail must answer whether this was assistant-authored"
needs a marker. One marker, in three places, because each answers a different
question — and with one correction that the research forced.

| Where                                    | What it carries                                                | The question it answers                                     |
| ---------------------------------------- | -------------------------------------------------------------- | ----------------------------------------------------------- |
| **A label** on the issue or pull request | `ai-assisted` and, where useful, the tool and the step         | Which changes were assistant-authored?                      |
| **A section** in the pull request body   | What the assistant did, which tool, and what the human checked | What exactly was machine-made, and what was verified?       |
| **A prefix** in the pull request title   | A short marker, e.g. `[ai]`                                    | What did we ship? — release notes are generated from titles |

The third one is the awkward one, and it is not optional. Release notes are
generated from merged pull request titles, and the notes are therefore exactly
as good as the titles — [collaboration.md](collaboration.md) says so. If the
marker is not in the title, it does not reach the notes, and the trail stops
at the merge.

### What the platform gives you

An assistant that publishes through safe outputs leaves an **always-on
execution marker** on every issue, pull request body, comment and discussion
it creates:

```html
<!-- gh-aw-execution: {"version":1,"repo_id":…,"repository":"owner/repo","aw_workflow_id":"daily-team-status","run_id":…,"run_attempt":…,"run_url":"…","publishing_job":{"key":"…","check_run_id":…}} -->
```

It records the workflow, the run, the attempt and the publishing check run. A
second marker, `<!-- gh-aw-workflow-id: … -->`, groups items by workflow.
**Both survive `footer: false`** — that setting hides only the visible
attribution block, not the metadata.

The trail is therefore queryable, with no label and no title prefix needed:

```
repo:owner/repo is:issue is:open "gh-aw-workflow-id: daily-team-status" in:body
repo:owner/repo "gh-aw-workflow-id: bot-responder" in:comments
```

Two cautions about the marker. It describes **execution, not authorship** —
the triggering actor is not the publishing bot, so the publisher's identity
comes from the artefact, not from the trigger. And a rerun keeps the run ID
while changing the attempt, so the attempt is part of the identity.

### The correction: reviews carry no execution marker

**Pull request reviews, inline review comments and release updates do not
emit the execution JSON marker.** This is stated in the upstream
documentation, and it is the one place where the naive version of the evidence
rule is wrong.

It is not a reason to drop the rule. It is a reason to state it precisely:

> An assistant-authored **change** is identifiable from the pull request body,
> the label and the title prefix.
>
> An assistant's **review** is identifiable only by its visible footer.

Which makes `footer: "always"` mandatory on the review output rather than
optional. The footer is configurable — `always`, `none`, or `if-body` — and
`none` must not be used on a review the team will rely on. The default is
`always`, so this is a rule about not changing the default rather than about
changing it.

The visible footer carries more than a sentence of attribution. It can name the
model and the cost of the run — `sonnet46 · ~13 AIC` — and the detection
conclusion and reason. That makes a review greppable for both authorship and
cost, which is worth having even though it is not the same thing as a
machine-readable marker.

### The rule

**An assistant-authored change MUST be identifiable from the pull request
alone, without opening it, and MUST remain identifiable in the release
notes.**

**The queries that have to work.** These are the audit questions from
[collaboration.md](collaboration.md), plus one:

- Which pull requests were assistant-authored?
- Which pull requests were approved by an assistant? — the answer must be
  _none_, and you have to be able to ask it.
- Which assistant-authored changes reached production, and which of those were
  later reverted?

That last one is only answerable if the marker survives into the release. It
is also the question you will be asked first, and it is the one that makes the
marker worth having.

**A label is not enough on its own,** and the reason is worth stating: labels
are mutable, and a label that can be removed is a label that will be. The
marker in the title is harder to remove by accident, and the marker in the
body is the one that says what was actually verified.

## The stack

Claude Code, GitHub Actions, and GitHub Agentic Workflows. Named because the
mechanisms are the point, and because these three have the mechanisms.

### What each one is

**Claude Code** is the assistant itself: a command-line agent that reads a
repository, writes code, and runs commands. It is the tool — it acts under
the author's identity, and the platform cannot distinguish it from the author.

**GitHub Actions** is where the assistant runs when it runs without a human
watching. It is also where the required checks live, and where the merge gate
is enforced, which makes it the natural place to put the constraint.

**GitHub Agentic Workflows** (`gh aw`) are agentic automations declared in
Markdown with YAML frontmatter and compiled by `gh aw compile` into ordinary
GitHub Actions workflow files. The compiler applies hardening, and the
generated workflow is a normal workflow you can read in a diff. The public
gallery groups hundreds of starter workflows by task — issue triage, pull
request review, documentation maintenance, CI failure investigation,
dependency analysis, repository reporting — and the engine underneath is
pluggable. Claude Code is one of them, alongside Copilot, Codex, Gemini and
Pi.

Agentic Workflows reached general availability on 28 October 2026, following a
technical preview in February. That matters for one reason: the safe-output
model below is a supported mechanism rather than a preview feature.

### The compilation model

```
.github/workflows/
├── ci-doctor.md        # the agentic workflow — frontmatter + markdown
└── ci-doctor.lock.yml  # the compiled GitHub Actions workflow
```

Two properties of that model matter for a process document.

**The markdown body can be edited on github.com without recompiling.** Only
frontmatter changes require `gh aw compile`. So the instructions an agent
follows are reviewable text in a pull request, separate from the machinery
that runs them. That is grade 2, and it is the closest thing to a grade-1
control on the instructions themselves.

**The compiler pins every third-party action to a commit SHA**, resolving pins
from a cache, then the GitHub API, then embedded pins. This is exactly the
rule [collaboration.md](collaboration.md) already states — _pin third-party
actions to a commit SHA_ — enforced by the compiler rather than by a reviewer
remembering to. The compiler's own registry checks for action pinning, shell
template injection, workflow-run trigger scope and job timeouts.

The compiler is not an audit. Its own documentation says that authorisation,
engine policy, checkout provenance and publisher integrity _"need evidence
beyond an Actions AST."_

### The permission model

Reads by default, writes by request.

```yaml
permissions:
  contents: read
  actions: read
safe-outputs:
  create-issue:
  add-comment:
```

The agent job is read-only. `read-all` is for inspection workflows; `{}` or
`none` for computation-only ones. `id-token: write` is the only other write
scope, and it grants no ability to modify repository content — it exists for
OIDC. `copilot-requests: write` is the exception in the other direction: it
authorises organisation-billed inference and is never a compiler default.

Some scopes are App-only and **must always be declared as read**:
`administration`, `environments`, `workflows`, `repository-hooks`, the
repository-configuration family, the member and organisation families, and
`email-addresses` and `codespaces-metadata`.

### The Claude engine, specifically

Because the stack is Claude Code + GitHub Actions + Agentic Workflows, the
Claude engine's own limits are load-bearing.

```yaml
engine:
  claude
  permission-mode: dontAsk
permissions:
  contents: read
  issues: read
  copilot-requests: write
```

- **Authentication** is an API key or Anthropic workload identity federation.
  Subscription OAuth tokens are unsupported here, unlike in the standalone
  action.
- **Inference without a secret**: `model: copilot/claude-haiku-4.5` with
  `copilot-requests: write` bills inference through GitHub Copilot and
  requires no API key, no PAT and no Copilot token. The default agent sandbox
  is required: the harness holds the GitHub credential and Claude receives
  only a placeholder key.
- **Permission mode defaults to `dontAsk`**, and the engine's setting takes
  precedence over a `--permission-mode` flag passed through its arguments.
- **The MCP gateway's allow-list is enforced independently of the engine's
  permission mode.** A workflow configured `bypassPermissions` still cannot
  reach an MCP tool outside the gateway's allow-list. This is the one place
  where the loose permission mode does not loosen everything.

### Which workflow for which step

The gallery groups its workflows by task, and its task names line up with the
eight steps closely enough to be useful. The workflow names below are starting
points, not commitments.

| Step     | Gallery task             | Example workflows                                                          | The output that matters                                       |
| -------- | ------------------------ | -------------------------------------------------------------------------- | ------------------------------------------------------------- |
| Intake   | Issue Triage             | `auto-triage-issues`, `issue-triage-agent`, `aw-issue-clustering`          | `add-labels`, `add-comment`                                   |
| Classify | Issue Triage             | `issue-triage-agent`                                                       | `add-labels`                                                  |
| Plan     | Repository Maintenance   | `aw-issue-clustering`, `daily-issues-report`                               | `add-comment`                                                 |
| Build    | —                        | Claude Code locally, or `@claude` in a pull request comment                | `create-pull-request`                                         |
| Review   | Pull Request Review      | `pr-code-quality-reviewer`, `pr-specification-reviewer`, `security-review` | `submit-pull-request-review` with `allowed-events: [COMMENT]` |
| Verify   | CI Failure Investigation | `aw-failure-investigator`, `test-quality-sentinel`, `ci-coach`             | `create-check-run`, `add-comment`                             |
| Ship     | Repository Reporting     | `release`                                                                  | `update-release`                                              |
| Run      | Repository Maintenance   | `deployment-incident-monitor`, `daily-security-observability`              | `add-comment`, `create-issue`                                 |

Note the shape of the gallery's own descriptions. _"Automatically classify
new issues, identify duplicates, apply bounded labels, and ask for missing
information."_ _"Automatically inspect diffs for concrete defects and post
review feedback through controlled safe outputs."_ The gallery is careful to
say _bounded_ and _controlled_ — which is the same constraint this document
states, arrived at from the other direction.

### Cost

Two bills, not one: GitHub Actions runner minutes, and model inference. The
second is measured in **AI Credits**, and the guardrails are already built in
rather than something a team has to remember to add.

The defaults are a 20-minute timeout on the agentic step, a 60-minute timeout
on the generated agent job, a 10-minute timeout on the detection job, **1000
AI Credits per workflow run**, and **5000 AI Credits per workflow per day**.

| Field                   | What it does                                              |
| ----------------------- | --------------------------------------------------------- |
| `max-ai-credits`        | A ceiling on inference credits for one run                |
| `max-daily-ai-credits`  | A 24-hour ceiling for one workflow, across the repository |
| `user-rate-limit`       | Runs per user per window                                  |
| `cooldown`              | The minimum gap between runs                              |
| `timeout-minutes`       | Wall-clock bound on the job                               |
| `model: router/economy` | A cost-tiered route rather than a fixed model             |
| `model-routing`         | Picks the model per task                                  |
| `max-turns`             | A bound on a single run                                   |
| `concurrency`           | Serialises runs instead of letting them pile up           |

`gh aw audit` is the measurement instrument. It downloads run artefacts and
logs, analyses tool usage, and produces a report; two runs can be diffed into
a **behavioural diff**, and the avoided invocations from abstention decisions
are counted separately from retries.

This is the equivalent of the deployment-frequency measure in
[sdlc.md](sdlc.md) for automation: it tells you what the assistant is doing
and costing before it costs too much.

### The workflows to be careful with

The gallery contains outputs that can do the very things this document says
must not happen: `merge-pull-request` merges once policy gates pass,
`approve-workflow-run` approves a pending run, and
`resolve-pull-request-review-thread` resolves the threads a human reviewer is
supposed to resolve.

They exist because they are useful, and they are dangerous here for a specific
reason: each one is a **gate** — merge, deployment approval, review
resolution — and a gate that an assistant can operate is a gate the process
no longer has.

**Do not enable them on a repository with a merge gate.** If one of them is
enabled anywhere, the amendment ledger below does not apply to that
repository.

## Trying it on

The order matters, and it is the same order
[collaboration.md](collaboration.md) uses for a new gate: prove the control by
making it refuse something, before you rely on it.

The upstream rollout guide names four rungs, and the middle two are easy to
confuse:

1. **Report-only mode.** The workflow reports; it writes nothing.
2. **Staged mode** — `safe-outputs.staged: true` runs the workflow fully and
   previews the writes in the run summary instead of making them. Staging can
   be set globally or per output type.
3. **Shadow evaluation** — the workflow performs real writes against a
   disposable non-production target, to prove the write path behaves.
4. **Direct production writes.**

> `staged` and shadow evaluation are not interchangeable: staged mode answers
> _what the workflow would do_, while shadow evaluation answers _whether the
> real write path behaves correctly on a safe non-production target._

**First, report-only.** Nothing writes, so nothing can be broken, and the
outputs are still visible.

**Second, staged.** The workflow runs fully and the writes appear in the run
summary instead of happening. Read the previews until you can predict them.

Note what staged mode is not: it is not a sandbox. Custom jobs, scripts,
external MCP servers and custom credentials are not contained by it. It
contains the safe outputs, which is what you are trying on.

**Third, shadow evaluation**, when the staged preview is not enough — when the
question is whether the real write path behaves, rather than what the
workflow intends to do. The guide's design rules are worth keeping:

- _Production truth stays authoritative._ Do not let the evaluation surface
  become the new source of truth.
- _Correction evidence needs provenance._ Record actor type, manual versus
  automated source, trust status.
- _Evaluation surfaces should remain disposable._

**Fourth, production**, and only then.

**Before any of it: one workflow, one step.** Intake is the right place to
start: the outputs are labels and comments, both reversible, and the blast
radius of a wrong triage is a mislabelled issue. Nothing you configure at this
step can merge anything.

**Verify the review constraint before you rely on it.** Configure
`allowed-events: [COMMENT]`, then have the assistant review a pull request and
**read the review it submitted**. Confirm the state is `COMMENTED` and that
the pull request still shows zero approvals. A control you have not seen refuse
something is a control you are assuming — the same sentence
[collaboration.md](collaboration.md) uses about a bypass list and about push
protection.

**Not first: the build step.** Letting an assistant open pull requests is the
most useful thing on the list and the most likely to go wrong quietly, because
of the CI trap in step 4. If you do it early, check that a push by the
assistant actually starts the workflow.

## What this does not settle

- **How much of the process an assistant should touch at all.** This document
  assumes the answer is "most of it, with the authority withheld". A team may
  reasonably decide that the Build step is where assistants belong and the
  rest is not, and that is a defensible answer.
- **Whether an assistant-authored change should carry a different tier.** The
  argument here is that the tier follows what the change touches, and the
  counter-argument — that a change nobody hand-wrote deserves more scrutiny,
  not less — is not answered by this document.
- **Whether the durable record belongs in the repository or in the issue
  tracker.** The two skill toolkits disagree and neither is wrong: one commits
  its specs and plans, the other publishes its specs and tickets to the
  tracker. Both keep the working half out of the repository. A team has to
  choose, and this document does not.
- **How much a team should govern the tool kind at all, or only constrain
  it.** The grades say what can be enforced. They do not say how much should
  be.
- **What happens when the assistant and the human disagree.** Not because it
  is rare, but because every rule above assumes the human is competent to
  judge the assistant's output, and that assumption has a cost that grows
  with the assistant's autonomy.
- **Cost.** The five measures in [sdlc.md](sdlc.md) are about delivery, not
  about tooling. The credit ceilings and rate limits are documented; the
  arithmetic is the team's.
- **Whether the rules belong in [sdlc.md](sdlc.md), in
  [collaboration.md](collaboration.md), or in a third document.** The ledger
  below proposes an answer, and it is a proposal.

## The amendment ledger

If this try-on is adopted, this is what would change where. Each row is an
amendment to a named place in an existing document, and each names the
configuration that would enforce it. Nothing else in those documents moves.

| Where                                 | The amendment                                                                                                              | The configuration that would enforce it                     |
| ------------------------------------- | -------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------- |
| `sdlc.md` — the flow table            | A ninth column, or a note under the existing eight steps, recording that an assistant may feed a step but never satisfy it | —                                                           |
| `sdlc.md` — Build                     | The sponsor rule: an assistant-authored change MUST have a named human sponsor who can explain every line                  | —                                                           |
| `sdlc.md` — Build                     | The CI trap: an assistant push MUST use an installation token, and the CI triggers MUST include the events it produces     | —                                                           |
| `sdlc.md` — Review                    | An assistant review MUST be `COMMENTED` and MUST NOT contribute to the required approval count                             | `allowed-events: [COMMENT]`, `require-fresh-snapshot: true` |
| `sdlc.md` — Ship                      | The production deployment approval MUST NOT be reachable by an assistant identity                                          | `approve-workflow-run` not enabled                          |
| `sdlc.md` — the title convention      | A marker in the pull request title, so the marker reaches the release notes                                                | `title-prefix`                                              |
| `sdlc.md` — The roles                 | An assistant is not a role; a sponsor is named for assistant-authored changes                                              | —                                                           |
| `sdlc.md` — What we measure           | Optionally: assistant-authored changes as a dimension of the change-fail-rate measure                                      | `gh aw audit`                                               |
| `sdlc.md` — Security                  | The integrity default differs between public and private repositories, and the team chooses                                | `min-integrity: approved`                                   |
| `collaboration.md` — §6 Review        | An App approval counts toward required reviews, and there is no humans-only setting — so the control is the event type     | `allowed-events: [COMMENT]`                                 |
| `collaboration.md` — §7 The gate      | The bypass list and App identities: an assistant's identity in a bypass list is a keyholder, not a control                 | —                                                           |
| `collaboration.md` — §8 CI            | An assistant push MUST start the workflow, or the check it was supposed to run never runs                                  | installation token; trigger events                          |
| `collaboration.md` — §13 Offboarding  | The offboarding order gains the assistant's credentials, and the credential is retired at the provider                     | —                                                           |
| `collaboration.md` — §14 Traceability | The trail gains one question: was this assistant-authored?                                                                 | the execution marker; the workflow-id search                |
| `curriculum/feature-glossary.md`      | The Copilot entry is joined by entries for the assistant and for agentic workflows                                         | —                                                           |
| `docs/README.md`                      | This file is indexed                                                                                                       | —                                                           |

Two rows in that ledger are worth flagging before anything else is written,
because they are the ones that will change people's day-to-day: the title
convention, and the fact that an App approval counts.

## Where this came from

This document is a try-on, written as one. It was drafted with AI assistance
and then read, argued with and edited by a human before anything was
committed. The provenance footer says `hand-authored` because
`curriculum/scripts/check-docs.sh` admits exactly two forms — a lab number, or
`hand-authored` — and naming a lab that did not produce it would be a lie the
audit trail then repeats.

That gate is itself a small finding: a repository that asks where every
document came from has no way to record that a document was machine-assisted.
If this try-on is adopted, the honest fix is a third footer form, and that
change belongs to the curriculum rather than to this document.

The claims about platform behaviour come from GitHub's own documentation, from
the `github/gh-aw` and `anthropics/claude-code-action` repositories, and from
Claude Code's documentation. The claims about what the platform will and will
not refuse were checked against the product documentation rather than
inferred, because the difference between them is the entire content of the
rule above.

Two research notes hold the evidence for the material that was not already
here: [the skill-toolkit note](research/ai-tooling-skills.md) for the tool
kind and the grades of enforceability, and [the agentic-workflows
note](research/github-agentic-workflows.md) for the actor and the step. Where
this document states that a control is enforced, it means the upstream
documentation says so — which is a different claim from "it was observed
refusing something". The rule for that is the rule this document already
states for gates: see the control refuse something before relying on it.

<!-- produced-by: hand-authored -->
