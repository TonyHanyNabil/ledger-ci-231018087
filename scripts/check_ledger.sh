#!/usr/bin/env bash
set -euo pipefail

failures=0

for req in scripts/generate_ledger.sh .github/workflows/ci.yml; do
  if [[ ! -f "$req" ]]; then
    echo "[FAIL] Missing $req" >&2
    failures=$((failures + 1))
  fi
done
if [[ ! -x scripts/generate_ledger.sh ]]; then
  echo "[FAIL] scripts/generate_ledger.sh is not executable" >&2
  failures=$((failures + 1))
fi

if grep -rnE --exclude="check_ledger.sh" '(CARD_NUMBER=|CVV=|SECRET_KEY=)' batches/ scripts/ >/dev/null 2>&1; then
  echo "[FAIL] Secret pattern detected" >&2
  failures=$((failures + 1))
fi

shopt -s nullglob
csv_files=(batches/*.csv)
if (( ${#csv_files[@]} == 0 )); then
  echo "[FAIL] No CSV files in batches/" >&2
  failures=$((failures + 1))
fi
for f in "${csv_files[@]}"; do
  if [[ ! -s "$f" ]]; then
    echo "[FAIL] Empty CSV: $f" >&2
    failures=$((failures + 1))
    continue
  fi
  while IFS=, read -r tx_id category status amount extra; do
    [[ -z "${tx_id// }" ]] && continue
    if [[ -z "$tx_id" || -z "$category" || -n "${extra:-}" ]]; then
      echo "[FAIL] Bad column count in $f: $tx_id" >&2
      failures=$((failures + 1))
    fi
    if [[ ! "$status" =~ ^(APPROVED|DECLINED|FLAGGED)$ ]]; then
      echo "[FAIL] Invalid status in $f: $status" >&2
      failures=$((failures + 1))
    fi
    if [[ ! "$amount" =~ ^[0-9]+$ ]]; then
      echo "[FAIL] Invalid amount in $f: $amount" >&2
      failures=$((failures + 1))
    fi
  done < "$f"
done

if [[ -f tests/expected_output.txt ]]; then
  if ! diff -u <(scripts/generate_ledger.sh tests/sample_batches) tests/expected_output.txt; then
    echo "[FAIL] Functional test mismatch" >&2
    failures=$((failures + 1))
  fi
fi

if (( failures == 0 )); then
  echo "RESULT: ALL CHECKS PASSED!"
  exit 0
else
  echo "RESULT: $failures CHECK(S) FAILED!" >&2
  exit 1
fi
