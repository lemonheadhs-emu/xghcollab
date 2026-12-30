# What a skill toolkit imposes on a team — a research note

> Written 2026-12-30. The evidence base for revising the "tool" section of
> `docs/ai-assistance.md`.
>
> This note answers one question: **what do agent skill toolkits actually
> impose on a team, and which of that can be made to hold?** It is a reference
> note, not a proposal — the proposal is `docs/ai-assistance.md`.
>
> The proposal was subsequently split in two: the procedure is
> [docs/ai-assistance.md](../ai-assistance.md), and the reasoning and the
> mechanisms are [docs/ai-mechanics.md](../ai-mechanics.md). The section
> references below are to the single-document draft this note was written
> against.

## How this research was gathered, and what that costs it

Both toolkits were read **locally**, as git checkouts of their upstream
repositories, because a local checkout is the primary source and a web fetch
would have been a second-hand copy of the same thing:

| Toolkit           | Repo                           | Local state            |
| ----------------- | ------------------------------ | ---------------------- |
| Superpowers       | `github.com/obra/superpowers`  | v6.1.1, HEAD `d884ae0` |
| mattpocock/skills | `github.com/mattpocock/skills` | v1.3.2, HEAD `a4351dd` |

Three agents read them against three separate questions — superpowers' process
structure, mattpocock's process structure, and how the two compose — each
capped at five files beyond the README, three sources, and roughly 250 words
of prose. Two claims an agent flagged as uncertain were checked directly
afterwards: the routing layer's staleness, and the state of the local
configuration. Both held.

Four caveats, stated plainly:

- **Neither upstream documents the combination.** Grepping the mattpocock
  checkout for "superpower" returns one hit, and it is a false positive — the
  phrase "a debugging superpower" in `diagnosing-bugs`. Grepping the
  superpowers checkout for "mattpocock" returns nothing. The only artefact
  anywhere that describes the pair is a **locally authored** file, and it is
  described in §4.
- **The skill inventories are complete; the skill bodies are not.** Every
  claim below about which artefacts a skill produces comes from that skill's
  own text, read directly, except for `teach`, `retro`, `handoff`, `wizard`
  and `triage`, whose artefact claims come from `ask-matt`'s descriptions
  rather than from those files themselves.
- **The 84 KB superpowers changelog was grepped, not read.** It was used to
  close the question of whether enforcement was ever harder than it is now.
- **`~/.claude/` is not a git repository.** Several findings below are about
  files that have no version history at all, which is itself part of the
  finding rather than a gap in the research.

## 1. Three layers, and only the bottom one is reviewed

The material separates into three layers, and they are not equally real. This
distinction is the spine of the note, because it is the answer to the question
`docs/ai-assistance.md` currently gets wrong.

| Layer                 | What it is                                   | What it can refuse                | Is it reviewed                      |
| --------------------- | -------------------------------------------- | --------------------------------- | ----------------------------------- |
| **1. The skill text** | Prose in a `SKILL.md`                        | **Nothing**                       | No — it is prompt text              |
| **2. The harness**    | Hooks, frontmatter markers, plugin manifests | Some things                       | No — it is the tool's configuration |
| **3. The repository** | `CLAUDE.md`, `docs/agents/`, committed plans | Everything, if it is written down | **Yes**                             |

Layer 1 is what both collections are mostly made of, and it is the weakest.
A `SKILL.md` is an instruction the model is asked to honour. There is no
permission rule, no hook, and no script in either collection that can veto a
code write, a commit, or a skipped step. Superpowers' own design document
lists `PreToolUse` hooks for path enforcement as unimplemented "Phase 4"
work — so the intent to hard-enforce exists and has not shipped.

Layer 3 is where the two collections both say the durable material belongs,
and it is the only layer a team can actually review.

**The consequence for `docs/ai-assistance.md`:** the current claim that the
tool "leaves no trace of its own" is true of GitHub's record and false of the
working tree. Both toolkits write durable artefacts, and the question is
whether they are in the repository or in a scratch directory.

## 2. Superpowers: a spine, and one bootstrap that arms it

### The spine

