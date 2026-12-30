# GitHub Agentic Workflows — a research note

> Written 2026-12-30. The evidence base for materialising
> [docs/ai-assistance.md](../ai-assistance.md).
>
> This note answers one question: **what does GitHub Agentic Workflows
> actually give a team that wants an AI assistant inside an enforced GitHub
> process** — concretely enough to write the process document around it. It is
> a reference note, not a proposal. The proposal is
> [docs/ai-assistance.md](../ai-assistance.md).
>
> The proposal was subsequently split in two: the procedure is
> [docs/ai-assistance.md](../ai-assistance.md), and the reasoning and the
> mechanisms are [docs/ai-mechanics.md](../ai-mechanics.md). The section
> references below — including the table in §11 — are to the single-document
> draft this note was written against.

## How this research was gathered, and what that costs it

**Primary sources, fetched and read in full:** the `github/gh-aw` repository's
own documentation, at `docs/src/content/docs/reference/`, `.../guides/` and
`.../reference/engines/`; and the frontmatter of the starter workflows in
`.github/workflows/`. Sixteen pages, all from one repository, all fetched
directly with the GitHub API rather than through a search engine, because the
repository is the product's own documentation and a search result would have
been a summary of it.

**The research was assembled with AI assistance**, reading and quoting the
upstream sources, and every claim below was checked against a fetched page
rather than recalled. The sources are cited inline so a reader can go and look.

Two caveats, stated plainly:

- **The upstream documentation is the vendor's own account of its product.** It
  is the authoritative source for what the product does and is not an
  independent audit of whether it does it well. The `gh aw` repository
  documents a released vulnerability in versions `>= 0.83.3, < 0.85.4` in its
  own README, which is worth reading as a signal about how the project treats
  its own security claims.
- **Nothing here was executed.** The findings are read from documentation and
  from real workflow sources, not from running the tool. Where this note says
  a control is enforced, it means the documentation says so — which is a
  different claim from "it was observed refusing something". The
  materialisation of [docs/ai-assistance.md](../ai-assistance.md) should
  follow the rule it already states for gates: see the control refuse
  something before relying on it.

## 1. What it is, and where it stands

GitHub Agentic Workflows (`gh aw`) is an open-source Go CLI extension that
compiles **Markdown workflow files** into ordinary GitHub Actions workflows.

- **Open source**, MIT, at `github/github/gh-aw`. Developed with GitHub Next,
  Microsoft Research and Azure Core Upstream.
- **Status:** technical preview 13 February 2026; **generally available 28
  October 2026**, announced as "from research demonstrator to general
  availability". GA matters here for one reason — the mechanisms below are
  supported features rather than preview behaviour.
- **Installation:** `gh extension install github/gh-aw`.

**The compilation model is the first thing to understand**, because it decides
what a process document can say.

```
.github/workflows/
├── ci-doctor.md        # the agentic workflow — frontmatter + markdown
└── ci-doctor.lock.yml  # the compiled GitHub Actions workflow
```

`gh aw compile` transforms the `.md` into a `.lock.yml`: it embeds the
frontmatter, applies hardening, pins actions to commit SHAs, and arranges for
the markdown body to be loaded at runtime.

Two properties of that model matter for a process document:

- **The markdown body can be edited on github.com without recompiling.** Only
  frontmatter changes require `gh aw compile`. So the instructions an agent
  follows are reviewable text in a pull request, separate from the machinery
  that runs them.
- **The compiler pins third-party actions to commit SHAs** and caches those
  pins in `actions-lock.json`. At runtime, `compat.json` blocks workflows
  compiled with a revoked compiler version or one below the minimum.

That second point is a direct answer to a rule
[docs/collaboration.md](../collaboration.md) already states — _pin third-party
actions to a commit SHA_ — and it is enforced by the compiler rather than by a
reviewer remembering to.

## 2. The three kinds of AI, in the product's own vocabulary

[docs/ai-assistance.md](../ai-assistance.md) sorts assistants by whether the
platform can refuse them. The product turns out to have a vocabulary for the
same distinction, which is worth using.

**The engine** is which model runs: `engine: claude`, `engine: copilot`,
`engine: codex`, `engine: gemini`, `engine: pi`. It is configured either
scalarly (`engine: claude`) or as an object with a provider:

```yaml
engine:
  id: codex
  model-provider: github
```

