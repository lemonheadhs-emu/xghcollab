#!/usr/bin/env bash
# 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
# Reconstructs the audit trail from the public API.
# Usage: audit-trail.sh [--format text|json] [--since 90d] [--path src/domain/]
#                       [--attribution rules|none] [--deployments production|all]
#
# Sections: merged pull requests, reviews per pull request, commits that reached
# the default branch, deployments, deployment approvals, workflow runs, rulesets
# in force, rule bypass candidates, and per-rule attribution.
#
# A bypass is inferred from a merge that carries no approving review: there is
# no bypass-events endpoint on the Free plan, so the absence of an approving
# review is the signal an --admin merge leaves behind. Lab 12 extends this
# script with path filtering, per-rule attribution and the deployment
# approval trail.
#
# Three things this script has to work around, and each one is a property of
# the platform rather than of the code:
#
#   * The pull-request LIST endpoint returns merged_by: null for every merge.
#     The single-pull-request endpoint returns the real name. So the merger is
#     resolved one pull request at a time - see fetch_pr_details.
#
#   * The ruleset LIST endpoint returns neither rules nor conditions. Only the
#     single-ruleset endpoint has them. So every ruleset is fetched in detail
#     before it can be asked which rule it carries.
#
#   * A deployment does not record its approver. The approver lives on the
#     workflow run, and the run is only reachable through the deployment
#     status's log_url. See the deployment approvals section.
#
# Every section is read from the API. If a section cannot be read — no token,
# a missing scope, an unreachable repository — the failure is counted and the
# script exits non-zero, so a broken environment can never look like an empty
# audit trail.
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# PATH_FILTER, when set, keeps only the pull requests that touched a file
# under that path prefix. It is defaulted here, before the arguments are
# parsed, so that --path has something to set.
PATH_FILTER=""
# ATTRIBUTION turns per-rule attribution on or off. It is on by default: a
# bypass that names no rule is an answer to nobody's question.
ATTRIBUTION="rules"
# DEPLOYMENT_SCOPE selects which deployments get the approver lookup. The
# audit question is about production, and production is where the gate is.
DEPLOYMENT_SCOPE="production"
# JOBS is how many pull requests are fetched at once. Each pull request costs
# three API calls, so fetching them one at a time is the difference between
# an audit that takes a minute and one that takes five.
JOBS=8

# shellcheck source=./env.sh
source "${SCRIPT_DIR}/env.sh" || exit 1

FORMAT="text"
SINCE="90d"
while [ $# -gt 0 ]; do
  case "$1" in
    --path)
      [ $# -ge 2 ] || { echo "--path needs a value (a path prefix)" >&2; exit 2; }
      PATH_FILTER="$2"; shift 2 ;;
    --format)
      [ $# -ge 2 ] || { echo "--format needs a value (text or json)" >&2; exit 2; }
      FORMAT="$2"; shift 2 ;;
    --since)
      [ $# -ge 2 ] || { echo "--since needs a value (for example 90d)" >&2; exit 2; }
      SINCE="$2"; shift 2 ;;
    --attribution)
      [ $# -ge 2 ] || { echo "--attribution needs a value (rules or none)" >&2; exit 2; }
      ATTRIBUTION="$2"; shift 2 ;;
    --deployments)
      [ $# -ge 2 ] || { echo "--deployments needs a value (production or all)" >&2; exit 2; }
      DEPLOYMENT_SCOPE="$2"; shift 2 ;;
    *) echo "unknown argument: $1" >&2; exit 2 ;;
  esac
done

case "$FORMAT" in
  text|json) ;;
  *) echo "unknown --format: $FORMAT (use text or json)" >&2; exit 2 ;;
esac

case "$ATTRIBUTION" in
  rules|none) ;;
  *) echo "unknown --attribution: $ATTRIBUTION (use rules or none)" >&2; exit 2 ;;
esac

case "$DEPLOYMENT_SCOPE" in
  production|all) ;;
  *) echo "unknown --deployments: $DEPLOYMENT_SCOPE (use production or all)" >&2; exit 2 ;;
esac

# --since takes a window (90d, 12w, 6m) and becomes an ISO-8601 cutoff. The
# cutoff is passed to the API as `since=` on the endpoints that support it, and
# applied locally to the pull-request list, whose endpoint does not filter on
# `since` itself.
SINCE_DAYS=""
case "$SINCE" in
  *d) SINCE_DAYS="${SINCE%d}" ;;
  *w) SINCE_DAYS=$(( ${SINCE%w} * 7 )) ;;
  *m) SINCE_DAYS=$(( ${SINCE%m} * 30 )) ;;
