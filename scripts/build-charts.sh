#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

echo "================================"
echo " BUILDING AND VALIDATING CHARTS"
echo "================================"

for chart in onecitizen askgov citizen360 icm; do
  echo ""
  echo "========== $chart =========="

  DIR="charts/$chart"
  VALUES="$DIR/values-dev.yaml"
  OUTPUT="/tmp/${chart}-DEV-rendered.yaml"

  if [[ ! -f "$VALUES" ]]; then
    echo "ERROR: Missing values file: $VALUES"
    exit 1
  fi

  helm lint "$DIR" -f "$VALUES"

  helm template "$chart" "$DIR" \
    -n onecitizen-dev -f "$VALUES" > "$OUTPUT"

  if grep -Eq '<no value>|\{\{' "$OUTPUT"; then
    echo "ERROR: Unresolved Helm template found"
    exit 1
  fi

  echo "Rendered resources: $(grep -c '^kind:' "$OUTPUT")"
  echo "Output: $OUTPUT"
done

echo ""
echo "================================"
echo " ALL FOUR CHARTS VALIDATED"
echo "================================"
