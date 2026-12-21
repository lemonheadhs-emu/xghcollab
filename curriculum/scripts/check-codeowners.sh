#!/usr/bin/env bash
# 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
#
# check-codeowners.sh — fail unless an approving review came from a code
# owner who is not the pull request author.
#
# The native code-owner rule is about PATHS: it asks the owning team for a
# review. It does not care whether the person who approved is the person who
# wrote the change. A team member approving their own team's code satisfies
# the platform rule and satisfies nothing else, so this check is written on
# top of it.
#
# Reads: GITHUB_REPOSITORY, PR_NUMBER, PR_AUTHOR, GITHUB_BASE_REF.
#        ORG_TOKEN is optional and only used for the team-membership call:
#        GITHUB_TOKEN is scoped to this repository and answers 404 for the
#        organization, so the team call needs a token with read:org.
set -uo pipefail

REPO="${GITHUB_REPOSITORY:-}"
PR="${PR_NUMBER:-}"
AUTHOR="${PR_AUTHOR:-}"
ORG="${ORG_LOGIN:-}"

if [ -z "$REPO" ] || [ -z "$PR" ] || [ -z "$AUTHOR" ]; then
  printf 'check-codeowners: GITHUB_REPOSITORY, PR_NUMBER and PR_AUTHOR must be set\n' >&2
  exit 2
fi

CODEOWNERS=".github/CODEOWNERS"
if [ ! -f "$CODEOWNERS" ]; then
  printf 'check-codeowners: %s not found\n' "$CODEOWNERS" >&2
  exit 1
fi

# Does a CODEOWNERS pattern match a path?
#
# The patterns here are the ones a repository actually uses: a directory with
# a trailing slash, a path prefix, and a bare "*". A leading "/" anchors the
# pattern to the repository root; without one it matches at any level. The
# last matching pattern wins, so the caller keeps overwriting.
matches() { # matches <pattern> <path>
  local pattern="$1" path="$2"
  case "$pattern" in
    /) return 1 ;;
    /*)
      # A leading "/" anchors the pattern to the repository root. The path
      # itself is relative, so the slash is dropped before comparing - it
      # is an anchor, not part of the path.
      local dir="${pattern#/}"
      dir="${dir%/}"
      [ -z "$dir" ] && return 0
      case "$path" in "$dir" | "$dir"/*) return 0 ;; esac
      return 1
      ;;
    *)
      case "$path" in $pattern | $pattern/*) return 0 ;; esac
      return 1
      ;;
  esac
}

# The files the pull request touched.
files="$(gh api "repos/${REPO}/pulls/${PR}/files" --jq '.[].filename')"
if [ -z "$files" ]; then
  printf 'check-codeowners: could not read the changed files of #%s\n' "$PR" >&2
  exit 1
fi

# The owners of those files.
#
# For each changed file, the owner is the owner named by the LAST pattern
# that matches it - which is what "last match wins" means. The owners of
# the whole pull request are then the union over the files, because GitHub
# requests a reviewer for every owner any changed file has.
owners=""
for f in $files; do
  owner=""
  while IFS= read -r line; do
    case "$line" in
      '' | '#'*) continue ;;
    esac
    # "pattern owner1 owner2" - the owner may be a team (@org/team) or a user.
    pattern="${line%%[[:space:]]*}"
    rest="${line#"$pattern"}"
    rest="${rest#"${rest%%[![:space:]]*}"}"
    [ -z "$pattern" ] && continue
    [ -z "$rest" ] && continue
    if matches "$pattern" "$f"; then
      owner="$rest"
    fi
  done < "$CODEOWNERS"
  [ -n "$owner" ] && owners="$owners $owner"
done
owners="$(printf '%s\n' $owners | sort -u | tr '\n' ' ')"
owners="${owners% }"

if [ -z "$owners" ]; then
  printf 'check-codeowners: no CODEOWNERS rule matched the changed files\n' >&2
  exit 1
fi
printf 'check-codeowners: the changed files are owned by %s\n' "$owners"

# The people who approved, and who is an owner.
approvers="$(gh api "repos/${REPO}/pulls/${PR}/reviews" --jq '.[] | select(.state == "APPROVED") | .user.login')"
if [ -z "$approvers" ]; then
  printf 'check-codeowners: #%s has no approving review\n' "$PR" >&2
  exit 1
fi

for owner in $owners; do
  case "$owner" in
    @*/team-*)
      team="${owner#@*/}"
      # The team call is the one call the repository-scoped token cannot
      # make, so it runs with ORG_TOKEN. The failure is reported rather than
      # swallowed: an empty member list reads as "nobody approved", and that
      # hides a broken gate behind a plausible message.
      if ! members="$(GH_TOKEN="${ORG_TOKEN:-$GH_TOKEN}" gh api "orgs/${ORG}/teams/${team}/members" --jq '.[].login')"; then
        printf 'check-codeowners: could not read the members of %s — the job needs a token with read:org (ORG_TOKEN)\n' "$team" >&2
        exit 2
      fi
      ;;
    @*)
      members="${owner#@}"
      ;;
    *)
      members="$owner"
      ;;
  esac

  for approver in $approvers; do
    if printf '%s\n' $members | grep -qx "$approver"; then
      if [ "$approver" = "$AUTHOR" ]; then
        printf 'check-codeowners: the only approving review of the owned code is from the author (%s)\n' "$approver" >&2
        exit 1
      fi
      printf 'check-codeowners: %s approved, and %s did not write it\n' "$approver" "$AUTHOR"
      exit 0
    fi
  done
done

printf 'check-codeowners: no approving review came from an owner of the changed files\n' >&2
exit 1