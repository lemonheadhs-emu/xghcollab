# How people draft an SDLC — a research note

> Written 2026-12-29. The evidence base for `docs/sdlc.md`.
>
> This note answers one question: **what makes a software-development process
> document that a team can follow and act on**, rather than one that is filed
> and ignored. It is a reference note, not a proposal — the proposal is
> `docs/sdlc.md`.

## How this research was gathered, and what that costs it

Primary sources, fetched and read: the Scrum Guide, NIST SP 800-218, the
Azure DevOps overview and roles pages, the AWS DevOps and Continuous Delivery
pages, Humble's Continuous Delivery site, the DORA metrics history, the Agile
Manifesto principles, the ISO 12207 publisher previews, GitLab's engineering
handbook, and Google's engineering-practices review guide. Full corpus on
disk: `D:/tmp/sdlc-research/src/` and `%TEMP%/pages/`.

Three caveats, stated plainly:

- **ISO/IEC/IEEE 12207 is paywalled.** The official previews are on disk
  (`C:/tmp/12207_2017_preview.pdf`, `C:/tmp/12207_2026_preview.pdf`) and were
  used for direct quotation. The _full_ text was obtained by a peer research
  agent from a third-party-hosted scan and OCR'd locally, with key table pages
  visually checked against the publisher's preview. Quotations beyond the
  preview pages should be treated as **unverified against the publisher's
  copy**. The 1995 and 2008 editions were not obtained at all; their structure
  is reconstructed from the 2017 edition's own Annex I mapping table.
- **Two sources were unreachable.** The AWS DevOps Lens PDF returned 404 and
  403 from every candidate path, and the DORA metrics guide itself failed to
  fetch (the metrics _history_ post was retrieved instead).
- **One requested paper does not exist.** A 2015 paper titled "Documentation
  as Executable Code" could not be located by exact title. Adjacent evidence
  was found — the CMU SEI article _Three Challenges to Documentation for DevOps
  Teams_ (T. Waits) and the MSR 2015 study _Co-evolution of infrastructure and
  source code_ (Jiang & Adams) — but not the paper.

## 1. No standard prescribes a lifecycle model

This is the single most important finding, because it is the one that most
often gets skipped.