**The tools** are what the agent can reach. `tools.github.mode` chooses between
a local proxy and `gh-proxy`; `toolsets` narrows the GitHub API surface
(`[issues]`, `[issues, labels]`, `[actions, issues, pull_requests]`); `bash` is
an allow-list of command patterns (`["git diff:*", "grep:*"]`).

**The safe outputs** are what the agent is allowed to _cause_. This is the
part that carries the process rules.

## 3. The permission model: reads by default, writes by request

> GitHub Agentic Workflows uses read-only permissions by default for security,
> with write operations handled through safe outputs.

```yaml
permissions:
  contents: read
  actions: read
safe-outputs:
  create-issue:
  add-comment:
```

The compiler adds `actions: read` itself, for its own workflow-freshness
check. `copilot-requests: write` is the opposite case: an authored
top-level permission for organisation-billed inference, never a compiler
default.

Shorthands: `read-all` for inspection workflows, `{}` or `none` for
computation-only ones. `id-token: write` is the only other write scope and
grants no ability to modify repository content — it exists for OIDC.

Some scopes are GitHub-App-only and **must always be declared as `read`**:
`administration`, `environments`, `workflows`, `repository-hooks` and the
repository-configuration family; `members` and the organisation family;
`email-addresses` and `codespaces-metadata`.

## 4. Safe outputs: a request is not an action

This is the mechanism the whole of
[docs/ai-assistance.md](../ai-assistance.md) leans on, and it is more precise
than the note currently describes.

> Safe outputs separate action requests from execution: the agent requests
> actions through structured output, and separate permission-controlled jobs
> execute permitted requests. This separation limits the agent's direct
> permissions and supports validation, auditability and per-operation limits.

Concretely:

- **The agent job is read-only.** The write happens in a different job, with
  different permissions, that holds the token.
- **Every output type has a `max:`** — a cap on how many of that action a run
  may request. `add-labels` defaults to 5 calls; `create-issue` to 1.
- **The request and the execution are separately recorded.** The record says
  "requested"; the executor says "done".

### The controls the note needs

| Control                             | Where it lives                                                                                     | What it does                                                                 |
| ----------------------------------- | -------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------- |
| **Review event type**               | `safe-outputs.submit-pull-request-review.allowed-events: [COMMENT]`                                | The assistant comments; it cannot approve                                    |
| **Review freshness**                | `require-fresh-snapshot: true`                                                                     | A review must be against the current head SHA, or it is skipped              |
| **Superseding old blockers**        | `supersede-older-reviews: true`                                                                    | A clean `COMMENT` review dismisses older blocking reviews from the same flow |
| **Which PRs get reviewed**          | `required-labels: [automated]`, `required-title-prefix: "[bot] "`                                  | The assistant only touches pull requests that declared themselves            |
| **Which labels may be applied**     | `safe-outputs.add-labels.allowed: [bug, feature, enhancement, ...]`                                | An allow-list, not a free-for-all                                            |
| **Structured output with a schema** | `safe-outputs.data: {issue_number: integer, label: string, confidence: string, reasoning: string}` | The agent's answer is typed and validated                                    |
| **Per-item schema**                 | `item-schema: {required: [name, rationale, confidence], additionalProperties: false}`              | Each proposed item carries its own reasoning and confidence                  |
| **Ordering between outputs**        | `depends-on: [so_AbCdEf012345]`                                                                    | A dependent output does not run unless its prerequisite actually published   |
| **An external authority**           | `safe-outputs.authorization: {endpoint, audience}`                                                 | Something outside the workflow must say yes before an output runs            |

Two of these are worth calling out to a reader of the process document:

**`allowed-events: [COMMENT]`** is the single most important line in the
product for this process. The upstream documentation says it directly:
_"Prefer `allowed-events: [COMMENT]` so bot reviews stay informative and
non-blocking."_ A `COMMENTED` review carries no approval and blocks nothing,
so it cannot open a merge gate. This is the difference between a policy and a
control.

**`add-labels.allowed`** is the allow-list that
[docs/ai-assistance.md](../ai-assistance.md) recommends at the Intake step —
_"let it propose labels from a fixed set, and let it never remove one"_ — and
it is already a configuration field rather than an instruction to be careful.

**`depends-on` fails closed**, which is unusual and valuable: _"Missing,
ambiguous, or cyclic dependencies also fail closed."_ And the acknowledgement
is explicit — an `output_id` _"identifies the queued operation, not a created
issue or pull request"_ and _"does not establish success."_

### The catalogue

The full set of safe outputs is large. The ones a process document needs to
know about, by surface:

