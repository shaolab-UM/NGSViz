#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")" && pwd)
if [[ $# -eq 0 || ${1:-} == -h || ${1:-} == --help ]]; then
  echo "Usage: $0 --bam-dir DIR --jar FILE --db FILE" >&2
  [[ $# -gt 0 ]] && exit 0
  exit 2
fi
for tool in ngsViz deepTools ngsplot; do
  for cores in 1 4; do
    echo "BEGIN $(date -u +%FT%TZ) $tool p$cores"
    bash "$root/01_run.sh" "$tool" "$cores" "$@"
  done
done
Rscript "$root/03_summarize.R" "$root/results" "$root/summary"
Rscript "$root/04_plot.R" "$root/summary/performance_p1.csv" "$root/summary/performance_p4.csv" "$root/figures"
echo "ALL_COMPLETED $(date -u +%FT%TZ)"
