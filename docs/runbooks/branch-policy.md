# Branch policy

Why you cannot push to `main`, what the repository says when you try, and how
to get an exception if you genuinely need one.

This document describes the policy **as enforced**, not as intended. Every rule
below is a platform rule: the repository refuses the operation itself, rather
than leaving a reviewer to notice it afterwards. The source of truth is
`.github/rulesets/` — and the state that is actually live is whatever
`gh api` returns, which is worth checking before you trust a stale copy of
this page.

## What is enforced

Two rulesets and one set of classic branch protection settings. The rulesets
are `active`. The branch protection adds a push restriction, because rulesets
cannot express one.

### `main-protection` — targets the default branch

Condition: `~DEFAULT_BRANCH`, which resolves to `main` and nothing else.

| Rule                     | What it enforces                                                                                           |
| ------------------------ | ---------------------------------------------------------------------------------------------------------- |
| `pull_request`           | Every change to `main` arrives through a pull request with at least one approving review.                  |
|                          | A new push dismisses the standing approvals, and the approval has to be the **last** one before the merge. |
|                          | Every review thread must be resolved before the merge.                                                     |
| `required_status_checks` | The `verify` and `pr-title` checks must pass. They need not be up to date with the branch tip.             |
| `commit_message_pattern` | The commit subject must be a conventional commit (the pattern is below).                                   |
| `non_fast_forward`       | `main` is append-only. Force pushes are refused.                                                           |
| `deletion`               | `main` cannot be deleted.                                                                                  |

Merge methods allowed: **merge**, **squash**, **rebase**.

The commit message pattern, named `conventional-commits`:

```
^(feat|fix|refs|docs|test|chore|perf|ci)(\(.+\))?: .{1,72}$
```

A scope in parentheses is optional. The subject after the colon must be 1–72
characters.

### `hotfix-track` — targets `hotfix/**`

Condition: `refs/heads/hotfix/**`.

| Rule               | What it enforces                                                          |
| ------------------ | ------------------------------------------------------------------------- |
| `non_fast_forward` | Hotfix branches are append-only too. No force pushes, no amended history. |

**This ruleset does not relax `main`.** A ruleset that targets `hotfix/**`
governs pushes to hotfix branches. It does not touch the rules on `main`.
Rulesets have no priority and no override: every applicable rule applies, and
the **most restrictive** one wins. A looser ruleset can never relax a stricter
one, so a hotfix branch gets no easier to merge than `main` does.

### Branch protection on `main`

| Setting                       | Value           | What it does                                        |
| ----------------------------- | --------------- | --------------------------------------------------- |
| Push restrictions             | `team-platform` | Only members of `team-platform` may push to `main`. |
| `enforce_admins`              | `false`         | Admins are not bound by this protection.            |
| Allow force pushes            | disabled        | `main` cannot be force-pushed.                      |
| Allow deletions               | disabled        | `main` cannot be deleted.                           |
| Required pull request reviews | none            | The ruleset requires the review, not this.          |
| Required status checks        | none            | The ruleset requires the checks, not this.          |

### The two mechanisms do different jobs

This is the part that is easy to get wrong.

**The ruleset binds everyone, including administrators.** `gh pr merge
--admin` does not bypass a ruleset. There is no admin override on a ruleset;
the only exemptions are the actors named in its `bypass_actors` list, and that
list is where exceptions live.

**Classic branch protection binds only what it is told to.** With
`enforce_admins` off, an administrator is not subject to it — so the push
restriction above does not constrain the repository's own admin. That is
precisely why the ruleset carries the load for `main`.

Read the error to tell which mechanism refused you: a ruleset refusal names
the rule, a branch protection refusal names the protection.

## Why these rules exist

The scenario that prompted them was a senior engineer pushing straight to
`main` and breaking the build. "Don't push to `main`" was a convention, and
conventions lose to deadlines.

Each rule exists because something specific went wrong, or would:

- **`pull_request`** — a change nobody looked at is a change nobody owns. The
  review requirement is the gate; the rest of the rules make sure the gate
  cannot be walked around by pushing again after the fact.
- **`required_status_checks`** — a merge that has not been built is a merge
  that breaks `main`. `verify` runs the real build and the tests; `pr-title`
  keeps the pull request's own title in the house style.
- **`commit_message_pattern`** — the commit message is the only place the
  reason for a change survives. A machine-readable subject means the history
  can be read later, by a person and by a tool.
- **`non_fast_forward`** — rewriting published history destroys the record
  that everything else depends on. Once a commit is on `main`, it stays.
- **`deletion`** — a deleted `main` is an outage with no undo.
- **The `hotfix/**` ruleset** — a hotfix branch is exactly where rewriting
  history is tempting: amend the fix, rebase it, squash it into one commit.
  Making hotfix branches append-only closes that door without slowing the
  hotfix down in any other way.

Rulesets rather than only classic branch protection, because a rule that
lives in a JSON file in the repository is reviewable in a diff, versioned,
and applied identically everywhere. Classic protection offers one rule set
per branch; rulesets offer pattern matching with `fnmatch`, several rulesets
applying to one branch at once, rules about commit metadata, and tiering
enforcement on and off without deleting the ruleset.

## Who may bypass the gate

| Actor                     | Type | Scope                              | Mode           |
| ------------------------- | ---- | ---------------------------------- | -------------- |
| `team-core` (id 21202581) | Team | merges through a pull request only | `pull_request` |