| Surface           | Outputs                                                                                                                                                                                  |
| ----------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Issues**        | `create-issue`, `update-issue`, `close-issue`, `link-sub-issue`, `add-labels`, `remove-labels`, `add-comment`, `assign-to-user`, `set-issue-type`, `set-issue-status`, `set-issue-field` |
| **Discussions**   | `create-discussion`, `update-discussion`, `close-discussion`                                                                                                                             |
| **Pull requests** | `create-pull-request`, `update-pull-request`, `close-pull-request`, `merge-pull-request` (experimental), `push-to-pull-request-branch`                                                   |
| **Reviews**       | `submit-pull-request-review`, `create-pull-request-review-comment`, `reply-to-pull-request-review-comment`, `resolve-pull-request-review-thread`, `add-reviewer`                         |
| **Gates**         | `approve-workflow-run`                                                                                                                                                                   |
| **Checks**        | `create-check-run`                                                                                                                                                                       |
| **Security**      | `create-code-scanning-alert`, `autofix-code-scanning-alert`, `create-security-advisory`                                                                                                  |
| **Release**       | `update-release`                                                                                                                                                                         |
| **Control**       | `dispatch-workflow`, `call-workflow`, `dispatch-repository-event`, `noop`, `request-continuation`                                                                                        |

**`merge-pull-request` and `approve-workflow-run` are the two the process
document must forbid.** `merge-pull-request` merges once policy gates pass;
`approve-workflow-run` approves a pending run in the _"action required"_
state. Each one is a gate, and a gate an assistant can operate is a gate the
process no longer has.

## 4b. Three controls the note did not know about

These emerged from the upstream documentation and are the most valuable
material in this note.

### Integrity filtering — filtering by trust, not by permission

`tools.github.min-integrity` restricts which GitHub content an agent can read,
by the **author association** of the issue, pull request or comment, and by
whether that content has been merged.

| Level        | Meaning                                     |
| ------------ | ------------------------------------------- |
| `merged`     | Content already merged into the main branch |
| `approved`   | From an author with write association       |
| `unapproved` | From anyone else                            |
| `none`       | No trust requirement                        |

The MCP gateway checks the integrity of each item a GitHub tool call returns
and **removes items below the configured minimum before the model sees them**.
Each removal is logged as a `DIFC_FILTERED` event.

```yaml
tools:
  github:
    min-integrity: approved
    blocked-users: []
    trusted-users: []
    approval-labels: []
    refusal-labels: []
```

`min-integrity` is **`approved` by default on public repositories** and opt-in
on private and internal ones. `refusal-labels` downgrades an item to `none`,
overriding any promotion from `trusted-users` or `approval-labels`.

This is a materially stronger prompt-injection control than anything
[docs/ai-assistance.md](../ai-assistance.md) currently says. The note's
security section argues that an assistant reading an issue body is executing
untrusted text. This is the mechanism that makes the argument enforceable: the
agent does not merely get _advised_ to distrust a stranger's comment — the
gateway removes it.

### Threat detection — a job between the agent and the write

When safe outputs are configured, a threat-detection job runs automatically
**after the main job and before safe outputs are applied**. It looks for
prompt injection, secret leaks and malicious code patches.

Default mode is warning: `continue-on-error: true`. In that mode a detected
threat **aborts non-reviewable outputs**, converts
`push-to-pull-request-branch` into a review pull request, and annotates
reviewable outputs without blocking their creation.

```yaml
safe-outputs:
  threat-detection:
    continue-on-error: false # block all safe outputs on detection
```

Setting it to `false` fails the detection job and blocks every safe output.

One behaviour is worth knowing because it is a fail-closed edge case: **if the
activation prompt is unavailable, the detection job fails and safe outputs are
blocked even in warn mode.** A missing input stops the writes.

### Protected files — a built-in analogue of CODEOWNERS

By default, when `create-pull-request` modifies protected files, the workflow
**submits a changes-requested review** (`request-review`), and
`merge-pull-request` is blocked. Branch protection or rulesets are still
recommended to require approval before merge.

This is ownership enforced by the tool rather than by the repository's
`CODEOWNERS` file, and it means a team running `gh aw` gets a second,
independent ownership map unless it notices.

### And the two defaults that are on by default

- **Strict mode is on by default** and **cannot be disabled on public
  repositories at runtime**. It can be locked repository-wide with
  `"strict": true` in `aw.json`. The compiler runs built-in workflow linters.