One flow, with one branch point:

```
brainstorming → using-git-worktrees → writing-plans
                                      ↓
                    subagent-driven-development  |  executing-plans
                                      ↓
                    requesting-code-review → finishing-a-development-branch
```

`test-driven-development` runs inside implementation; `systematic-debugging`,
`receiving-code-review`, `dispatching-parallel-agents`, `writing-skills` and
`verification-before-completion` are side branches. The transitions are
declared inside each skill, not centrally — `brainstorming` ends with:

> **The terminal state is invoking writing-plans.** Do NOT invoke
> frontend-design, mcp-builder, or any other implementation skill. The ONLY
> skill you invoke after brainstorming is writing-plans.

### The one hard mechanism

`hooks/hooks.json` registers exactly one hook:

```json
{
  "hooks": {
    "SessionStart": [
      {
        "matcher": "startup|clear|compact",
        "hooks": [
          {
            "type": "command",
            "command": "\"${CLAUDE_PLUGIN_ROOT}/hooks/run-hook.cmd\" session-start"
          }
        ]
      }
    ]
  }
}
```

It reads `using-superpowers/SKILL.md` and re-injects it as
`<EXTREMELY-IMPORTANT>` context. Because the matcher includes `clear` and
`compact`, the bootstrap is re-armed after every context reset.

**This is an arming mechanism, not a gate.** It cannot refuse anything; it
only ensures the model has been told the rules. The changelog makes the intent
explicit — on Codex the hook was **removed**, because:

> Codex no longer ships a SessionStart hook. Codex reliably triggers skills on
> its own, and the bootstrap hook made the UX worse rather than better.

The hook exists to compensate for a model that will not self-trigger. Where
the model self-triggers reliably, the maintainers dropped it. That is worth
knowing before describing superpowers as "enforced": it is prompt-enforced,
re-armed at session start.

The wrapper also degrades silently — `run-hook.cmd` falls through to
`exit /b 0` with the comment _"plugin still works, just without SessionStart
context injection"_. A broken toolchain removes the whole enforcement layer
without an error.

### The device it uses instead of a gate

If the gate does not exist, the substitute is a **rationalisation table**. The
`using-superpowers` skill carries a nine-row "Red Flags" table whose entire
purpose is to make the model recognise its own excuses:

| Thought                          | Reality                                        |
| -------------------------------- | ---------------------------------------------- |
| "This is just a simple question" | Questions are tasks. Check for skills.         |
| "The skill is overkill"          | Simple things become complex. Use it.          |
| "I need more context first"      | Skill check comes BEFORE clarifying questions. |

`test-driven-development` and `verification-before-completion` carry the same
device, in a banner form:

> **NO PRODUCTION CODE WITHOUT A FAILING TEST FIRST** — Write code before the
> test? Delete it. Start over.

> **NO COMPLETION CLAIMS WITHOUT FRESH VERIFICATION EVIDENCE** — If you
> haven't run the verification command in this message, you cannot claim it
> passes. … "Skip any step = lying, not verifying"

### The durable / ephemeral split

Superpowers divides its own artefacts in two, by design:

|           | Path                                                                                  | Git                                                                                 |
| --------- | ------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------- |
| Durable   | `docs/superpowers/specs/YYYY-MM-DD-<topic>-design.md`                                 | **committed** — "Write design doc … and commit"                                     |
| Durable   | `docs/superpowers/plans/YYYY-MM-DD-<feature>.md`                                      | **committed**                                                                       |
| Ephemeral | `.superpowers/sdd/` — task briefs, implementer reports, review diffs, progress ledger | **ignored** — "`git clean -fdx` will destroy the ledger (it's git-ignored scratch)" |

The progress ledger exists because of a specific observed failure:

> Conversation memory does not survive compaction. In real sessions, controllers
> that lost their place have re-dispatched entire completed task sequences —
> the single most expensive failure observed.

### The register

Superpowers writes in emphatic plain English, not RFC 2119. There is no MUST
in the RFC sense anywhere; there are banners, "Red Flags" tables, and
imperatives. Two more that matter for a process document:

> **Continuous execution:** Do not pause to check in with your human partner
> between tasks. … "Should I continue?" prompts and progress summaries waste
> their time.

> User instructions (CLAUDE.md, AGENTS.md, GEMINI.md, etc, direct requests)
> take precedence over skills, which in turn override default behavior.

That precedence ladder is the single most useful sentence in either toolkit
for the question this note is about, and §4 returns to it.

## 3. mattpocock/skills: a flow with a deliberately closed catalogue

### The flow, not the tiers

Upstream has **no complexity tiering**. Its router is `ask-matt`, and it is
flow-shaped: _"You don't remember every skill, so ask."_

```
main flow:  grill-with-docs → to-spec → to-tickets → implement
                                            → tdd → code-review → pr → retro
on-ramps:   triage · diagnosing-bugs · wayfinder
underneath: domain-modeling · codebase-design
precondition: setup-matt-pocock-skills
```

Its stated philosophy is anti-prescriptive rather than tier-prescriptive:

> Approaches like GSD, BMAD, and Spec-Kit try to help by owning the process.
> But while doing so, they take away your control and make bugs in the process
> hard to resolve.

### The one hard mechanism, and it is a marker

Upstream splits every skill by **who can invoke it**, and encodes that as a
frontmatter marker pair — `disable-model-invocation: true` in Claude Code,
`policy.allow_implicit_invocation: false` in `agents/openai.yaml` — with an
invariant:

> A user-invoked skill may invoke model-invoked skills, but it can never reach
> another user-invoked skill.

> The test for whether a skill should stay model-invoked: could the model
> usefully reach for this autonomously? (Reuse is the reason to extract a
> skill, not the test.)

Of 27 shipped skills, 16 are user-invoked and 11 model-invoked. This is a
hard boundary — it is a marker, not a convention, and a skill that carries it
is unreachable by another skill entirely.

Upstream also has a real CI gate, and it is worth noting what it gates:

> `scripts/check-frontmatter.mjs` parses every `SKILL.md` frontmatter with
> yaml — "the parser the `skills` installer uses, so a skill that would be
> skipped on install fails here first"

It runs on every pull request via `.github/workflows/check.yml`. It does **not**
check the invocation markers; that invariant is held by prose convention plus
`AGENTS.md`.

### The curation bar, and the archive of rejections

`SCOPE.md` sets a two-part bar for anything proposed:

> 1. **Observed failure.** It describes something that went wrong in a real
>    session … A hypothetical improvement ("it would be better if…") does not
>    clear this part.
> 2. **Fits the philosophy.** … and it is not a config option, a
>    harness-specific branch, or a tweak to suit one person's workflow.
>    **Those belong in your own `CLAUDE.md` / `AGENTS.md`, or in a fork**

> **New skills**: proposals and contributions are closed. If the behaviour
> composes from existing skills, it does not get a new one.

`.out-of-scope/` holds twelve rejected concepts, each with a reason. Three of
them bear directly on how a team should compose these tools:

- **`harness-name-collisions.md`** — a skill is not renamed to dodge a
  harness built-in. _"How a harness resolves two things with the same name is
  the harness's behaviour, not the skill's."_ The fix is
  `"disableBundledSkills": true` or namespaced invocation. Note the scope
  limit: this covers collisions with harness built-ins only, **never with a
  second skill collection**.
- **`subagent-recursion.md`** — skills do not guard against recursive
  invocation. _"The harness should be responsible for stopping infinite
  subagent loops, not skills. A guard written into one skill's prose covers
  only that skill, costs tokens on every run, and still depends on the model
  choosing to obey it."_
- **`doc-landing-flow.md`** — _"Where they're committed, and when, is up to
  you: your branching strategy, your review process, or your own `CLAUDE.md` /
  `AGENTS.md` can set the rule for your repo."_

### Where the durable record goes — and where it does not

This is the sharpest difference between the two collections, and it has no
right answer:

