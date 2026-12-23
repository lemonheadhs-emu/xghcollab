# Security incident

What to do when a credential leaks, and — more importantly — in what order.

The instinct is to delete it first: delete the branch, close the pull request,
delete the commit, say it is handled. That order is wrong, and it is wrong in a
way that leaves the credential working. The removal is the tidiest part of the
response and the least important part. What matters is what you do to the
credential itself.

## The order

**Rotate. Then remove. Then record.**

| Step      | What it is                                                    | Why it comes here                   |
| --------- | ------------------------------------------------------------- | ----------------------------------- |
| 1. Rotate | Issue a new credential at the provider and revoke the old one | It is the only step that stops it   |
| 2. Remove | Take the old value out of the branch, the history, the logs   | Clean-up; safe to do slowly         |
| 3. Record | Note what leaked, where, when, and what you did               | The evidence for whoever comes next |

The order is not negotiable. From the moment the value reaches GitHub it is on
GitHub's servers, in the event stream, in the push-protection logs, and — if
push protection did not fire — in whatever clone the pusher had. **Assume it was
harvested.** A credential that has been removed from the repository but is still
valid at the provider is still a leak: the removal only tidies up what an
attacker already has.

Removing first is what leaves a working credential in somebody's hands with
nothing left to show that it was ever noticed.

## What "rotate" means

Rotation happens **at the provider**, not in the repository. GitHub can tell you
where a credential is; it cannot tell the provider to invalidate one. The order
at the provider matters too: issue the new credential first, then revoke the
old one. Revoking first leaves you with no working credential and an outage;
issuing first means both are briefly valid, which is the smaller window.

Then update whatever consumes it — here, that means the environment, not the
code.

**If the value looks like a test key, confirm that with the provider and treat
it as live until they say otherwise.** A string containing `TESTONLY` is a
claim, not a fact. Asking the provider is cheap; assuming is how a test key
that was once a production key stays live for a year.

## This repository has already had one

Not a hypothetical. The branch is **published**:

```
$ git ls-remote --heads origin | grep plant-secret
b17e7040a039a768d20666b3fe7eeea69f71b448	refs/heads/lab/08-plant-secret
```

Commit `b17e704` — "feat: plant the secret", 2026-12-22 — puts this on the
server, in `src/infra/config.ts`:

```ts
const LEGACY_API_KEY = 'sk_live_TESTONLY-12345678901234567890123';
```

And the platform let it through. Push protection is on — measured, not assumed:

```
$ bash curriculum/scripts/check-push-protection.sh lemonheadhs-emu/xghcollab
enabled
```

But the control did not fire, because push protection matches **patterns**, not
shapes. GitHub's partner pattern for a Stripe live secret key is `sk_live_`
followed by alphanumerics. The planted value has a **hyphen** in it — one
character away from matching, and therefore not a match. Measured against the
blob endpoint, the same endpoint the probe uses:

| Value offered                              | Answer                                      |
| ------------------------------------------ | ------------------------------------------- |
| `sk_live_TESTONLY-12345678901234567890123` | **accepted** — the blob was created         |
| `sk_live_TESTONLY<all digits no hyphen>`   | **rejected** — "Secret detected in content" |
| `sk_live_` + 32 hexadecimal characters     | **rejected**                                |
| `sk_live_` + 16 characters                 | **accepted**                                |

Two rules fall out of that table. A hyphen is not in the pattern, and length
matters: sixteen characters after the prefix is too short to be a Stripe key,
thirty-two is not.

So the lesson is not that push protection is broken. It is that push protection
is a **pattern matcher for the credentials the platform knows about**, and a
credential one character away from a known pattern is not a known pattern.

When the control does fire, the refusal says what it thinks it found, and
offers a replacement:

```json
{
  "message": "Repository rule violations found\n\nSecret detected in content\n\n",
  "metadata": {
    "secret_scanning": {
      "bypass_placeholders": [{ "token_type": "STRIPE_LIVE_API_SECRET_KEY" }]
    }
  }
}
```

`token_type` is the pattern that matched, and `bypass_placeholders` is GitHub
offering you a placeholder to use in its place.

## Where the guardrail lives

It is not in this repository's configuration, and looking for it there will
waste your time:

