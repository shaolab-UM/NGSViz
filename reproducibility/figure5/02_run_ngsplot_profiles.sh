#!/usr/bin/env bash
set -euo pipefail

mode=${1:?validate or run}
bam_dir=$(cd "${2:?BAM directory}" && pwd -P)
out=${3:?new output directory}
[[ $mode == validate || $mode == run ]]
[[ ! -e $out ]] || { echo "Output exists: $out" >&2; exit 1; }
lists=$(cd "$(dirname "$0")/../figure4" && pwd -P)
ko="$bam_dir/sgNSD1_K36me2_bowtie2_sorted_final.bam"
wt="$bam_dir/sgNC_K36me2_bowtie2_sorted_final.bam"
for bam in "$ko" "$wt"; do
  [[ -s $bam && ( -s $bam.bai || -s ${bam%.bam}.bai ) ]] ||
    { echo "Missing BAM or BAI: $bam" >&2; exit 1; }
done
for genes in "$lists"/{up,down}-regulated-genes.csv; do [[ -s $genes ]]; done
for path in "$bam_dir" "$lists"; do
  [[ $path != *\"* && $path != *$'\n'* && $path != *$'\r'* ]] ||
    { echo "Path cannot be represented in ngs.plot config: $path" >&2; exit 1; }
done

run_panel() {
  local panel=$1 title=$2 subset=$3
  local config="config/$panel.tsv" prefix="compute/$panel"
  local -a cmd=("${NGSPLOT:-ngs.plot.r}" -G hg38 -R genebody -D refseq -F protein_coding
                -C "$config" -O "$prefix" -T "$title" -L 2000 -MQ 20 -FL 150
                -SS both -AL spline -RB 0 -S 1 -P 4)
  local rows
  printf -v rows '"%s"\t"%s"\t"NSD1KO"\n"%s"\t"%s"\t"NSD1WT"\n' "$ko" "$subset" "$wt" "$subset"
  if [[ $mode == validate ]]; then
    printf '%q ' "${cmd[@]}"
    printf '\n%s:\n%s' "$config" "$rows"
    return
  fi
  printf '%s' "$rows" >"$config"
  "${cmd[@]}" >"log/$panel.stdout.log" 2>"log/$panel.stderr.log"
  [[ -s $prefix.avgprof.pdf && -s $prefix.zip ]]
  mkdir "$prefix"
  unzip -p "$prefix.zip" "$panel/avgprof.txt" >"$prefix/avgprof.txt"
}

if [[ $mode == run ]]; then
  NGSPLOT=$(command -v "${NGSPLOT:-ngs.plot.r}")
  NGSPLOT="$(cd "$(dirname "$NGSPLOT")" && pwd -P)/$(basename "$NGSPLOT")"
  command -v unzip >/dev/null
  mkdir -p "$(dirname "$out")"
  mkdir "$out"
  cd "$out"
  mkdir config compute log
fi
run_panel A "H3K36me2 - Up Regulated Genes" "$lists/up-regulated-genes.csv"
run_panel B "H3K36me2 - Down Regulated Genes" "$lists/down-regulated-genes.csv"
run_panel C "H3K36me2 - Genebody Region" "-1"