esac
case "$SINCE_DAYS" in
  ''|*[!0-9]*)
    echo "unknown --since window: $SINCE (use 90d, 12w or 6m)" >&2
    exit 2 ;;
esac
SINCE_ISO="$(jq -nr --argjson days "$SINCE_DAYS" '(now - ($days * 86400)) | floor | todate')"

FAILED_SECTIONS=0
FAILED_NAMES=""

# api_pages <endpoint> — every page of a REST endpoint, wrapped in an outer
# JSON array. gh api --paginate --slurp is what makes one jq pass see all of
# the pages instead of only the first hundred.
api_pages() {
  gh api --paginate --slurp "$1" 2>/dev/null
}

# jq_lines <jq arguments...> — jq with CRLF line endings removed.
#
# The jq binary for Windows writes its output with CRLF endings, because
# stdout is in text mode there. A trailing \r that reaches a pull request
# number ends up inside an API URL, the request then asks for a resource that
# does not exist, and the section is reported as unreadable. Strip the CRs
# before the output is parsed line by line. On a platform whose jq writes LF
# this changes nothing.
jq_lines() {
  jq "$@" | tr -d '\r'
}

# api_retry <endpoint> [gh api flags...] — read an endpoint, retrying a few
# times. The per-pull-request reads run in parallel, so one dropped
# connection among dozens should not fail the whole audit - but a genuinely
# unreadable endpoint still fails, so the section stays fail-closed.
api_retry() {
  local endpoint="$1"; shift
  local attempt=1 out=""
  while [ "$attempt" -le 3 ]; do
    if out="$(gh api "$@" "$endpoint" 2>/dev/null)"; then
      printf '%s' "$out"
      return 0
    fi
    attempt=$((attempt + 1))
    sleep 1
  done
  return 1
}

# fetch <name> <endpoint> <variable> <jq-filter> [jq arguments...]
# Reads one section of the audit trail into <variable>. A read that fails is
# counted and leaves the variable empty, so the failure is visible in the
# output and in the exit status.
fetch() {
  local name="$1" endpoint="$2" variable="$3" filter="$4"
  shift 4
  local pages="" value=""
  if ! pages="$(api_pages "$endpoint")"; then
    printf 'audit-trail.sh: could not read %s (%s)\n' "$name" "$endpoint" >&2
    FAILED_SECTIONS=$((FAILED_SECTIONS + 1))
    FAILED_NAMES="${FAILED_NAMES} ${name}"
    printf -v "$variable" '%s' '[]'
    return 1
  fi
  if ! value="$(printf '%s' "$pages" | jq "$@" "$filter")"; then
    printf 'audit-trail.sh: could not parse %s (%s)\n' "$name" "$endpoint" >&2
    FAILED_SECTIONS=$((FAILED_SECTIONS + 1))
    FAILED_NAMES="${FAILED_NAMES} ${name}"
    printf -v "$variable" '%s' '[]'
    return 1
  fi
  printf -v "$variable" '%s' "$value"
  return 0
}

# The default branch is read once, from the API, and reused below.
if ! DEFAULT_BRANCH="$(gh api "repos/${REPO_SLUG}" --jq .default_branch 2>/dev/null)" || [ -z "$DEFAULT_BRANCH" ]; then
  printf 'audit-trail.sh: could not read the default branch of %s\n' "$REPO_SLUG" >&2
  exit 1
fi

# 1. Merged pull requests, within the window.
merged_prs='[]'
fetch "merged pull requests" \
  "repos/${REPO_SLUG}/pulls?state=closed&per_page=100&since=${SINCE_ISO}" merged_prs \
  '[.[][] | select(.merged_at != null) | select(.merged_at >= $since) | {number, title, author: .user.login, base: (.base.ref // "-"), head: (.head.ref // "-"), head_sha: (.head.sha // ""), merge_commit_sha: (.merge_commit_sha // ""), merged_at, merged_by: (.merged_by.login // "-")}]' \
  --arg since "$SINCE_ISO"