- **The agent sandbox** defaults to `sandbox.agent: awf` (Agent Workflow
  Firewall). Disabling it requires `features.dangerously-disable-sandbox-agent:
true` **and** `strict: false`, and it is always rejected in strict mode. The
  MCP gateway enforces `allowed:` on each `mcp-servers:` entry
  **independently of the engine's own permission mode** — so a Claude
  workflow configured `bypassPermissions` still cannot reach an MCP tool
  outside its allow-list.

## 5. The Claude engine, specifically

Because the stack in
[docs/ai-assistance.md](../ai-assistance.md) is Claude Code + GitHub Actions +
Agentic Workflows, the Claude engine's own limits are load-bearing.

```yaml
engine: claude
permissions:
  contents: read
  issues: read
  copilot-requests: write
```

- **Authentication:** `ANTHROPIC_API_KEY` or Anthropic workload identity
  federation. **Subscription OAuth tokens are unsupported in the `gh aw`
  engine** — which is a real difference from the standalone
  `anthropics/claude-code-action`, which does accept `CLAUDE_CODE_OAUTH_TOKEN`.
  Anyone porting between the two needs to know this.
- **Inference without a secret:** `model: copilot/claude-haiku-4.5` with
  `copilot-requests: write` bills inference through GitHub Copilot and
  requires **no** `ANTHROPIC_API_KEY`, no PAT and no `COPILOT_GITHUB_TOKEN`.
  The default agent sandbox is required for this: the harness holds the
  GitHub credential and Claude receives only a placeholder key.
- **Permission mode defaults to `dontAsk`.** Actions needing approval are
  denied; read-only actions proceed. `engine.permission-mode` overrides any
  `--permission-mode` passed through `engine.args`. `tools.edit: false` denies
  repository edits even under an explicit override. **Safe outputs do not
  independently grant file-write access** — they grant MCP access.
- **Supported:** native web search, bare mode, top-level `max-turns`,
  per-command bash pre-approval, custom `engine.harness` scripts.
  **Not supported:** Copilot-specific `max-continuations`, native
  `engine.agent` selection.
- **Model ids differ by provider.** Copilot writes Claude versions with a dot
  (`claude-opus-5.5`); Anthropic uses hyphens (`claude-opus-5-5`). The harness
  maps between them.
- **Bare mode** restricts native tools to Bash, Edit and Read, and disables
  dynamic workflows unless `engine.bare: false`.

## 6. Cost, rate and effort controls

All top-level, all in the frontmatter, all documented:

| Field                                                   | What it does                                                       |
| ------------------------------------------------------- | ------------------------------------------------------------------ |
| `max-daily-ai-credits: 10000`                           | A daily ceiling on inference credits                               |
| `user-rate-limit: {max-runs-per-window: 5, window: 60}` | Runs per user per window                                           |
| `cooldown: 6h`                                          | Minimum gap between runs                                           |
| `timeout-minutes: 20`                                   | Wall-clock bound on the job                                        |
| `model: router/economy`                                 | A cost-tiered route rather than a fixed model                      |
| `model-routing: adaptive: true`                         | Picks the model per task                                           |
| `max-turns`                                             | Bound on a single run (Claude engine)                              |
| `cache:`                                                | Cache the agent's prefetched artifacts between runs                |
| `experiments:`                                          | A/B test agent behaviour, with guardrail metrics and `min_samples` |

`gh aw audit` is the measurement instrument. It downloads run artifacts and
logs, analyses MCP tool usage and network behaviour, and produces a Markdown
or JSON report. Two runs can be diffed to produce a **behavioural diff**;
`--group` aggregates findings; `--search` retrieves unified-session evidence
with local BM25 ranking; `--parse` populates `behavior_fingerprint` and
`agentic_assessments`.

This is the equivalent of the deployment-frequency measure in
[docs/sdlc.md](../sdlc.md) for automation: it tells you what the assistant is
doing and costing before it costs too much.

## 7. Safe rollout: the ladder, and the words for its rungs

The upstream guide names four rungs, and distinguishes two that are easy to
confuse:

1. **Report-only mode.**
2. **Staged mode** — `safe-outputs.staged: true` runs the workflow fully and
   previews the writes in the run summary instead of making them. Staging can
   be set globally or per output type.
3. **Shadow evaluation** — the workflow performs real writes against a
   disposable non-production target, to prove the write path behaves.
4. **Direct production writes.**