**ISO/IEC/IEEE 12207** is the international standard for software life cycle
processes. It states that it "does not prescribe a specific software life
cycle model, development methodology, method, modelling approach, or
technique." Its processes "are not aligned to any specific stage in a software
life cycle" — all of them "involve planning, performance, and evaluation
activities that should be considered for use at every stage." And: "the order
that the processes are presented in this document does not imply any
prescriptive order in their use." Annex A makes **tailoring** a normative
part of the standard: organisations select the subset of processes they need.
The standard also distinguishes **verification** ("objective evidence that a
system or system element fulfils its specified requirements") from
**validation** ("objective evidence that the system, when in use, fulfils its
business or mission objectives and stakeholder requirements").

**NIST SP 800-218 (SSDF v1.1)** has the same shape for security: "Few
software development life cycle (SDLC) models explicitly address software
security in detail, so secure software development practices usually need to be
added to each SDLC model." SSDF is a "core set of high-level secure software
development practices that can be integrated into each SDLC implementation."

**Consequence for the document.** Any SDLC process document has to _choose_ a
model and say so, because no authority will choose it for them. And the choice
is revisable: the standard treats tailoring as normal, not as an exception.
A document that presents its phases as _the_ standard is making a claim the
standard does not support.

## 2. The recognised shapes

| Shape                  | Structure                                      | Source                                                                                         |
| ---------------------- | ---------------------------------------------- | ---------------------------------------------------------------------------------------------- |
| Sequential / waterfall | fixed stages, each completed before the next   | via 12207's list of models: waterfall, incremental, spiral, iterative, evolutionary (adaptive) |
| Agile / sprint         | timeboxed iterations; roles, events, artifacts | Scrum Guide, https://scrumguides.org/scrum-guide.html                                          |
| Continuous delivery    | one flow, no "dev complete" phase              | https://continuousdelivery.com/what-is-continuous-delivery/                                    |
| Continuous deployment  | as CD, minus the human production decision     | https://aws.amazon.com/devops/continuous-delivery/                                             |

**Continuous delivery** is defined as "the ability to get changes of all types
— including new features, configuration changes, bug fixes and experiments —
into production, or into the hands of users, safely and quickly in a sustainable
way." Its distinguishing move: it "completely eliminate[s] the integration,
testing and hardening phases that traditionally followed 'dev complete', as
well as code freezes."

**Continuous delivery vs. continuous deployment** is one distinction, and it
is exactly the one this curriculum already teaches: "The difference between
continuous delivery and continuous deployment is the presence of a manual
approval to update to production."

**Microsoft** states the mainstream flow in one line: **Plan → Code → Build →
Test → Deploy → Monitor → Repeat** (https://learn.microsoft.com/en-us/azure/devops/).

**The Agile Manifesto**'s twelve principles (https://agilemanifesto.org/principles.html)
are the best-known statement of the iterative alternative: "Welcome changing
requirements, even late in development", "Deliver working software frequently",
"Working software is the primary measure of progress."

## 3. What real process documents actually contain

### GitLab's engineering handbook — the closest public analogue

The handbook is the most complete public example of a working, GitHub-shaped
process documentation set: 1,916 entries under `content/handbook/engineering`
alone. Its pages share a structure that is worth copying:

```
front matter:  title, description, status
## Attributes            — date created, target end date, links, related issue
## Problem To Solve      — why this process exists, stated as a problem
## Business Goal         — what it is meant to achieve
### Exit Criteria        — ✅ Done / ✏️ In-progress, with a threshold and a "Current:"
## Roles and Responsibilities — table: role | person | title
## Meetings              — cadence
```

Three things to copy from that shape:

- **Exit criteria are quantified and have a current value.** The issue
  prioritisation page states thresholds and then measures them: "Improve lead
  time for the top 25% of customer requested issues from `x` to `y` — Current:
  N/A", "> 80% of Product Managers regularly use the dashboards — Current: N/A".
  A criterion without a measurement is a wish.
- **A step that has failed says so and says where to go.** "If pass, move to
  Step 3. If fail, exit WG or cycle back to Step 1."
- **Roles are named as roles, with a named holder.** The table pairs a role
  (Executive Sponsor, Facilitator, Functional Lead, Member) with a person and
  a title.

### GitLab's merge-request handling — risk-tiered gates

This is the most directly transferable idea in the whole corpus, because it
answers "how much process does a change get?" with an enumerated answer rather
than a slogan:

| Risk   | What it needs                                                                                   |
| ------ | ----------------------------------------------------------------------------------------------- |
| Low    | merges automatically once findings are addressed and required checks are green; no human review |
| Medium | one human reviewer approves and merges                                                          |
| High   | a second, **independent** reviewer in addition to the first                                     |

**High-risk changes are enumerated**, not implied: "changes to database schema,
authentication or authorization, billing, secrets, customer data, or public API
contracts." "Security fixes are always high risk."

Required checks are also enumerated: "a green pipeline, clean security scans,
test coverage for the changed lines, and functional tests for new behavior."

### Google's engineering practices — the reviewer checklist

Google's code review guide (https://google.github.io/eng-practices/review/)
answers a narrow question — _what does a reviewer look for?_ — with an explicit
list: design, functionality, complexity, tests, naming, comments, style,
documentation. It then splits into two companion how-to documents, one for
reviewers and one for change authors. That is a document set, not a document.

### RFC 7322 and RFC 2119 — a structure and a language for standards

RFC 7322 (https://www.rfc-editor.org/rfc/rfc7322.html) gives a document
structure that separates the mandatory from the optional: unnumbered front
matter, then numbered body sections, with normative references distinguished
from informative ones. RFC 2119
(https://www.rfc-editor.org/rfc/rfc2119.html) gives the language: **MUST**,
**MUST NOT**, **SHOULD**, **SHOULD NOT**, **MAY**.

This is the mechanism for making a process document _specify_ rather than
_advise_, and it costs nothing to adopt.

## 4. What makes a gate real

**Cooper's stage-gate** (Robert G. Cooper, _Perspective: Third-Generation New
Product Processes_, Journal of Product Innovation Management, 1994) is the
canonical treatment. Its design rules:

- **Criteria are defined before the stage**, not invented at it.
- **Evidence determines progression** — the gate decides from what exists, not
  from opinion.
- **The decision authority must be able to stop, hold or recycle the work.**
  A gate that can only say "go" is a status meeting.
- **Gate weight should scale with the stage's cost and risk.** Light gates fit
  cheap reversible experiments; heavier gates fit stages where cost or risk
  rises sharply.

**V-Modell XT** (https://weit-verein.de/v-modell-xt-und-v-modell-xt-bund-in-version-2-4-erschienen/)
shows the machinery in a regulated setting: mandatory **decision gates**
evaluate whether the required products are finished before the next project
section may begin, and verification and validation happen at **every level of
decomposition**, not once at the end. Its 21 named decision points
(_Projekt genehmigt_, _Anforderungen festgelegt_, _Abnahme erklärt_,
_Projekt abgeschlossen_) are a reminder that a gate has a name and a moment.

**Quality gates** in the CI/CD sense have three distinct levels that are
routinely conflated (https://aws.amazon.com/devops/continuous-delivery/):

- **Continuous integration** verifies every change through automated checks on
  a shared mainline.
- **Continuous delivery** makes every passing change releasable while
  retaining a human release decision.
- **Continuous deployment** automatically releases every change that passes.

And a gate needs its edge cases defined: a **required check that is never
reported blocks forever**, while a **skipped** one usually does not. A gate
that does not state what happens when a result is missing is not a gate.

**Policy-as-code** (OPA, https://www.openpolicyagent.org/) adds three more
properties worth copying: **deny by default**, **decision logging** (the input,
the output, the policy version), and **staged rollout** — warn mode before
blocking. Plus the exception path: a policy that cannot be temporarily
overridden is a policy that will be violated instead.

**Kubernetes' cherry-pick guide** separates two things that are usually
conflated: the **merge mechanics** (one independently reviewed pull request per
target branch, created newest-to-oldest, retaining normal review, CI, milestone
and release-note requirements) and the **admission policy** (which changes are
even eligible: security fixes, regression fixes, critical bug fixes, dependency
prerequisites, release-branch test stabilisation). Admission policy is a
decision about _what may be changed_; merge mechanics is a decision about _how_.

## 5. Roles and accountability

Microsoft's Azure DevOps roles page
(https://learn.microsoft.com/en-us/azure/devops/) enumerates: contributor,
software developer, product owner, scrum master, DevOps (builders, testers,
release managers), stakeholder, and three tiers of administrator. It is a
complete list and, as a _tool-shaped_ list, a bad model to copy — it describes
what a particular platform lets you be.

Two better sources:

- **GitLab** names roles as _roles_ and says who holds them, and states the
  eligibility rule plainly: "Every engineer is eligible to review... There
  should be no barrier preventing anyone from reviewing available merge
  requests."
- **The issue prioritisation page** uses **DRI** — "Directly Responsible
  Individual" — as the unit of assignment, not a team.

**The failure mode is specific:** every activity owned by a team and nobody
in particular. A team cannot be paged at 03:00.

**Google SRE's postmortem guidance**
(https://sre.google/sre-book/postmortem-culture/) closes the loop: a
postmortem without a corrective action is "a reading exercise", and corrective
actions need "a single owner, absolute due date, priority, normal work-tracker
entry, and recurring closure review."

## 6. What makes a process document actionable

**Diátaxis** (https://diataxis.fr/) names four documentation modes with
different cognitive needs — tutorial, how-to, explanation, reference — and the
anti-patterns that come from mixing them. The one that matters most here:

> **How-to drift** — long history/theory before steps. Task readers can't scan.
> Move "why" to an Explanation page; link at top.

Also relevant: "**Explanation proceduralized** — install steps in philosophy
pages." The cure is a link, not a copy.

**ISO 9001 clause 7.5** draws the distinction that matters for a living
process document: **maintained documented information** states _how work should
be done_ and is revised as the process changes; **retained documented
information** is _evidence that work was performed_ and is unalterable. A
process document is maintained; the records the process produces are retained.

**SOC 2** (AICPA Trust Services Criteria) adds the evidence discipline:
criteria prescribe _desired outcomes_, not a fixed control, tool, policy, or
testing frequency; and documented controls require "timestamped, attributable,
gap-free evidence to demonstrate consistent operation." Type 1 examinations
assess control _design_ at a point in time; Type 2 assess design _and operating
effectiveness_ over a period. **The lesson: require artifacts that demonstrate
the process ran, not policies that say it should.**

**Governance research** on document lifecycles surfaced a usable progression:
IDEA → DRAFT → REVIEW → CANDIDATE → NORMATIVE → DEPRECATED → SUPERSEDED, with
a stated source-of-truth precedence so a lower-level document cannot silently
override a higher-level contract, and with _current guidance_ and _historical
evidence_ in separate canonical locations.

**The strongest negative result:** Google engineering-practices no longer
publishes its testing guidance. Exemplars rot, and a process document that
points at a dead exemplar is worse than one that points at nothing.

## 7. What to measure

DORA's metrics are grouped into two factors (https://dora.dev/):

- **Software Delivery Throughput** — change lead time, deployment frequency,
  failed deployment recovery time.
- **Software Delivery Instability** — change fail rate, deployment rework rate
  (added 2024, when change fail rate was found to act as a proxy for the
  rework a team must perform).

The property that makes these usable in a portable document: "measuring these
factors over time gives teams a high-level understanding of their performance,
**regardless of their technology stack**."

## 8. What the research does not settle

- **How many roles a portable document should name.** RACI and DRI both appear;
  neither is settled, and the GitLab and Microsoft lists are shaped by their
  platforms rather than by first principles.
- **Whether a phase ladder or a continuous pipeline is the right spine.**
  Continuous delivery's case against phases is real — it "eliminates the
  integration, testing and hardening phases" — but 12207's position is that the
  processes are not stage-bound in the first place, so the question is partly
  ill-posed.
- **The right granularity.** Every exemplar is organisation-specific; none
  answers "how long should a phase be" or "how many steps per phase".

## 9. What we are going to do differently

The design decisions this research drove, and the evidence for each:

1. **State the model, and say it is a local choice.** Because 12207 prescribes
   none and treats tailoring as normal.
2. **Use MUST / SHOULD / MAY.** Because that is what makes a process document
   specify rather than advise (RFC 2119).
3. **Separate the phases from the gates.** Criteria are defined before the
   stage; the gate decides from evidence; the decision authority can stop, hold
   or recycle (Cooper).
4. **Tier the gates by risk.** Low / medium / high, with the high-risk list
   enumerated — database schema, authentication and authorisation, billing,
   secrets, customer data, public API contracts — and security fixes always
   high risk (GitLab).
5. **Make every exit criterion name a record, not a claim.** A criterion with a
   threshold and a current value, not a sentence about intent (GitLab's exit
   criteria; SOC 2's evidence discipline).
6. **Keep verification and validation distinct** (12207), and put verification
   at every level rather than only at the end (V-Modell XT).
7. **Define the edge cases of every gate** — missing result, skipped check,
   expired approval — because "a required check that is never reported blocks
   forever" (AWS; the quality-gate literature).
8. **Name a small set of roles, each with a named holder** (DRI), and state who
   is eligible to do each (GitLab: every engineer is eligible to review).
9. **Keep the "why" out.** The rationale lives in `docs/collaboration.md`; this
   document states the steps and links across (Diátaxis: how-to drift).
10. **Require evidence of operation**, and route incidents back into the
    backlog with an owner and a date (SOC 2; Google SRE).
11. **State the document's own lifecycle**, and keep the current guidance and
    the historical record in separate places (ISO 9001 §7.5; governance
    research).
12. **Measure outcomes, not tools** — the five DORA metrics, "regardless of
    their technology stack."

<!-- produced-by: hand-authored -->