# 1b. The per-pull-request detail: the merger, the reviews, and the files.
#
# Three facts the LIST endpoint cannot give, so each one costs a call:
#
#   merged_by   the list endpoint returns null for every merge.
#   reviews     there is no bulk endpoint for the reviews of many pull
#               requests.
#   files       the files endpoint is per pull request, and it is what answers
#               "which pull requests touched src/domain/".
#
# So the calls are grouped per pull request and run in parallel. One child per
# pull request, one JSON object out, one file in - a file per child rather
# than a shared stream, because two children writing to the same pipe can
# interleave halfway through a line.
#
# The child is exported so that xargs can call it in a fresh shell.
#
# Three traps live in this block, and all three of them fail silently:
#
#   jq without -r prints a JSON-quoted string, so `.id` comes back as
#   "42" with the quotes still on it. Every value that is a string has to
#   be read with -r, and every value that is a JSON document has to be
#   read without it.
#
#   jq without -n reads stdin, so it produces NO output at all when stdin
#   is empty. An accumulation that pipes an empty variable into jq
#   therefore silently loses the record.
#
#   A value read with -r is clean, but jq's pretty-printed output ends its
#   lines with CRLF on Windows - which is why jq_lines exists, and why
#   --argjson is fed jq -c output rather than jq output.
_AT_REPO="$REPO_SLUG"
_AT_PATH_FILTER="$PATH_FILTER"
export _AT_REPO _AT_PATH_FILTER

fetch_pr_details() {
  local n="$1" body merged reviews files error=""
  if ! body="$(api_retry "repos/${_AT_REPO}/pulls/${n}")"; then
    printf '{"number":%s,"error":"pull request not readable","merged_by":"-","reviews":[],"files":[]}\n' "$n"
    return 1
  fi
  merged="$(printf '%s' "$body" | jq -r '.merged_by.login // "-"')"

  reviews=''
  if ! reviews="$(api_retry "repos/${_AT_REPO}/pulls/${n}/reviews?per_page=100" --paginate --slurp \
    | jq -c '[.[][] | {state, reviewer: .user.login, submitted_at}]' 2>/dev/null)"; then
    reviews=''
    error="reviews for #${n} not readable"
  fi
  [ -n "$reviews" ] || reviews='[]'

  files='[]'
  if [ -n "${_AT_PATH_FILTER}" ]; then
    files=''
    if ! files="$(api_retry "repos/${_AT_REPO}/pulls/${n}/files?per_page=100" --paginate --slurp \
      | jq -c '[.[][] | .filename]' 2>/dev/null)"; then
      files=''
      error="files for #${n} not readable"
    fi
    [ -n "$files" ] || files='[]'
  fi

  jq -c -n --argjson n "$n" --arg merged "$merged" --argjson reviews "$reviews" \
         --argjson files "$files" --arg error "$error" \
         '{number: $n, merged_by: $merged, reviews: $reviews, files: $files}
          + (if $error == "" then {} else {error: $error} end)'
}
export -f fetch_pr_details api_retry

pr_details='[]'
detail_errors=0
pr_numbers="$(printf '%s' "$merged_prs" | jq_lines -r '.[].number')"
if [ -n "$pr_numbers" ]; then
  detail_dir="$(mktemp -d 2>/dev/null || printf '%s' "${TMPDIR:-/tmp}/audit-trail.$$")"
  mkdir -p "$detail_dir" 2>/dev/null
  printf '%s\n' "$pr_numbers" \
    | xargs -P "$JOBS" -I{} bash -c 'fetch_pr_details "$1" > "$2"' _ {} "${detail_dir}/{}.json" 2>/dev/null
  raw_details="$(cat "${detail_dir}"/*.json 2>/dev/null)"
  rm -rf "$detail_dir" 2>/dev/null
  if [ -n "$raw_details" ]; then
    if ! pr_details="$(printf '%s' "$raw_details" | jq_lines -s '.')"; then
      pr_details='[]'
      printf 'audit-trail.sh: could not parse the per-pull-request detail\n' >&2
      FAILED_SECTIONS=$((FAILED_SECTIONS + 1))
      FAILED_NAMES="${FAILED_NAMES} pull-request-detail"
    fi
  fi
  detail_errors="$(printf '%s' "$pr_details" | jq_lines '[.[] | select(.error != null)] | length')"
  if [ "${detail_errors:-0}" -gt 0 ]; then
    printf 'audit-trail.sh: could not read %s pull request(s) in full: %s\n' \
      "$detail_errors" \
      "$(printf '%s' "$pr_details" | jq_lines -r '[.[] | select(.error != null) | "#\(.number) \(.error)"] | join("; ")')" >&2
    FAILED_SECTIONS=$((FAILED_SECTIONS + 1))
    FAILED_NAMES="${FAILED_NAMES} pull-request-detail(${detail_errors})"
  fi
