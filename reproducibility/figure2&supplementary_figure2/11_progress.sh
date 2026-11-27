#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")" && pwd)
total=0
printf 'Tool\tThreads\tCompleted\tExpected\n'
for tool in ngsViz deepTools ngsplot; do
  for cores in 1 4; do
    n=0
    while IFS= read -r -d '' path; do
      if [[ $(awk 'NF{code=$8} END{print code}' "$path") == 0 ]]; then
        (( n += 1 ))
      fi
    done < <(find "$root/results/p$cores/$tool" -type f -name performance.tsv -print0 2>/dev/null || :)
    printf '%s\t%s\t%s\t250\n' "$tool" "$cores" "$n"
    (( total += n ))
  done
done
printf 'TOTAL\t\t%s\t1500\n' "$total"
