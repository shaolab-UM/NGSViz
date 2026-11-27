#!/usr/bin/env bash
set -euo pipefail
tool=$1
cores=$2
[[ $cores == 1 || $cores == 4 ]]
root=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$root/../.." && pwd)
bam_dir=${BENCH_BAM_DIR:-"$repo/../Test/性能测试数据"}
fractions=(0.1 0.25 0.5 0.75 1.0)
[[ $tool == ngsViz || $tool == deepTools || $tool == ngsplot ]]
if [[ $tool == ngsViz ]]; then
  java=$(command -v "${JAVA:-java}")
  jar=${JAR:-"$repo/../Test/archive/NGSViz-1.3.jar"}
  db=${HG38_DB:-"$repo/database/genomeCoordinate.db"}
  # The archived benchmark JAR is not interchangeable with a later v1.3 build.
  expected=b3ef84d4f0415d7c22619412720dc2ce39bf3dfa3a1af59ad1edf6ba5fc51b8d
  [[ $(sha256sum "$jar" | awk '{print $1}') == "$expected" ]] || { echo "Benchmark JAR checksum mismatch: $jar" >&2; exit 1; }
  expected_db=4f48c6e95f72a9193b4e5b6ae51ab0fc06f7418a452c561b6734cd17c8b3629f
  [[ $(sha256sum "$db" | awk '{print $1}') == "$expected_db" ]] || { echo "Benchmark database checksum mismatch: $db" >&2; exit 1; }
  Rscript "$root/00_prepare_ngsViz.R" "$root" "$cores" "$java" "$jar" "$db" "$bam_dir"
  for run in $(seq 1 "50"); do for fraction in "${fractions[@]}"; do
    id="p$cores"_run_"$run"_"$fraction"
    existing="$root/results/p$cores/ngsViz/run_$run/$fraction"
    if [[ -s $existing/performance.tsv ]] &&
       [[ $(awk 'NF {code=$8} END {print code}' "$existing/performance.tsv") == 0 ]] &&
       [[ -s $existing/compute_manifest.json ]]; then
      continue
    fi
    "$java" -jar "$jar" validate-compute --request "$root/requests/p$cores/$id.json" >/dev/null
  done; done
elif [[ $tool == deepTools ]]; then
  if [[ -z ${DEEPTOOLS_BIN:-} ]] && ! command -v bamCoverage >/dev/null; then
    export DEEPTOOLS_BIN="$(conda info --base)/envs/deeptools-3.5.6/bin"
  fi
  bed="$root/hg38_genebody_deeptools.bed"
fi
for run in $(seq 1 "50"); do
  for fraction in "${fractions[@]}"; do
    bam="$bam_dir/GSE208913_H3K27me3_$fraction.sorted.bam"
    out="$root/results/p$cores/$tool/run_$run/$fraction"
    if [[ -e $out ]]; then
      if [[ -s $out/performance.tsv ]] && [[ $(awk 'NF {code=$8} END {print code}' "$out/performance.tsv") == 0 ]]; then
        case $tool in
          ngsViz) [[ -s $out/compute_manifest.json ]];;
          deepTools) [[ -s $out/coverage.bw && -s $out/matrix.gz ]];;
          ngsplot) [[ -s $out/GSE208913_H3K27me3.avgprof.pdf && -s $out/GSE208913_H3K27me3.heatmap.pdf ]];;
        esac
        echo "Skip completed: $tool p$cores run=$run fraction=$fraction"
        continue
      fi
      echo "Incomplete output exists: $out" >&2
      exit 1
    fi
    mkdir -p "$out"
    id="p$cores"_run_"$run"_"$fraction"
    case $tool in
      ngsViz) cmd=("$java" -jar "$jar" run-compute --request
        "$root/requests/p$cores/$id.json");;
      deepTools) cmd=(bash "$root/08_deepTools_pipeline.sh" "$bam" "$out" "$bed" "$cores");;
      ngsplot) cmd=("${NGSPLOT_CMD:-ngs.plot.r}" -C "$bam" -G hg38 -R genebody
        -O "$out/GSE208913_H3K27me3" -P "$cores");;
      *) echo "Unknown tool: $tool" >&2; exit 2;;
    esac
    printf '%q ' "${cmd[@]}" > "$out/command.txt"
    "${GNU_TIME:-/usr/bin/time}" -o "$out/performance.tsv" -f '%e\t%U\t%S\t%P\t%M\t%I\t%O\t%x' "${cmd[@]}" > "$out/stdout.log" 2> "$out/stderr.log"
    case $tool in
      ngsViz) [[ -s $out/compute_manifest.json ]];;
      deepTools) [[ -s $out/coverage.bw && -s $out/matrix.gz ]];;
      ngsplot) [[ -s $out/GSE208913_H3K27me3.avgprof.pdf && -s $out/GSE208913_H3K27me3.heatmap.pdf ]];;
    esac
    echo "Completed $tool p$cores run=$run fraction=$fraction"
  done
done
