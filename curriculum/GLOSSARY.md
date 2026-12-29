> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# Glossary

The words this curriculum uses: for itself, for the GitHub features it teaches on, and for the practice target it teaches with. For what each GitHub platform feature _is_, see `feature-glossary.md` — that file describes the features; this one fixes the words the course uses for them.

## Language

### The course

**Curriculum**:
The thirteen **Labs** and the material that teaches them. The curriculum and its practice target are one project: the course is the purpose, and `orders-api` exists so the course has something real to bite on.

**Kit**:
The published package a learner forks and runs: the **Curriculum**, the **Substrate**, and the **Platform layer** together.

**Training overlay**:
The part of a repository that a real enterprise repository would not contain, and which is deleted before it goes to production.

**Lab**:
One unit of the course: a scenario, tasks that end in a merged pull request, and a **Verifier** that checks the result. Numbered 00 to 12; Lab 00 provisions the environment.
_Avoid_: lesson, exercise

**Round**:
One complete pass through the **Curriculum**, from a **Round resume point** to a **Finished story**. A learner can run as many rounds as they like, each in its own repository.

**Round resume point**:
The tagged commit that is the pristine state a **Round** starts from: the labs present, every task genuinely undone, every planted flaw genuinely planted. `TheResumePoint_0` names the first one.
_Avoid_: checkpoint, base branch

**Finished story**:
The state of a repository after a **Round**: the thirteen **Labs** merged in order, leaving the git history itself as the record of the course.

**Lab resume point**:
The commit a **Lab**'s work started from, recorded in that lab's README so a lost learner can return to it.
_Avoid_: checkpoint, reset point

**Drill**:
A hands-on exercise inside a **Lab** in which the learner attempts an action that should be refused, to prove that a boundary is real. The least-privilege drill and the offboarding drill are the two.
_Avoid_: lab, exercise, task

**Gate**:
An enforced condition that work must satisfy before it may proceed: a required **Status check**, a required review, a required code-owner review, or a branch rule.
_Avoid_: check, wall, policy

**Status check**:
A named CI job whose result a **Gate** waits on.
_Avoid_: gate

**Verifier**:
The per-**Lab** script that asserts the GitHub-side state actually changed. The kit ships it; the learner never writes one.
_Avoid_: verification script, test, gate

**Hints**:
The per-**Lab** file offering three escalating levels of assistance, none of which is the answer.
_Avoid_: solutions, answers, help

**Rehearsal**:
A run of the whole **Curriculum** in a throwaway organization, used to prove that the **Labs** work.
_Avoid_: practice run, dry run

**Kit defect**:
A failure of a **Verifier** attributable to the **Kit** rather than to the learner or to a stale environment.
_Avoid_: defect (the rehearsal report uses the bare word for both kinds)

**Tier**:
Which GitHub environment the scripts and labs act on, set by `XGH_TIER`: `build` (this repository), `rehearsal` (a throwaway organization), or `learner` (the organization Lab 00 provisions). Every other name the labs use is derived from the tier.
_Avoid_: environment

**Teammate simulator**:
The second GitHub account the learner creates, standing in for the counterparty that GitHub will not let a single account be — the reviewer, the approver, the **Bypass actor**.
_Avoid_: teammate account, second account, Alex

### The three layers

**Substrate**:
The practice target: `src/`, its tests and the tooling configs. The `orders-api` service the **Labs** operate on, deliberately small enough that the collaboration mechanics stay in focus.
_Avoid_: product, service

**Platform layer**:
`.github/` — the repository's own collaboration configuration, seeded permissive and progressively tightened by the **Labs**. On its own, "platform" always means GitHub.
_Avoid_: platform team, GitHub

### Fidelity to enterprise

**Enterprise reality**:
The section of a **Lab** README that states what GitHub Enterprise adds to, or changes about, what the lab just did on the Free plan.
_Avoid_: enterprise notes

**Available**:
A fidelity status for a GitHub capability that is real on the learner's plan and is exercised in a **Lab**.

**Emulated**:
A fidelity status for a GitHub capability the real mechanism for which does not exist on the learner's plan; the **Lab** teaches a faithful stand-in and says so.

**Documented**:
A fidelity status for an Enterprise-only capability; the **Lab** explains the feature and the risk it addresses, and does not pretend to reproduce it.

**Bypass actor**:
The team or role permitted to merge past a **Gate**. On this course it is `team-core`, in `pull_request` mode.
_Avoid_: admin, override

**Ownership map**:
The mapping from path pattern to the team that owns it, held in `.github/CODEOWNERS`. The last matching pattern wins.

### The practice target

**Order**:
A placed purchase: an id, the **Customer** it belongs to, a **Region**, its **Order lines**, and the instant it was placed.
_Avoid_: purchase, transaction

**Order line**:
One line of an **Order**: a SKU, a quantity, and a unit price in cents.
_Avoid_: line (means a line of a diff, a row of a CSV, or a line of terminal output)

**Customer**:
The party an **Order** is placed for, named on the order by `customerId`. The service holds no customer record of its own.
_Avoid_: client, buyer, account

**Region**:
The tax region an **Order** is placed in — one of `US-CA`, `US-NY`, `US-TX`, `GB`, `DE`. It decides the tax rate.
_Avoid_: country, jurisdiction

**Export**:
The CSV rendering of a set of **Orders**. `toCsv` renders them all; `exportOrderCsv` renders the ones matching a date filter.
_Avoid_: report (means a bug report)

**Export status**:
The poll endpoint `GET /orders/exports/{exportId}/status`, carrying the export's `state` — `queued`, `running`, `ready` or `failed` — a percentage and the moment it was last written. `ready` and `failed` are terminal.
_Avoid_: state (that is the field), status check (that is a **Gate**), job (that is the background work)

**Tax table**:
The tax rate for each **Region**, in basis points, held in `src/domain/tax.ts`. Lab 10 republishes it across repositories as a shared package.
_Avoid_: discount table (that is a different thing), tax rate (that is one row of this table)

**Discount code**:
A code that applies a percentage discount once the subtotal clears a minimum: `WELCOME10`, `BULK15`.
_Avoid_: coupon, promotion

**Environment**:
A named deployment target with its own protection rules: `staging`, `production`.

**Deployment**:
A recorded act of deploying a commit to an **Environment**.
_Avoid_: release

**Release**:
A named, tagged artifact with notes. It is a different object from a **Deployment**, created by a different command, and only one of the two is gated by a human.
_Avoid_: deployment, the act of shipping

**Hotfix**:
A fix shipped to production without waiting for the sprint. It branches off `main`, is merged by a **Bypass actor**, and its release is cut before the merge rather than after.
_Avoid_: emergency fix, the branch (say "hotfix branch")

**Board**:
The Projects v2 project Lab 03 builds, addressed by URL and by number. Its cards are the issues and pull requests themselves, so it cannot drift out of sync.
_Avoid_: project (means the software product)

**Iteration**:
A time box on the **Board**, with dates, holding the work of one sprint.
_Avoid_: sprint (a sprint branch is a git branch)

**Policy**:
An enforced rule about how work may proceed, expressed as platform configuration rather than as a reminder.
_Avoid_: runbook (the runbook is the document that explains the policy)

**Runbook**:
A document that says what to do when something is on fire, or what a **Policy** means in practice. The runbooks live in `docs/runbooks/`.
_Avoid_: policy, guide