fi

# 1c. Path filtering: keep only the pull requests that touched a file under
# the path prefix. The files came back with the detail pass, so this is a
# local filter - no further API calls.
if [ -n "$PATH_FILTER" ]; then
  kept_numbers='[]'
  for pr in $(printf '%s' "$merged_prs" | jq_lines -r '.[].number'); do
    pr_files="$(printf '%s' "$pr_details" | jq_lines --argjson n "$pr" \
      '[.[] | select(.number == $n) | .files[]]')"
    if printf '%s' "$pr_files" | jq_lines -e --arg p "$PATH_FILTER" 'any(.[]; startswith($p))' >/dev/null 2>&1; then
      kept_numbers="$(printf '%s' "$kept_numbers" | jq --argjson n "$pr" '. + [$n]')"
    fi
  done
  merged_prs="$(printf '%s' "$merged_prs" | jq --argjson nums "$kept_numbers" \
    '[.[] | select(.number as $n | $nums | index($n))]')"
  printf 'audit-trail.sh: %s pull request(s) touched %s\n' \
    "$(printf '%s' "$merged_prs" | jq 'length')" "$PATH_FILTER" >&2
fi

# 1d. The merger, resolved. The detail pass is the authority; the list
# endpoint's merged_by is null and is overwritten rather than trusted.
merged_prs="$(printf '%s' "$merged_prs" | jq --argjson details "$pr_details" \
  '[.[] | . as $pr
    | ($details | map(select(.number == $pr.number)) | .[0].merged_by // "-") as $merger
    | .merged_by = $merger]')"

# 2. The reviews of every merged pull request.
reviews="$(printf '%s' "$pr_details" | jq '[.[] | .reviews[] | . + {pull_request: .number}]' 2>/dev/null)"
# The reviews carry their own pull_request number only if the detail pass
# added it; rebuild it from the pull request each review belongs to.
reviews="$(printf '%s' "$pr_details" | jq '[.[] | .number as $n | .reviews[] | . + {pull_request: $n}]' 2>/dev/null)"
[ -n "$reviews" ] || reviews='[]'

# 3. Commits that reached the default branch.
commits='[]'
fetch "commits" \
  "repos/${REPO_SLUG}/commits?sha=${DEFAULT_BRANCH}&per_page=100&since=${SINCE_ISO}" commits \
  '[.[][] | {sha: .sha, date: .commit.author.date, message: (.commit.message | split("\n")[0])}]'

# 4. Deployments.
deployments='[]'
fetch "deployments" \
  "repos/${REPO_SLUG}/deployments?per_page=100&since=${SINCE_ISO}" deployments \
  '[.[][] | {id, environment, created_at, creator: (.creator.login // "-"), ref, sha, task}]'

# 5. Deployment approvals: who unblocked each deployment.
#
# A deployment object does not record its approver. Its status list does not
# either. The run does - and the run is reachable only through the status's
# log_url, which carries the run id. So the chain is:
#
#   deployment.id -> deployments/{id}/statuses[].log_url -> run id
#                  -> actions/runs/{run_id}/approvals -> who said yes
#
# The approvals are empty for a run that was never gated, and the endpoint
# answers 404 for a run that has been deleted. Both are reported as such
# rather than as an empty approver list, because "nobody approved" and "the
# record is gone" are different findings.
deployment_approvals='[]'
scoped_deployments="$(printf '%s' "$deployments" | jq \
  --arg scope "$DEPLOYMENT_SCOPE" \
  'if $scope == "all" then . else [.[] | select(.environment == "production")] end')"