| Artefact                | Where it lands                                                                                            |
| ----------------------- | --------------------------------------------------------------------------------------------------------- |
| The spec                | **The issue tracker** — "publish it to the project issue tracker"                                         |
| Tickets                 | The issue tracker with native blocking edges, or `.scratch/<feature>/issues/*.md`                         |
| Research note           | "a single Markdown file … Save it where the repo already keeps such notes; match the existing convention" |
| Glossary, ADRs          | `GLOSSARY.md`, `docs/adr/`                                                                                |
| Repo configuration      | `docs/agents/*.md` plus an `## Agent skills` block in `CLAUDE.md`                                         |
| **Code review**         | **Nothing on disk** — an in-chat report                                                                   |
| **Architecture review** | **The OS temp directory**, "so nothing lands in the repo"                                                 |

Superpowers commits its durable half into the repository. Mattpocock publishes
its durable half to the issue tracker. Both keep their working half out of the
repository. A team has to choose, and the doc should say which it chose and
why.

### The register

`grep -rnE "\b(MUST|SHOULD|REQUIRED|SHALL)\b"` across the whole upstream
repository, excluding the changelog, returns **zero hits**. "Must" and "should"
appear roughly 250 times, as ordinary English modals inside prose.

That is a smaller fact than it looks. `docs/sdlc.md` uses RFC 2119, and this
note's subject collections do not. When `docs/ai-assistance.md` quotes either
of them, a reader who has just read "MUST" in the RFC sense will over-read an
English modal. §6 says what to do about it.

## 4. The composition is not upstream, and it is already stale

### What the composition actually is

The only artefact describing the pair is `~/.claude/skills/choose-skill/` —
a `SKILL.md` plus a `registry.json` (v2.0.0) whose description is in Chinese:

> 小需求 Matt、大需求可选 superpowers 的组合最佳实践。本文件是 choose-skill
> 路由层的结构化数据源。

It declares both upstreams with their repos, install commands, tier
assignments and philosophies. It is not in either upstream repository, it is
not in any repository at all — **`~/.claude/` is not a git repository** — and
it is one day newer than the plugin checkout it routes over.

It is also the only place the tiering exists. `choose-skill` supplies the
entire L1/L2/L3 layer, including the principle upstream never states:

> **Bias down.** When torn between two tiers, pick the lower one. You can
> always escalate mid-task if reality proves heavier; you cannot cheaply
> refund tokens already burned on ceremony.

### It is already a router that lies

`choose-skill` routes `A merge/rebase conflict` to `resolving-merge-conflicts`.
That skill was **archived and deleted upstream in v1.3.0**:

> **Archived.** This skill was removed from the plugin in v1.3.0 and is no
> longer maintained. Nothing replaces it.

It is absent from the plugin manifest. Ten further promoted upstream skills
are missing from the routing table entirely, and five user-invoked and five
model-invoked skills are missing from the two invocation lists.

Upstream names this failure mode exactly, in `AGENTS.md`:

> a new skill it never mentions, or a stale one it still routes to, **is a
> router that lies**.

And the router-hygiene rule that would have caught it is written down and
was not applied:

> whenever you add, rename, remove, or change how a user-reachable skill fits
> the flows, re-read `ask-matt`'s `SKILL.md` and update it so the map stays
> accurate

**Nothing detects the drift.** There is no gate on a routing layer, because a
routing layer is not a skill — so `check-frontmatter.mjs` never sees it, and
`~/.claude/` is not under version control.

### The one real conflict, and how it is resolved

The two collections disagree about process weight, in the same words:

|                  | Directive                                                                                                                                                                                                                          |
| ---------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Superpowers      | _"If you think there is even a 1% chance a skill might apply … YOU MUST USE IT. This is not negotiable."_ — and its Red Flags table answers the objection _"The skill is overkill"_ with _"Simple things become complex. Use it."_ |
| The local router | _"Bias down."_ — and its Anti-rationalizations answer the same objection: _"'The skill is overkill' → no; Superpowers stays out of L1 and L2."_                                                                                    |

`brainstorming` compounds it: _"Do NOT invoke any implementation skill … until
you have presented a design and the user has approved it. This applies to
EVERY project regardless of perceived simplicity."_