| Where you would look                    | What it says                                                                                                                                                                             |
| --------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| The repository's rulesets               | `main-protection` and `hotfix-track`; the rule types are `deletion`, `non_fast_forward`, `pull_request`, `required_status_checks`, `commit_message_pattern` — none of them about secrets |
| Branch protection on `main`             | one approving review, three required checks — nothing about secrets                                                                                                                      |
| `.security_and_analysis`                | reports `disabled` for every secret-scanning field                                                                                                                                       |
| `GET /orgs/{org}`                       | `security_and_analysis` is `null`                                                                                                                                                        |
| `GET /repos/…/secret-scanning/settings` | 404                                                                                                                                                                                      |
| `GET /orgs/…/secret-scanning/settings`  | 404                                                                                                                                                                                      |

Push protection is a **platform control in the write path**, not a rule you
can list, edit, or delete. It is on for every public repository, and there is
no switch that represents it.

It acts when content is ingested, not when a ref is updated — which is why the
refusal comes back from `POST /repos/{o}/{r}/git/blobs` rather than from the
push. "Repository rule violations" is GitHub's generic wording for anything
that refuses a write; it is not a reference to a ruleset.

What it matches is GitHub's **partner patterns** — a fixed list GitHub
maintains for a couple of hundred providers, which the repository owner cannot
extend.

Three reasons a credential gets through:

1. **It is not the pattern.** The hyphen, in the case above.
2. **It is not a format GitHub recognises.** GitHub's documentation notes that
   push protection covers only the token versions it is confident about.
   Providers change formats; GitHub follows behind.
3. **It is not new.** Push protection inspects the content being pushed. It
   does not rescan history that is already there — which is why `b17e704`
   still carries the value and nothing has raised an alert.

### The other guardrail, which is a different kind of thing

`main` already runs `gitleaks` in CI, from Lab 06. Same goal, opposite
position:

|          | GitHub push protection     | `gitleaks` in CI                                    |
| -------- | -------------------------- | --------------------------------------------------- |
| Runs     | in the server's write path | in your workflow, after the push                    |
| Effect   | refuses the write          | lets it land and fails the run                      |
| Scope    | the content being pushed   | the content of the commit or pull request           |
| Patterns | GitHub's partner list      | gitleaks' own rules, plus yours                     |
| Outcome  | nothing on the server      | the secret **is** on the server, and the run is red |

Neither is sufficient alone. Push protection cannot be extended with your own
patterns: custom patterns need GitHub Secret Protection or Advanced Security,
which this organization does not have.

### What a blocked push looks like

The push path reports it client-side, naming the pattern and the location:

```
remote: error: GH013: Repository rule violations found for refs/heads/<branch>.
remote: - GITHUB PUSH PROTECTION
remote: - Push cannot contain secrets
remote: —— Stripe Live API Secret Key ————————————————
remote: locations:
remote: - commit: 8728dbe67
remote: path: src/infra/config.ts:11
 ! [remote rejected] <branch> -> <branch> (push declined due to repository rule violations)
```

GitHub scans **every commit in the push, not the final file state**. Deleting
the secret in a new commit does not clear the block — you have to amend, so
that no commit in the push carries it. And because the branch was never
pushed, no force-push is required.

The error also prints an unblock URL. You open it **as the user who pushed**
and choose a reason: "it's used in tests", "it's a false positive", or "I'll
fix it later". The first two close the alert silently; the third leaves it open
and notifies administrators. Every bypass is recorded and reported to the
repository's administrators — a bypass is a decision, not an erasure.

## Find out how far it went

Before removing anything, you need the list of places it is. Some of the
obvious endpoints answer, and some of them lie. Measured on this repository:

| Question                         | Endpoint                                    | Answer here                   |
| -------------------------------- | ------------------------------------------- | ----------------------------- |
| Which branches carry it?         | `git ls-remote --heads origin`              | one branch, by commit SHA     |
| Is the server's copy the same?   | `GET /repos/{o}/{r}/contents/{p}?ref={b}`   | yes, byte for byte            |
| Which commits touched it?        | `git log --all -S'{value}'`                 | one commit, `b17e704`         |
| Which pull requests carried it?  | `gh pr list --head lab/08-plant-secret`     | none — pushed, never proposed |
| Which repositories in the org?   | `GET /orgs/{org}/secret-scanning/alerts`    | `200`, `[]`                   |
| Which alerts on this repository? | `GET /repos/{o}/{r}/secret-scanning/alerts` | **404**                       |
| What did the org audit log see?  | `GET /orgs/{org}/audit-log`                 | **404**                       |
| Is push protection on?           | `.security_and_analysis`                    | **`disabled`** — and it is on |