if [ "$(printf '%s' "$scoped_deployments" | jq 'length')" -gt 0 ]; then
  approval_rows='[]'
  # One deployment per line, compact, read with read -r. Base64 would be
  # tidier to move around, but Git Bash's base64 wraps at 76 columns and a
  # wrapped line does not decode - which silently loses every record after
  # the first one.
  while IFS= read -r decoded; do
    [ -n "$decoded" ] || continue
    dep_id="$(printf '%s' "$decoded" | jq -r '.id')"
    dep_env="$(printf '%s' "$decoded" | jq -r '.environment')"
    dep_sha="$(printf '%s' "$decoded" | jq -r '.sha')"
    dep_ref="$(printf '%s' "$decoded" | jq -r '.ref')"

    run_url=""
    statuses="$(gh api "repos/${REPO_SLUG}/deployments/${dep_id}/statuses" 2>/dev/null)"
    if [ -n "$statuses" ]; then
      run_url="$(printf '%s' "$statuses" | jq -r '[.[].log_url] | map(select(. != null)) | .[0] // ""')"
    fi
    run_id="$(printf '%s' "$run_url" | grep -oE 'runs/[0-9]+' | head -1 | cut -d/ -f2)"

    approvers='[]'
    note=""
    if [ -z "$run_id" ]; then
      note="no workflow run is linked to this deployment"
    else
      approvals="$(gh api "repos/${REPO_SLUG}/actions/runs/${run_id}/approvals" 2>/dev/null)"
      if [ -z "$approvals" ]; then
        note="the run's approvals could not be read"
      else
        approvers="$(printf '%s' "$approvals" | jq '[.[] | {reviewer: .user.login, state: (.state // "-")}]')"
        if [ "$(printf '%s' "$approvers" | jq 'length')" -eq 0 ]; then
          note="the run was not gated by a reviewer"
        fi
      fi
    fi

    approval_rows="$(printf '%s' "$approval_rows" | jq \
      --argjson id "$dep_id" --arg env "$dep_env" --arg sha "$dep_sha" --arg ref "$dep_ref" \
      --arg run "$run_id" --argjson approvers "$approvers" --arg note "$note" \
      '. + [{deployment_id: $id, environment: $env, sha: $sha, ref: $ref,
             run_id: (if $run == "" then null else $run end),
             approvals: $approvers, note: (if $note == "" then null else $note end)}]')"
  done < <(printf '%s' "$scoped_deployments" | jq_lines -c '.[]')
  deployment_approvals="$approval_rows"
fi

# 6. Workflow runs.
workflow_runs='[]'
fetch "workflow runs" \
  "repos/${REPO_SLUG}/actions/runs?per_page=100" workflow_runs \
  '[.[] | .workflow_runs[] | {name, status, conclusion, head_branch, created_at}]'

# 7. Rulesets in force. The LIST endpoint returns neither the rules nor the
# conditions - only the single-ruleset endpoint has them - so each ruleset is
# read in detail before it can be asked what it requires.
rulesets='[]'
fetch "rulesets" \
  "repos/${REPO_SLUG}/rulesets?per_page=100" rulesets \
  '[.[][] | {id, name, target, enforcement}]'