**Neither side resolves it, because both are skills.** Superpowers' own
precedence ladder says user instructions beat skills — but `choose-skill` is a
skill, so nothing ranks it above `using-superpowers`.

The resolution is therefore not a matter of choosing between them. It is a
matter of **where the rule is written**. Superpowers states the ladder
explicitly:

> User instructions (CLAUDE.md, AGENTS.md, GEMINI.md, etc, direct requests)
> take precedence over skills, which in turn override default behavior.

A composition rule placed in `CLAUDE.md` or a `.claude/rules/` file outranks
both. A composition rule placed in a third skill does not. That is a
mechanical fact about the precedence ladder, and it is why the local
`rules/` files can already resolve a concurrency clash that the skills cannot:
`rules/research.md` pre-empts `rules/agents.md` on fan-out by naming which
wins, and mattpocock's `implement-spec` ("kick off more implementer
subagents … for maximum concurrency") is bounded because it is a skill
beneath a user instruction.

### The personal layer and the team layer

Both collections, independently, draw the same boundary:

> Skills, hooks, or configuration that only benefit a specific project, team,
> domain, or workflow do not belong in core. Publish these as a separate
> plugin. — superpowers, `CLAUDE.md`

> `CLAUDE.md`/`AGENTS.md`: these files are pushed to the context window of any
> agent working in this repo. They should be used incredibly sparingly,
> usually only for **navigation pointers** to other files. — mattpocock,
> `retro/SKILL.md`

This repository has already done the team half, and it is the shape both
collections recommend. Four tracked files, added in commit `12385dd`:

| File                           | Role                                                                     |
| ------------------------------ | ------------------------------------------------------------------------ |
| `CLAUDE.md`                    | The navigation pointer — an `## Agent skills` block                      |
| `docs/agents/issue-tracker.md` | Translates skill phrases into `gh` commands                              |
| `docs/agents/triage-labels.md` | Maps the toolkit's vocabulary onto this repo's labels                    |
| `docs/agents/domain.md`        | Says which domain documents to read, and what to do when they are absent |

The adapter files are the interesting part, because they are where an abstract
skill becomes a concrete instruction. `docs/agents/triage-labels.md` has a
table headed **"Label in mattpocock/skills" | "Label in our tracker"**.
`docs/agents/issue-tracker.md` says _"When a skill says 'publish to the issue
tracker' → Create a GitHub issue"_, and carries a **toggle**:

> **PRs as a request surface: no.** _(Set to `yes` if this repo treats
> external PRs as feature requests; `/triage` reads this flag.)_

That toggle is the whole answer to "how does a team make an assistant's
behaviour configurable": the flag lives in a tracked file, a skill reads it,
and changing it is a pull request like any other.

**The personal layer is the opposite.** `~/.claude/rules/*.md`,
`~/.claude/skills/choose-skill/`, and `~/.claude/commands/relaxed-sdd.md` are
untracked, unreviewed, and invisible to the team. `relaxed-sdd.md` is a
personal fork of a core skill — it reimplements superpowers' subagent-driven
development with convergence removed — and no reviewer in this repository can
see that it exists.

There is a live drift in that layer too. `rules/agents.md` names a roster of
nine agents "Located in `~/.claude/agents/`" — **that directory does not
exist on this machine**, so the roster it names cannot be invoked as written.
The same file also asserts "No user prompt needed" for four agent
invocations, which `rules/authorization.md` contradicts: _"The only
authorization is an actual user turn."_

## 5. What a team can actually make real

Pulling the two halves together, the material separates into three grades of
realness, and the doc should use them explicitly.

**Real, and enforced by the platform.** Anything the tool kind does through an
identity the platform knows — the actor and the step in
`docs/ai-assistance.md`. A GitHub App's review is in the timeline; a
`gh-aw` safe-output job is in the workflow history. These are enforceable
today, and `docs/ai-assistance.md` already covers them.

**Real, but enforced by a file the team reviews.** The repo layer:
`CLAUDE.md`, `docs/agents/*.md`, and the committed plans and specs. The
enforcement is that a human reads the diff. This is weaker than a ruleset and
stronger than a prompt, and it is the only grade the tool kind offers that a
team can hold each other to.

