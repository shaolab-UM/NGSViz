"""Plot Supplementary Figure 3 from archived coverage and synthetic alignments."""

import argparse
import csv
import importlib.util
import os
import subprocess
import sys
import tempfile
from pathlib import Path


def read_coverage(path, header=False):
    with path.open(newline="") as source:
        rows = csv.reader(source, delimiter="\t")
        if header:
            next(rows)
        return [(chrom, int(pos), int(depth)) for chrom, pos, depth in rows]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mode", choices=("validate", "run"))
    for name in ("sam", "expected", "ngsviz", "bedtools", "out"):
        parser.add_argument(name, type=Path)
    args = parser.parse_args()
    expected = read_coverage(args.expected)
    with args.sam.open() as sam:
        reads = sum(1 for row in sam if row.strip() and not row.startswith("@"))
    for dependency in ("matplotlib", "numpy", "PIL"):
        if importlib.util.find_spec(dependency) is None:
            parser.error(f"Missing Python dependency: {dependency}")
    if reads != 18 or [(chrom, pos) for chrom, pos, _ in expected] != [
        ("chrSynthetic", pos) for pos in range(1, 501)
    ]:
        parser.error("Expected 18 synthetic reads and positions 1–500 on chrSynthetic")
    if expected != read_coverage(args.ngsviz, header=True) or expected != read_coverage(args.bedtools):
        parser.error("Archived coverage files disagree with the analytical expectation")
    if args.mode == "validate":
        print("Synthetic reads: 18. Matching positions: 500/500 for ngsViz and BEDTools.")
        return
    args.out.mkdir(parents=True)
    script = Path(__file__).resolve().parents[2] / "validation/synthetic_chipseq/05_plot_validation.py"
    output = args.out / "Supplementary_Figure_3"
    with tempfile.TemporaryDirectory(prefix="ngsviz-matplotlib-") as cache:
        env = dict(os.environ, MPLBACKEND="Agg", MPLCONFIGDIR=cache)
        subprocess.run([sys.executable, script, args.sam, args.expected, args.ngsviz,
                        args.bedtools, output], check=True, env=env)


if __name__ == "__main__":
    main()