ruleset_details='[]'
for rs_id in $(printf '%s' "$rulesets" | jq_lines -r '.[].id'); do
  detail="$(gh api "repos/${REPO_SLUG}/rulesets/${rs_id}" 2>/dev/null)"
  if [ -z "$detail" ]; then
    printf 'audit-trail.sh: could not read the ruleset #%s in detail\n' "$rs_id" >&2
    FAILED_SECTIONS=$((FAILED_SECTIONS + 1))
    FAILED_NAMES="${FAILED_NAMES} ruleset-detail(${rs_id})"
    continue
  fi
  parsed="$(printf '%s' "$detail" | jq -c '{
      id, name, enforcement,
      include: ([.conditions.ref_name.include[]?] | .),
      bypass_actors: ([.bypass_actors[]? | {actor_type, actor_id, bypass_mode}]),
      rules: ([.rules[]? | {type, parameters: (.parameters // {})}])
    }')"
  ruleset_details="$(printf '%s' "$ruleset_details" | jq --argjson d "$parsed" '. + [$d]')"
done

# 8. Rule bypass candidates: merges that carry no approving review.
bypasses="$(printf '%s' "$merged_prs" | jq --argjson reviews "$reviews" \
  '[.[] | . as $pr | {number: $pr.number, title: $pr.title, base: $pr.base, merged_at: $pr.merged_at, merged_by: $pr.merged_by, approving_reviews: ([$reviews[] | select(.pull_request == $pr.number and .state == "APPROVED")] | length)} | select(.approving_reviews == 0)]')"

# 9. Per-rule attribution: which rule, of which ruleset, did the merge skip?
#
# "A rule was bypassed" is not an answer. "The pull_request rule of
# main-protection was skipped, because it requires one approving review and
# the merge carries none" is.
#
# Three rules can be skipped by a merge, and each is checked against what
# actually happened:
#
#   pull_request           the observed approving reviews against the count
#                          the ruleset requires.
#   required_status_checks the contexts the ruleset names, against the check
#                          runs on the pull request's HEAD commit. The head
#                          commit, not the merge commit: the gated checks run
#                          on the pull request, and a merge commit carries a
#                          different set.
#   commit_message_pattern the merge commit's subject against the pattern.
#
# Every other rule - deletion, non_fast_forward - cannot be skipped by a
# merge, and is reported as such rather than silently dropped.
attribution='[]'
if [ "$ATTRIBUTION" = "rules" ] && [ "$(printf '%s' "$bypasses" | jq 'length')" -gt 0 ]; then
  # The observed facts that are not already in hand.
  bypass_facts='[]'
  for pr in $(printf '%s' "$bypasses" | jq_lines -r '.[].number'); do
    pr_base="$(printf '%s' "$merged_prs" | jq_lines -r --argjson n "$pr" '.[] | select(.number == $n) | .base')"
    pr_head_sha="$(printf '%s' "$merged_prs" | jq_lines -r --argjson n "$pr" '.[] | select(.number == $n) | .head_sha')"
    pr_merge_sha="$(printf '%s' "$merged_prs" | jq_lines -r --argjson n "$pr" '.[] | select(.number == $n) | .merge_commit_sha')"
    pr_approvals="$(printf '%s' "$bypasses" | jq_lines -r --argjson n "$pr" '.[] | select(.number == $n) | .approving_reviews')"

    contexts='[]'
    if [ -n "$pr_head_sha" ]; then
      # The check runs and the older status API are two different sources of
      # context names. They are combined as JSON, not as text: concatenating
      # two JSON arrays produces something that is not JSON at all.
      ctx='[]'
      stx='[]'
      ctx="$(gh api "repos/${REPO_SLUG}/commits/${pr_head_sha}/check-runs" 2>/dev/null \
        | jq -c '[.check_runs[]? | .name]' 2>/dev/null)" || ctx='[]'
      stx="$(gh api "repos/${REPO_SLUG}/commits/${pr_head_sha}/status" 2>/dev/null \
        | jq -c '[.statuses[]? | .context]' 2>/dev/null)" || stx='[]'
      [ -n "$ctx" ] || ctx='[]'
      [ -n "$stx" ] || stx='[]'
      contexts="$(jq -nc --argjson a "$ctx" --argjson b "$stx" '($a + $b) | unique' 2>/dev/null)" || contexts='[]'
      [ -n "$contexts" ] || contexts='[]'
    fi

    subject=""
    if [ -n "$pr_merge_sha" ]; then
      subject="$(printf '%s' "$commits" | jq_lines -r --arg s "$pr_merge_sha" \
        '.[] | select(.sha == $s) | .message' | head -1)"
    fi
    if [ -z "$subject" ] && [ -n "$pr_merge_sha" ]; then
      subject="$(gh api "repos/${REPO_SLUG}/commits/${pr_merge_sha}" 2>/dev/null \
        | jq -r '.commit.message | split("\n")[0]' 2>/dev/null)"
    fi

    bypass_facts="$(printf '%s' "$bypass_facts" | jq \
      --argjson n "$pr" --arg base "$pr_base" --arg head_sha "$pr_head_sha" \
      --arg merge_sha "$pr_merge_sha" --arg subject "$subject" \
      --argjson approvals "$pr_approvals" --argjson contexts "$contexts" \
      '. + [{number: $n, base: $base, head_sha: $head_sha, merge_sha: $merge_sha,
             merge_subject: $subject, approving_reviews: $approvals,
             check_contexts: $contexts}]')"
  done

  attribution="$(jq -n \
    --arg default "$DEFAULT_BRANCH" \
    --argjson prs "$bypass_facts" \
    --argjson rulesets "$ruleset_details" '
    def ref_matches($pattern; $ref; $default):
      if $pattern == "~DEFAULT_BRANCH" then $ref == $default
      elif ($pattern | startswith("refs/heads/")) then
        ($pattern | ltrimstr("refs/heads/")) as $p
        | if ($p | endswith("/**")) then ($ref | startswith($p[0:-2])) else $ref == $p end
      elif ($pattern | endswith("/**")) then ($ref | startswith($pattern[0:-2]))
      else $ref == $pattern end;
    def verdict($rs; $rule; $pr):
      if $rule.type == "pull_request" then
        ($rule.parameters.required_approving_review_count // 0) as $need
        | if ($pr.approving_reviews < $need) then
            {ruleset: $rs.name, rule: $rule.type, status: "skipped",
             evidence: "requires \($need) approving review(s); the merge carries \($pr.approving_reviews)"}
          else
            {ruleset: $rs.name, rule: $rule.type, status: "satisfied",
             evidence: "\($pr.approving_reviews) approving review(s) against \($need) required"}
          end
      elif $rule.type == "required_status_checks" then
        ([$rule.parameters.required_status_checks[]?.context]) as $need
        | ($need - $pr.check_contexts) as $missing
        | if ($missing | length) > 0 then
            {ruleset: $rs.name, rule: $rule.type, status: "skipped",
             evidence: "missing context(s): \($missing | join(", "))"}
          else
            {ruleset: $rs.name, rule: $rule.type, status: "satisfied",
             evidence: "all of \($need | join(", ")) present"}
          end
      elif $rule.type == "commit_message_pattern" then
        ($rule.parameters.pattern // "") as $pattern
        | if $pattern == "" then
            {ruleset: $rs.name, rule: $rule.type, status: "not evaluated", evidence: "no pattern"}
          elif ($pr.merge_subject | test($pattern)) then
            {ruleset: $rs.name, rule: $rule.type, status: "satisfied",
             evidence: "the merge subject matches \($rule.parameters.name // "the pattern")"}
          else
            {ruleset: $rs.name, rule: $rule.type, status: "skipped",
             evidence: "the merge subject does not match \($rule.parameters.name // "the pattern")"}
          end
      else
        {ruleset: $rs.name, rule: $rule.type, status: "not skippable by a merge",
         evidence: "a merge cannot skip this rule"}
      end;
    [ $prs[] | . as $pr
      | {number: $pr.number, base: $pr.base,
         rulesets: [ $rulesets[] | . as $rs
           | ( [$rs.include[] | select(ref_matches(.; $pr.base; $default))] ) as $hit
           | if ($hit | length) == 0 then empty
             else $rs.rules[] | verdict($rs; .; $pr)
             end ] } ]')"
fi

if [ "$FORMAT" = "text" ]; then
  echo "=== Merged pull requests ==="
  printf '%-6s %-52s %-16s %-22s %s\n' "PR" "TITLE" "AUTHOR" "MERGED AT" "MERGED BY"
  if [ "$(printf '%s' "$merged_prs" | jq 'length')" -eq 0 ]; then
    echo "(none in the last ${SINCE})"
  else
    printf '%s' "$merged_prs" | jq_lines -r '.[] | [.number, .title, .author, .merged_at, .merged_by] | @tsv' \
      | while IFS=$'\t' read -r num title author merged merged_by; do
          printf '%-6s %-52s %-16s %-22s %s\n' "$num" "${title:0:52}" "$author" "$merged" "$merged_by"
        done
  fi

  echo
  echo "=== Reviews per pull request ==="
  if [ "$(printf '%s' "$reviews" | jq 'length')" -eq 0 ]; then
    echo "(none in the last ${SINCE})"
  else
    printf '%s' "$reviews" | jq_lines -r 'group_by(.pull_request)[] | "PR #\(.[0].pull_request): " + (map("\(.state) by \(.reviewer) at \(.submitted_at)") | join("; "))'
  fi

  echo
  echo "=== Commits that reached ${DEFAULT_BRANCH} ==="
  if [ "$(printf '%s' "$commits" | jq 'length')" -eq 0 ]; then
    echo "(none in the last ${SINCE})"
  else
    printf '%s' "$commits" | jq_lines -r '.[] | [.sha, .date, .message] | @tsv' \
      | while IFS=$'\t' read -r sha date msg; do
          printf '%-9s %-22s %s\n' "${sha:0:8}" "$date" "$msg"
        done
  fi

  echo
  echo "=== Deployments ==="
  if [ "$(printf '%s' "$deployments" | jq 'length')" -eq 0 ]; then
    echo "(none in the last ${SINCE})"
  else
    printf '%s' "$deployments" | jq_lines -r '.[] | [.environment, .created_at, .creator] | @tsv' \
      | while IFS=$'\t' read -r env created creator; do
          printf '%-14s %-22s %s\n' "$env" "$created" "$creator"
        done
  fi

  echo
  echo "=== Deployment approvals ==="
  echo "(who unblocked the deployment - the approver lives on the workflow run)"
  if [ "$(printf '%s' "$deployment_approvals" | jq 'length')" -eq 0 ]; then
    echo "(none in the last ${SINCE})"
  else
    printf '%s' "$deployment_approvals" | jq_lines -r '.[] |
      "deployment \(.deployment_id)  \(.environment)  sha=\(.sha[0:8])  run=\(.run_id // "-")\n" +
      (if (.approvals | length) == 0 then "  (no approval recorded: \(.note // "unknown"))\n"
       else ( .approvals | map("  \(.state) by \(.reviewer)") | join("\n") ) + "\n" end)'
  fi

  echo
  echo "=== Workflow runs ==="
  if [ "$(printf '%s' "$workflow_runs" | jq 'length')" -eq 0 ]; then
    echo "(none in the last ${SINCE})"
  else
    printf '%s' "$workflow_runs" | jq_lines -r '.[] | [.name, (.conclusion // .status), .head_branch, .created_at] | @tsv' \
      | while IFS=$'\t' read -r name concl branch created; do
          printf '%-16s %-12s %-22s %s\n' "$name" "$concl" "$branch" "$created"
        done
  fi

  echo
  echo "=== Rulesets in force ==="
  if [ "$(printf '%s' "$rulesets" | jq 'length')" -eq 0 ]; then
    echo "(none)"
  else
    printf '%s' "$ruleset_details" | jq_lines -r '.[] |
      [.name, .enforcement, (.include | join(", ")),
       ([.rules[] | .type] | join(", ")),
       ([.bypass_actors[]? | "\(.actor_type):\(.bypass_mode)"] | join(", "))] | @tsv' \
      | while IFS=$'\t' read -r name enforce refs rule_types bypass; do
          printf '%-24s %-10s %-28s %s\n' "$name" "$enforce" "$refs" "$rule_types"
          printf '%-24s %-10s %-28s bypass: %s\n' "" "" "" "${bypass:-none}"
        done
  fi

  echo
  echo "=== Rule bypass candidates ==="
  echo "(a merge with no approving review — the signal an --admin merge leaves behind)"
  if [ "$(printf '%s' "$bypasses" | jq 'length')" -eq 0 ]; then
    echo "(none in the last ${SINCE})"
  else
    printf '%s' "$bypasses" | jq_lines -r '.[] | [.number, .title, .merged_at, .merged_by, (.approving_reviews | tostring)] | @tsv' \
      | while IFS=$'\t' read -r num title merged merged_by approvals; do
          printf '%-6s %-52s %-22s %-16s %s approving review(s)\n' "$num" "${title:0:52}" "$merged" "$merged_by" "$approvals"
        done
  fi

  echo
  echo "=== Bypassed rules ==="
  echo "(which rule of which ruleset the merge skipped - not merely that one was)"
  if [ "$(printf '%s' "$attribution" | jq 'length')" -eq 0 ]; then
    echo "(nothing to attribute)"
  else
    printf '%s' "$attribution" | jq_lines -r '.[] |
      "PR #\(.number)  (base: \(.base))\n" +
      ( if (.rulesets | length) == 0 then "  no ruleset governs this base ref\n"
        else ( .rulesets | map("  \(.status)  \(.ruleset) -> \(.rule): \(.evidence)") | join("\n") ) + "\n" end )'
  fi
fi

if [ "$FORMAT" = "json" ]; then
  # One JSON document, one key per section. The sections are streamed in and
  # merged, so no section has to fit in a command-line argument.
  {
    jq -n --arg since "$SINCE_ISO" --arg default_branch "$DEFAULT_BRANCH" \
      '{since: $since, default_branch: $default_branch}'
    printf '%s' "$merged_prs"    | jq -c '{merged_pull_requests: .}'
    printf '%s' "$reviews"       | jq -c '{reviews: .}'
    printf '%s' "$commits"       | jq -c '{commits: .}'
    printf '%s' "$deployments"   | jq -c '{deployments: .}'
    printf '%s' "$deployment_approvals" | jq -c '{deployment_approvals: .}'
    printf '%s' "$workflow_runs" | jq -c '{workflow_runs: .}'
    printf '%s' "$rulesets"      | jq -c '{rulesets: .}'
    printf '%s' "$ruleset_details" | jq -c '{ruleset_details: .}'
    printf '%s' "$bypasses"      | jq -c '{bypass_candidates: .}'
    printf '%s' "$attribution"   | jq -c '{bypassed_rules: .}'
    jq -n --argjson count "$FAILED_SECTIONS" --arg names "$FAILED_NAMES" \
      '{failed_sections: $count, failed_section_names: $names}'
  } | jq -s 'add'
fi

if [ "$FAILED_SECTIONS" -gt 0 ]; then
  printf 'audit-trail.sh: %d section(s) could not be read:%s\n' "$FAILED_SECTIONS" "$FAILED_NAMES" >&2
  exit 1
fi