The mattpocock collection states the move from one grade to the other more
precisely than either toolkit's own README does. `/retro` — the skill that
looks back over a finished session — does not propose changes to the code; it
proposes changes to the agent's **environment**:

> it looks back over the session and suggests changes to the agent's
> **environment**, not the code: navigation pointers, automated checks, the
> coding standards `/code-review` enforces, steering files, tooling.
> **Mechanical mistakes become deterministic checks; judgement calls become
> coding standards.** The next build then starts from a better environment.

That is the materialization principle stated in one sentence: a lesson learned
by an assistant is worthless until it becomes a check that runs or a rule the
team reads — and until then it is a rule only the assistant remembers.

**Not real, and not enforceable by either.** The skill text. `MUST` in a
`SKILL.md` is a request to a model. It survives ordinary conditions and fails
under deadline pressure — which is the exact failure mode
`docs/collaboration.md`'s first principle is written against. A rule the team
wants to survive a deadline has to be a file the team reviews, a check that
runs, or a rule the platform refuses.

Three practical consequences follow, and they are the material for the revised
"tool" section:

1. **The tool kind's rule has to be written twice** — once as prompt text
   the model will read, and once as a file the team will review. The first is
   for the agent; the second is for the audit.
2. **The composition rule belongs in `CLAUDE.md`, not in a skill.** A skill
   cannot outrank another skill; a user instruction can. This is stated by
   superpowers' own precedence ladder and implied by mattpocock's `SCOPE.md`.
3. **A routing table is a reviewable artefact and must be reviewed like one.**
   The local `choose-skill` is a routing table that routes to a deleted skill,
   and nothing in the system noticed. `ask-matt` has the rule that would have
   caught it — _"update it so the map stays accurate"_ — and it is written in
   the right place for upstream, because upstream's router is in upstream's
   repository.

## 6. The register problem

`docs/sdlc.md` uses RFC 2119 and says so. Neither collection uses it: mattpocock
has zero `MUST`/`SHOULD`/`REQUIRED`/`SHALL` tokens in its entire prose, and
superpowers uses emphatic English where a modal appears only as an ordinary
word.

So there are three registers in play, and the doc should not blur them:

| Register                            | Who enforces it             | What "must" means                   |
| ----------------------------------- | --------------------------- | ----------------------------------- |
| RFC 2119 (`docs/sdlc.md`)           | The team, by review         | A rule, revisable in a pull request |
| Platform (`rulesets`, `CODEOWNERS`) | The platform                | A refusal                           |
| Skill text (`SKILL.md`)             | Nobody — the model is asked | A suggestion                        |

The trap is that the third is easy to quote in the first's voice. A line
quoted from a `SKILL.md` and presented in RFC 2119 form reads as a rule that
the team enforces. It is not. The doc's own honesty rule — _"everything else
is meant to be true as written"_ — applies to quotes too.

The fix is mechanical and cheap: **mark the register of every quotation.**
Anything lifted from a skill is marked as the toolkit's own words, in the
toolkit's own register, and it is attributed to the toolkit rather than to the
process.

## What the research does not settle

- **Whether the doc should describe one toolchain or both.** This note covers
  two collections because that is what the machine has. The doc's "stack"
  section names one stack; the "tool" section might reasonably cover the
  pattern rather than the products.
- **Whether the team wants the durable record in the repository or in the
  issue tracker.** The two toolkits disagree and neither is wrong; §3 lays out
  what each costs.
- **Whether the tool kind should be governed at all, or only constrained.** The
  research shows what can be enforced; it does not say how much should be.
- **What the toolkind's own `docs/agents/` layer should gain.** This
  repository's three adapter files cover the issue tracker, labels and domain
  vocabulary. They do not cover the toolkits themselves, and the drift in §4
  is a drift in exactly the file that would need to exist.
- **How much of the drift matters.** A routing table pointing at one archived
  skill is a small failure. The same failure in a file that says which
  reviewer to ask for, or which label applies, would be a silent one.

<!-- produced-by: hand-authored -->
