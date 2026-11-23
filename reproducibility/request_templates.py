"""Resolve portable manuscript templates and validate their input files."""

import json
from pathlib import Path

HERE = Path(__file__).resolve().parent


def benchmark_requests(cores):
    for run in range(1, 4):
        for fraction in ("0.1", "0.25", "0.5", "0.75", "1.0"):
            sample = f"p{cores}_run_{run}_{fraction}"
            yield dict(schema_version="1.3", sample_id=sample, sample_name=sample,
                       group_name=sample, title=f"GSE208913_H3K27me3_{sample}",
                       genome="hg38", region="genebody",
                       signal_bam=f"GSE208913_H3K27me3_{fraction}.sorted.bam",
                       control_bam=None, custom_bed=None, database="RefSeq",
                       analysis_type="transcript", biotype="protein_coding",
                       flank_region=2000, flank_factor=0, num_datapoints=100, scale_ratio=None,
                       mapping_quality=20, fragment_length=150, cores=cores, batch_size=500,
                       bin_method="mean", strand_specific="both", center_mode=False,
                       gene_subset="all", create_result_folder=False)


def require_file(path):
    resolved = Path(path).resolve(strict=True)
    if not resolved.is_file():
        raise ValueError(f"Expected a file: {path}")
    return str(resolved)


def resolve_inputs(folder, request, bam_dir):
    bam = (Path(bam_dir) / request["signal_bam"]).absolute()
    require_file(bam)
    if not any(index.is_file() for index in (Path(f"{bam}.bai"), bam.with_suffix(".bai"))):
        raise ValueError(f"BAM index not found: {bam}")
    request["signal_bam"] = str(bam)
    if request.get("custom_bed"):
        request["custom_bed"] = require_file(HERE.parent / "database" / request["custom_bed"])
    if request.get("gene_subset", "all") != "all":
        request["gene_subset"] = require_file(folder / request["gene_subset"])


def load_requests(dataset, cores):
    if dataset == "benchmark":
        return list(benchmark_requests(cores))
    return json.loads((HERE / dataset / "requests.json").read_text())