> `staged` and shadow evaluation are not interchangeable: staged mode answers
> _what the workflow would do_, while shadow evaluation answers _whether the
> real write path behaves correctly on a safe non-production target._

The guide's design rules are worth quoting, because they are the same
sentiments as [docs/collaboration.md](../collaboration.md) arriving from a
different direction:

- _Production truth stays authoritative._ Do not let the evaluation surface
  become the new source of truth.
- _Correction evidence needs provenance._ Record actor type, manual versus
  automated source, trust status.
- _Evaluation surfaces should remain disposable._

## 8. Provenance and queryability

This is the part that most directly answers the evidence rules in
[docs/ai-assistance.md](../ai-assistance.md), and it contains one fact that
contradicts a rule in that document.

**Always-on execution marker.** Every issue, pull request body, comment and
discussion published through a safe output carries an invisible marker:

```html
<!-- gh-aw-execution: {"version":1,"repo_id":…,"repository":"owner/repo","aw_workflow_id":"daily-team-status","run_id":…,"run_attempt":…,"run_url":"…","publishing_job":{"key":"…","check_run_id":…}} -->
```

It records the workflow, the run, the attempt and the publishing check run.
A second marker, `<!-- gh-aw-workflow-id: … -->`, groups items by workflow.
**Both survive `footer: false`** — that setting hides only the _visible_
attribution block.

**The trail is queryable:**

```
repo:owner/repo is:issue is:open "gh-aw-workflow-id: daily-team-status" in:body
repo:owner/repo "gh-aw-workflow-id: bot-responder" in:comments
```

**And here is the fact that contradicts the note.** The documentation is
explicit:

> PR reviews, inline review comments, and release updates do not emit the
> execution JSON marker.

So on the **review** surface — the surface where the rule "an assistant's
review must be identifiable" matters most — the machine-readable provenance is
absent. The only marker available there is the **visible footer**, which is
configurable and can be turned off with `footer: false`.

This is not a reason to reject the rule. It is a reason to state it more
precisely: **an assistant-authored change is identifiable from the pull request
body and the label, but an assistant's _review_ is identifiable only by its
visible footer**, so `submit-pull-request-review` should carry
`footer: "always"` and the process should not promise a machine-readable
provenance marker on reviews.

## 9. Real frontmatter, for the eight steps

The gallery groups workflows by task, and the task names line up with the
process steps closely enough to be useful. What follows is real frontmatter
from the upstream starter workflows, trimmed to the fields that carry process
meaning.

**Intake / Classify** — bounded labelling, with an allow-list and a schema:

```yaml
on:
  schedule: 'daily around 14:00 on weekdays'
  workflow_dispatch:
permissions:
  issues: read
  copilot-requests: write
tools:
  work-queue:
    worker: true
    require-assignment: true
    schedule-pool: daily
  github:
    min-integrity: approved
    toolsets: [issues, labels]
safe-outputs:
  data:
    issue_number: integer
    label: string
    confidence: string
    reasoning: string
  add-labels:
    issue-intent: true
    target: '*'
    max: 5
    pull-requests: false
    allowed: [bug, feature, enhancement, documentation, question, help-wanted, good-first-issue]
    item-schema:
      type: object
      required: [name, rationale, confidence]
      additionalProperties: false
```

**Review** — the shape that enforces "comments, never approvals":

```yaml
on:
  pull_request:
    types: [ready_for_review]
    paths-ignore: ['*.md', 'docs/**']
safe-outputs:
  submit-pull-request-review:
    allowed-events: [COMMENT]
    footer: 'always'
    required-labels: [ai-assisted]
    target: 'triggering'
```

**Verify** — an abstain rule, so the assistant can decline to act:

```yaml
skip-if-decision:
  - >-
    Do @pr-meta.json, @test-diff.txt and @missing-build-tags.txt
    conclusively establish that no supported behavioral test changed and no
    hard guideline violation exists, so the act-vs-noop rubric requires no
    review? Abstain for unavailable, stale, or truncated evidence, any hard
    violation, or any behavioral test change.
```

`skip-if-decision` is **experimental** — the compiler warns on a non-empty
list — but the shape is the interesting part. Each question returns `deny`,
`allow` or `unknown`, and the note in the upstream docs is precise about the
third: _"Abstain for unavailable, stale, or truncated evidence."_ That is an
abstention primitive, and it is the honest answer to "what should the assistant
do when it is not sure?"

**Run** — an incident record with a cap:

```yaml
safe-outputs:
  create-issue:
    max: 1
```

