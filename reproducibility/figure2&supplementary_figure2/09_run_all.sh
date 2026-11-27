#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")" && pwd)
for tool in ngsViz deepTools ngsplot; do
  for cores in 1 4; do
    echo "BEGIN $(date -u +%FT%TZ) $tool p$cores"
    bash "$root/01_run.sh" "$tool" "$cores"
  done
done
Rscript "$root/03_summarize.R" "$root/results" "$root/summary"
Rscript "$root/04_plot.R" "$root/summary/performance_p1.csv" "$root/summary/performance_p4.csv" "$root/figures"
echo "ALL_COMPLETED $(date -u +%FT%TZ)"
