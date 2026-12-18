#!/usr/bin/env bash
set -euo pipefail

DIR="${1:-batches}"
MAINTAINER_ID="231018087"
HIGH_VALUE_LIMIT=850

total_tx=0
approved_count=0
declined_count=0
flagged_count=0
high_value_count=0
total_amount=0

shopt -s nullglob
files=("$DIR"/*.csv)

for f in "${files[@]}"; do
  while IFS=, read -r tx_id category status amount extra; do
    [[ -z "${tx_id// }" ]] && continue
    total_tx=$((total_tx + 1))
    total_amount=$((total_amount + amount))
    case "$status" in
      APPROVED) approved_count=$((approved_count + 1)) ;;
      DECLINED) declined_count=$((declined_count + 1)) ;;
      FLAGGED) flagged_count=$((flagged_count + 1)) ;;
    esac
    if (( amount > HIGH_VALUE_LIMIT )); then
      high_value_count=$((high_value_count + 1))
    fi
  done < "$f"
done

cat <<REPORT
# Payment Ledger Audit Report

- Maintainer ID: $MAINTAINER_ID
- High-Value Limit: $HIGH_VALUE_LIMIT
- Total Transactions: $total_tx
- Approved: $approved_count
- Declined: $declined_count
- Flagged: $flagged_count
- High-Value (> $HIGH_VALUE_LIMIT): $high_value_count
- Total Amount: $total_amount
REPORT
CARD_NUMBER=4111-2222-3333-4444
