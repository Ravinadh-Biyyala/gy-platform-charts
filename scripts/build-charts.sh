#!/bin/bash
set -euo pipefail

CTX="${1:-DEV}"
NS="${2:-onecitizen-dev}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"

cd "$ROOT"

echo "================================"
echo " EXPORTING KUBERNETES RESOURCES"
echo "================================"

"$ROOT/scripts/export-namespace.sh" \
  "$CTX" "$NS" "exports/$CTX/$NS-raw"

echo ""
echo "================================"
echo " BUILDING AND VALIDATING CHARTS"
echo "================================"

for chart in onecitizen askgov; do
  echo ""
  echo "========== $chart =========="

  DIR="charts/$chart"
  VALUES="$DIR/values-$([[ "$CTX" == "DEV" ]] && echo dev || echo "$CTX" | tr '[:upper:]' '[:lower:]').yaml"
  OUTPUT="/tmp/${chart}-${CTX}-rendered.yaml"

  if [[ ! -f "$VALUES" ]]; then
    echo "ERROR: Missing values file: $VALUES"
    exit 1
  fi

  helm lint "$DIR" -f "$VALUES"

  helm template "$chart" "$DIR" \
    -n "$NS" -f "$VALUES" > "$OUTPUT"

  if grep -Eq '<no value>|\{\{' "$OUTPUT"; then
    echo "ERROR: Unresolved Helm template found"
    exit 1
  fi

  echo "Rendered resources: $(grep -c '^kind:' "$OUTPUT")"
  echo "Output: $OUTPUT"
done

echo ""
echo "================================"
echo " ALL CHART VALIDATIONS PASSED"
echo "================================"
