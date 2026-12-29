#!/usr/bin/env bash
# 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
# Verifies that every file under docs/ carries a provenance footer. A lab
# product names the lab that produced it, and that lab must exist. A
# hand-authored document declares itself as one instead — there is no lab
# behind it, and naming one would be a lie the audit trail then repeats.
# Exits non-zero if any file is missing a footer.
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"
DOCS_DIR="${REPO_ROOT}/docs"
LABS_DIR="${REPO_ROOT}/curriculum/labs"

fail=0
checked=0

# The gate must fail closed. A missing or emptied docs/ directory would
# otherwise report "0 problem(s)" and exit 0 — a governance check that
# inspected nothing is not a passing check. --min-files sets the floor for
# how many documents must exist for the run to count as a real check.
MIN_FILES=1
while [ $# -gt 0 ]; do
  case "$1" in
    --min-files)
      [ $# -ge 2 ] || { echo "--min-files needs a number" >&2; exit 2; }
      MIN_FILES="$2"; shift 2 ;;
    --min-files=*) MIN_FILES="${1#*=}"; shift ;;
    *) echo "unknown argument: $1" >&2; exit 2 ;;
  esac
done

case "$MIN_FILES" in
  ''|*[!0-9]*)
    printf 'NO DOCUMENTS CHECKED  --min-files must be a positive integer, got %s\n' "$MIN_FILES" >&2
    exit 2 ;;
esac
[ "$MIN_FILES" -ge 1 ] || { echo "--min-files must be at least 1" >&2; exit 2; }

if [ ! -d "$DOCS_DIR" ]; then
  printf 'NO DOCUMENTS CHECKED  %s does not exist\n' "$DOCS_DIR" >&2
  exit 1
fi

while IFS= read -r file; do
  checked=$((checked + 1))
  # -m1 takes the FIRST matching footer only. A document may also show the
  # footer as an example; matching several lines would splice several lab
  # numbers into one and make the lab lookup below meaningless.
  if ! footer="$(grep -m1 -E '^<!-- produced-by: Lab [0-9]{2} — [a-z0-9-]+ -->$' "$file")"; then
    if grep -m1 -qE '^<!-- produced-by: hand-authored -->$' "$file"; then
      continue
    fi
    printf 'MISSING FOOTER  %s\n' "${file#"${REPO_ROOT}/"}"
    fail=$((fail + 1))
    continue
  fi
  lab_num="$(printf '%s' "$footer" | sed -n -E 's/^<!-- produced-by: Lab ([0-9]{2}) .*/\1/p' | head -n 1)"
  # The lab DIRECTORIES do not exist until Phase 4; skip the existence check
  # until then rather than failing the whole check on an empty tree. The test
  # is on the numbered lab directories, not on curriculum/labs itself: that
  # directory exists from Phase 3, because verify-all.sh lives in it.
  if ls -d "${LABS_DIR}/"[0-9][0-9]-* >/dev/null 2>&1; then
    if ! ls -d "${LABS_DIR}/${lab_num}-"* >/dev/null 2>&1; then
      printf 'UNKNOWN LAB     %s (references Lab %s)\n' "${file#"${REPO_ROOT}/"}" "$lab_num"
      fail=$((fail + 1))
      continue
    fi
  fi
done < <(find "$DOCS_DIR" -type f -name '*.md' | sort)

# Fail closed. Zero documents checked is not a passing governance check, and a
# floor above one stops the gate from being satisfied by emptying docs/.
if [ "$checked" -lt "$MIN_FILES" ]; then
  printf 'NO DOCUMENTS CHECKED  %s holds %d .md file(s); at least %d required\n' \
    "$DOCS_DIR" "$checked" "$MIN_FILES" >&2
  exit 1
fi

printf '\nchecked %d file(s), %d problem(s)\n' "$checked" "$fail"
[[ $fail -eq 0 ]]