## 10. What this research does not settle

- **Whether any of it has been observed working.** Everything above is read
  from documentation and from real workflow sources. The control has not been
  seen refusing anything, and
  [docs/collaboration.md](../collaboration.md) is right that a control you
  have not seen refuse is a control you are assuming.
- **Cost.** No figure is quoted here because the variables are the runner
  minutes, the model, the prompt length and the number of turns. The controls
  are documented; the arithmetic is the team's.
- **Whether the assistant's output is any good.** The product makes it easy to
  run an assistant. Whether its findings are worth reviewing is not a property
  of the tool.
- **The `gh aw` security record.** The repository documents a released
  vulnerability in `>= 0.83.3, < 0.85.4`. What the project's own process looks
  like afterwards is not something this note investigated, and a team putting
  it in a merge gate is entitled to ask.
- **How the workflow behaves under a fork pull request**, where GitHub does
  not pass secrets. The `claude-code-action` documentation is explicit that
  fork pull requests get no secrets; whether the compiled `gh aw` workflow has
  the same property was not confirmed from the fetched pages.

## 11. What this changes in docs/ai-assistance.md

The point of this note is to make that document concrete. Here is what each
section of the note currently says, and what the material turns it into.

| Section of `ai-assistance.md` | Currently                                 | Becomes                                                                                                                               |
| ----------------------------- | ----------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------- |
| The three kinds of AI         | "actor", "step", "tool" in prose          | The product's own vocabulary: `engine:`, `tools:` and `safe-outputs:`. The three kinds map onto configuration blocks                  |
| The rule                      | Three controls, named                     | Three controls, each with its exact configuration — `allowed-events`, the App's permission set, and `safe-outputs`                    |
| Step 1, Intake                | "allow-list the labels"                   | `add-labels.allowed: [...]`, `max: 5`, and `item-schema` with required `rationale` and `confidence`                                   |
| Step 5, Review                | "COMMENTED only"                          | `allowed-events: [COMMENT]`, `require-fresh-snapshot: true`, `supersede-older-reviews: true`, `required-labels`                       |
| Step 6, Verify                | "an assistant check must not be required" | `create-check-run` exists; the argument is unchanged                                                                                  |
| Step 7, Ship                  | "must not approve a deployment"           | `approve-workflow-run` is the output to not enable                                                                                    |
| Step 8, Run                   | "a draft incident record"                 | `create-issue` with `max: 1`                                                                                                          |
| Security                      | "the assistant reads untrusted text"      | `min-integrity: approved`, `blocked-users`, `refusal-labels`, threat detection, the sandbox, `permission-mode: dontAsk`               |
| Evidence                      | A label, a body section, a title prefix   | The `gh-aw-execution` marker and the `gh-aw-workflow-id` search query — **and the correction that reviews carry no execution marker** |
| Trying it on                  | "staged mode first"                       | The four-rung ladder: report-only → staged → shadow evaluation → production                                                           |
| Cost                          | Named as a control                        | `max-daily-ai-credits`, `user-rate-limit`, `cooldown`, `model-routing`, and `gh aw audit` as the instrument                           |
| The amendment ledger          | Thirteen rows                             | Unchanged, but now each row can name the configuration that would enforce it                                                          |

**Three corrections the material forces on the document:**

1. **The evidence rule for reviews is wrong as written.** It says an assistant
   review must be identifiable. The machine-readable provenance marker does not
   exist on reviews, so the rule has to be narrowed to the visible footer, and
   `footer: "always"` becomes mandatory rather than optional.

2. **The security section understates what is available.** It says an
   assistant triggered by an issue body is a prompt-injection surface, and then
   proposes only identity and permission controls. There is a content-trust
   control — `min-integrity` — that removes untrusted content before the model
   sees it, and a detection job that runs between the agent and the write.
   Both are stronger than anything the document currently claims.

3. **The "no human-readable AI marker" claim needs checking against the
   footer.** The document assumes the visible footer is configurable and
   therefore optional. For reviews it must be mandatory. For issues and pull
   request bodies the execution marker is always on regardless, so the visible
   footer is a convenience rather than a control.

**One thing the material does not change:** the central rule. _AI feeds gates,
it never satisfies one._ If anything the upstream documentation supports it
more strongly than the document does — the product ships a
`merge-pull-request` output and an `approve-workflow-run` output, both of
which are gates, and both of which have to be forbidden for the rule to hold.

<!-- produced-by: hand-authored -->
