"""Generate ngsViz compute requests in a new analysis workspace."""

import argparse
import sys

sys.dont_write_bytecode = True
from request_templates import load_requests
from request_workspace import write_workspace


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("dataset", choices=("benchmark", "figure3", "figure4"))
    for name in ("bam-dir", "work-dir", "jar", "db-hg38"):
        parser.add_argument(f"--{name}", required=True)
    parser.add_argument("--db-mm10")
    parser.add_argument("--java", default="java")
    parser.add_argument("--cores", type=int, choices=(1, 4), default=1,
                        help="Benchmark thread count. Figure 3 and 4 use the original settings.")
    args = parser.parse_args()
    try:
        requests = load_requests(args.dataset, args.cores)
        print(write_workspace(args, requests))
    except (OSError, ValueError) as error:
        parser.exit(1, f"{error}\n")


if __name__ == "__main__":
    main()