Three of those deserve a note.

**The repository's alerts endpoint answers 404** with "Secret scanning is
disabled on this repository." That is not a wording problem: secret scanning
itself — the half that _raises_ alerts — is off here, while push protection,
the half that _blocks_ pushes, is on. The two are separate controls and this
repository has one without the other. So a credential that does not match a
partner pattern lands in the repository and **nothing ever raises an alert
about it**. The organization endpoint answers `200` with `[]`, and that empty
list is not evidence of absence — it is the same thing as the 404, one level
up. (For contrast, the same request against `cli/cli` answers with a plain
"Not Found", a third and different answer.)

**The organization audit log answers 404** because the Free plan has none. On
GitHub Enterprise it exists, and it is the place that records the _refused_
pushes — the ones push protection turned away — which are otherwise not
visible from the API at all. A refused push is a good outcome, and it still
leaves a trace: the value was offered to the platform.

**`.security_and_analysis` is not a measurement.** It reports `disabled` for
`secret_scanning`, `secret_scanning_push_protection`,
`secret_scanning_non_provider_patterns` and `dependabot_security_updates` on a
repository where push protection is demonstrably refusing credentials. The
field describes a toggle, and there is no toggle here. Measure the control
instead — offer the server a fabricated credential and read the answer.
`curriculum/scripts/check-push-protection.sh` does exactly that, and it writes
nothing to the repository: a rejected blob is never stored, and an accepted one
is unreferenced and collected.

## Remove it from the history

A secret in a commit is in the commit. Three levels of removal, in increasing
order of disruption:

1. **Delete the branch.** For a branch that was never merged, this drops the
   ref. The branch view goes away and `git ls-remote` stops listing it. This is
   the cheapest option, and it is usually enough for a value that never reached
   a shipped branch.
2. **Rewrite the history.** `git filter-repo --replace-text` replaces the value
   in every commit of every branch. It rewrites SHAs, so every clone has to be
   replaced, every open pull request has to be reopened, and every fork has to
   be fixed by hand.
3. **Ask the provider to expire the credential.** Which is step one, not step
   three.

**Rotate first, always.** If the credential is dead, rewriting the history is
clean-up, and clean-up can wait for a quiet moment. If it is live and you cannot
rotate it, rewrite now, and accept the disruption.

What removal does not achieve, at either level:

- **The commit stays fetchable by SHA.** GitHub keeps unreachable objects and
  serves them to anyone who asks, for a long time. A SHA in a chat message or
  a screenshot is enough. This is why rotation is the step that matters.
- **Forks and clones are untouched.** A fork that exists keeps the commit; a
  clone that exists keeps the commit; a CI cache keeps the artifact.
- **The event stream keeps the push.** The fact that the value was pushed is
  recorded whether or not the branch survives.

## Say what happened

Write it down where the next person will look:

- what leaked, and where it was;
- when it leaked, and for how long it was valid;
- what you did, in order;
- what you changed so it cannot happen the same way twice.

The audit trail in Lab 12 is the machine-readable version of the same fact.
This document is the version a person reads at 3am.

## Stop it happening again

| Control             | What it stops                                                      | State here                               |
| ------------------- | ------------------------------------------------------------------ | ---------------------------------------- |
| Push protection     | a credential matching a known pattern from reaching the repository | on — measured                            |
| `gitleaks` in CI    | a credential in a commit the partner patterns missed               | in the branch, not on `main`             |
| `osv-scanner` in CI | a dependency with a known advisory                                 | in the branch, not on `main`             |
| A Semgrep rule      | a pattern neither of them covers                                   | in the branch, not on `main`             |
| Dependabot          | an outdated dependency sitting still                               | running; `minimist` 1.2.5 → 1.2.8 merged |

