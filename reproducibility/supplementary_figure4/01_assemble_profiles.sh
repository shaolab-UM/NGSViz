#!/usr/bin/env bash
set -euo pipefail

mode=${1:?validate or run}
profiles=${2:?directory containing A.avgprof.pdf through C.avgprof.pdf}
out=${3:?new output directory}
[[ $mode == validate || $mode == run ]]
script_dir=$(cd "$(dirname "$0")" && pwd)
profiles=$(cd "$profiles" && pwd)
for cmd in pdfinfo pdflatex pdftoppm; do
  command -v "$cmd" >/dev/null
done
kpsewhich graphicx.sty >/dev/null
for panel in A B C; do
  metadata=$(LC_ALL=C pdfinfo "$profiles/$panel.avgprof.pdf")
  if ! awk '/^Pages:/{n=$2} /^Page size:/{w=$3; h=$5} END{exit !(n==1 && w==576 && h==504)}' <<<"$metadata"; then
    echo "Expected a one-page 576 × 504 pt ngs.plot PDF: $panel.avgprof.pdf" >&2
    exit 1
  fi
done
if [[ $mode == validate ]]; then
  echo "A, B and C: one-page ngs.plot PDFs with expected dimensions."
  exit 0
fi

mkdir -p "$(dirname "$out")"
mkdir "$out"
out=$(cd "$out" && pwd)
scratch=$(mktemp -d "${TMPDIR:-/tmp}/ngsviz-supp4.XXXXXX")
trap 'rm -r -- "$scratch"' EXIT
for panel in A B C; do
  ln -s "$profiles/$panel.avgprof.pdf" "$scratch/$panel.pdf"
done
(cd "$scratch" && pdflatex -halt-on-error -interaction=nonstopmode -no-shell-escape \
   -jobname=Supplementary_Figure_4 "$script_dir/panels.tex") > "$out/assembly.log" 2>&1
mv "$scratch/Supplementary_Figure_4.pdf" "$out/"
pdftoppm -cropbox -r 300 -png -singlefile "$out/Supplementary_Figure_4.pdf" "$out/Supplementary_Figure_4" \
  2>>"$out/assembly.log"