`team-core` currently has `lemonheadhs` and `lemonheadhs-mate` in it. A member
of that team may merge a pull request into `main` **without** the required
approval, but only in the shape of a merge that GitHub records — never by
pushing to `main` directly.

Two properties of that mode matter:

- `pull_request` scope means the bypass applies to merges, not to raw pushes.
  The "only `team-platform` may push" restriction still holds for everyone
  else.
- Every bypass is **recorded**. It appears in the pull request's timeline and
  in the repository's audit trail. A bypass that nobody can see is not a
  bypass, it is an incident.

A bypass list names a **role**, not a person, so it covers whoever holds that
role today. `team-core` includes `lemonheadhs`, who is also this repository's
administrator — which means the administrator can currently bypass the
approval requirement. That is a known gap, and it is written up below.

## How to request an exception

The rules are not adjustable by the person who needs them adjusted. That is
the point of the gate.

1. **Say what you are trying to do** — open an issue that states the change,
   the branch, and the rule that is in the way.
2. **Say which rule** — name the ruleset and the rule type (`pull_request`,
   `required_status_checks`, `commit_message_pattern`, `non_fast_forward`).
   Every refusal names its rule, so this is a copy-paste.
3. **Say why the exception is safe** — what evidence replaces the rule you
   are asking to skip. A green build you already ran. A revert of a bad
   commit. A change that has been reviewed elsewhere.
4. **The decision is made by whoever administers the repository**, and it is
   applied by adding an actor to the ruleset's `bypass_actors` list — not by
   relaxing the rule for everyone. A named, temporary, recorded exemption
   beats a rule nobody has to satisfy.
5. **The bypass leaves a trace.** If it was granted for a hotfix, say so in
   the pull request before merging, with the reason.

The exception path exists for incidents, not for deadlines. If the rule is
wrong often enough to need a bypass, the rule is what should change.

## When the repository refuses you

The errors are specific. Read them.

| The refusal                                            | Which rule                          | What to do                                                           |
| ------------------------------------------------------ | ----------------------------------- | -------------------------------------------------------------------- |
| Changes must be made through a pull request            | `pull_request`                      | Open a pull request. Do not reach for `--admin`; it will not work.   |
| `GH013: ... Cannot force-push to this branch`          | `non_fast_forward`                  | Rebase or merge `main` forward locally and push normally.            |
| Commit message does not match the pattern              | `commit_message_pattern`            | Rewrite the subject as `type: subject`, lowercase, no trailing stop. |
| `Expected — waiting for status to be reported`         | `required_status_checks`            | Wait for `verify` and `pr-title` to run.                             |
| `1 of 1 required approving review is missing`          | `pull_request`                      | Get one approval. A push after the approval dismisses it.            |
| `Changes must be resolved before merging`              | `required_review_thread_resolution` | Answer every review thread, then resolve it.                         |
| The push is refused and you are not in `team-platform` | branch protection push restriction  | You are not allowed to push to `main`. Open a pull request.          |

To see which rules actually applied to a branch:

```bash
gh api "repos/<owner>/<repo>/rules/branches/<branch>" --jq '.[].type'
```

To see who can bypass the ruleset that is live right now:

```bash
gh api "repos/<owner>/<repo>/rulesets/<ruleset-id>" --jq '.current_user_can_bypass'
```

It answers for **you**, and it is the quickest way to check that a bypass you
just granted does not include you by accident.

## Known gaps

- **The commit pattern is a copy, not a link.** The ruleset's
  `commit_message_pattern` restates the rule that `commitlint.config.js`
  expresses. The two are not the same rule, and they already differ:
  `commitlint` rejects a subject in sentence case, a subject ending in a full
  stop, and a header longer than 100 characters. The ruleset checks none of
  those — it only caps the subject at 72 characters. So a message can pass
  the platform and fail CI, or the reverse. Changing `type-enum` in
  `commitlint.config.js` does not change the ruleset, and the reverse is also
  true. Whoever changes one has to change the other, in the same pull
  request.
- **`commitlint` does not run in CI yet.** Until it does, the ruleset is the
  only thing enforcing the convention, and the checks above only catch the
  subset of it the regex covers.
- **`require_code_owner_review` is off**, so the ruleset asks for a review
  but not for a review from an owner. There is no CODEOWNERS file yet, so
  there is nobody to ask.
- **Admins are not bound by the branch protection.** With `enforce_admins` off,
  the push restriction does not reach the repository's admin. The ruleset does
  reach them, which is the only reason `main` is actually protected against
  the person most likely to break it.
- **The bypass list includes the repository's administrator.** `team-core`
  contains `lemonheadhs`, so the org owner can merge a pull request into
  `main` without the required approval. The bypass is still scoped to merges
  and still recorded, but a gate that the person it constrains can walk
  around is not a gate. Naming the one teammate who needs the bypass, rather
  than the team they happen to sit in, is what turns it into a control.
- **Merged branches are not deleted.** `delete_branch_on_merge` is off, so
  branches accumulate. `main` itself cannot be deleted; feature branches can.
- **The policy is per repository.** Org-wide rulesets are a Team and
  Enterprise feature, so a repository that is created tomorrow starts
  unprotected until the rulesets are applied to it. `curriculum/scripts/apply-rulesets.sh`
  is the script that automates this, and it only helps if somebody runs it.

<!-- produced-by: Lab 05 — branch-rules -->