Note the honest part of that table: the three rows that say "in the branch, not
on `main`" are the rows that matter. Today a push to `main` is protected by the
pattern matcher and by nothing else — and the pattern matcher has just been
shown to miss a credential that was one character away from matching.

## The other kind of incident

Not every security problem is a credential, and the order above does not apply
to all of them. The CSV export in `src/application/exportReport.ts` had a
formula-injection flaw: a customer identifier beginning with `=` was written
into the export unescaped, and a spreadsheet that opened the file evaluated it.
There is no credential to rotate here, and the response is a different one — it
is the response the CI controls give you. The Semgrep rule and the scanner
steps are what turn "somebody noticed" into "every pull request is checked",
and the fix carries a test, because a fix without a test is half a fix.

## Known gaps

- **The planted credential is still on the server.**
  `refs/heads/lab/08-plant-secret` is published and carries
  `sk_live_TESTONLY-12345678901234567890123`. Nothing has been rotated,
  because the value is a test key and there is nothing to rotate; the branch
  has been left in place because it is the lab's demonstration material.
  Removing it is one `git push origin --delete lab/08-plant-secret` away, and
  that is a decision for the repository owner, not for this document.
- **The Lab 11 walkthrough's live demo will not reproduce as written.** It
  expects the branch to be unpushed and the push to be refused. The branch was
  pushed on 2026-12-22 and the push was accepted, because the value does not
  match a partner pattern. Pushing it again is a no-op, and pushing a commit
  that still carries the hyphenated value will be accepted again. To exercise
  the control for real, offer a value that matches: `sk_live_` followed by
  thirty-two alphanumerics, on a branch of its own. That one is refused.
- **A pattern-matching value is not a safe value.** Had the planted value been
  `sk_live_` plus thirty-two alphanumerics, the push would have been refused,
  and the lesson would have been "the platform stopped it" instead of "the
  platform did not recognise it". A credential one character from a known
  pattern is exactly the case the built-in patterns cannot see, and it is the
  case a rule you write yourself exists for.
- **The repository's alerts endpoint answers 404**, and the organization
  endpoint answers empty. Both are the same fact seen from two levels: the
  detective half of secret scanning is not reporting here. Until it is, "which
  repositories are affected" is answered from a list that cannot contain this
  one.
- **The organization audit log does not exist here** — 404, because the Free
  plan has none. The refused pushes are therefore not enumerable from the API,
  and the probe in `check-push-protection.sh` is the only way to observe the
  control without pushing anything.
- **`.security_and_analysis` cannot be used to check any of this.** It answers
  `disabled` for push protection on a repository where push protection is
  refusing credentials. Any check that reads it is reading a toggle, not a
  state.
- **The audit suppression outlived the advisory.** `pnpm-workspace.yaml` carries
  `auditConfig.ignoreCves: [CVE-2021-44906]` — the minimist
  prototype-pollution advisory — and `minimist` is now at 1.2.8, which is
  patched. The suppression is stale, and a stale suppression is a hole: it
  would hide a reintroduction of the same advisory. Take it out.
- **Nothing here checks this document.** The lab's verifier confirms that the
  file exists and carries a provenance footer. It cannot tell whether the order
  above is the one you actually follow when it matters.

## Command reference

```bash
# is push protection really on? (measures; writes nothing to the repository)
bash curriculum/scripts/check-push-protection.sh $REPO_SLUG

# what is in the organization's secret-scanning alerts
gh api orgs/$ORG/secret-scanning/alerts \
  --jq '.[] | "\(.repository.full_name) \(.secret_type) \(.state)"'

# does this repository's alerts endpoint answer?
gh api repos/$REPO_SLUG/secret-scanning/alerts --jq 'length'

# which branches carry the commit
git ls-remote --heads origin
git branch -r --contains <sha>

# every commit that touched the value, in every clone you have
git log --all --oneline -S'<value>'

# the server's copy of the file
gh api "repos/$REPO_SLUG/contents/src/infra/config.ts?ref=<branch>" \
  --jq '.content' | base64 -d

# the pull requests, if any, that carried it
gh pr list --state all --head <branch>

# remove the branch
git push origin --delete <branch>

# rewrite the value out of every commit (rotated first)
git filter-repo --replace-text <expressions-file>
```

<!-- produced-by: Lab 11 — supply-chain-security -->
