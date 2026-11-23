#!/usr/bin/env bash
set -euo pipefail

mode=${1:?validate or run}
bam=${2:?indexed synthetic BAM}
expected=${3:?expected coverage TSV}
out=${4:?new output directory}
[[ $mode == validate || $mode == run ]]
for input in "$bam" "$expected"; do
  [[ -s $input ]] || { echo "Missing input: $input" >&2; exit 1; }
done
[[ ! -e $out ]] || { echo "Output exists: $out" >&2; exit 1; }
if [[ $mode == validate ]]; then
  printf 'BAM: %s\nExpected coverage: %s\nOutput: %s/bedtools_coverage.tsv\n' "$bam" "$expected" "$out"
  exit 0
fi

command -v samtools >/dev/null
command -v bedtools >/dev/null
samtools quickcheck -v "$bam"
samtools view -H "$bam"
samtools view "$bam"
mkdir -p "$(dirname "$out")"
mkdir "$out"
bedtools genomecov -ibam "$bam" -d >"$out/bedtools_coverage.tsv"
diff -u "$expected" "$out/bedtools_coverage.tsv"
echo "PASS: bedtools coverage exactly matches analytically expected coverage."
