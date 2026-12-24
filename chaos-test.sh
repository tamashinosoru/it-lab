#!/usr/bin/env bash
# Proves every fault really breaks the lab and its documented fix really repairs it.
# Contains spoilers: the output shows each cause and fix.
set -euo pipefail
cd "$(dirname "$0")"
rm -f .chaos
for n in 1 2 3 4 5 6; do
  echo "Fault $n"
  bash chaos.sh break "$n" >/dev/null
  if bash chaos.sh check >/dev/null; then echo "Fault $n did not break anything"; exit 1; fi
  fix=$(bash chaos.sh answer)
  echo "   $fix"
  cmd=${fix#*Fix: }
  eval "${cmd/compose exec dc/compose exec -T dc}" >/dev/null 2>&1
  bash chaos.sh check >/dev/null
done
echo "ALL FAULTS PASSED"
