# Numerical validation of synthetic ChIP-seq coverage

This directory contains the synthetic SAM and BAM/BAI, expected coverage, test database, compute request, and archived results. Plotting commands for Supplementary Figure 3 are in the [figure reproduction guide](../../reproducibility/README.md#supplementary-figure-3ad).

Run parameters: `fragment_length=20`, `scale_ratio=1`, `strand_specific=both`, `flank_region=0`, `num_datapoints=500`, and no control BAM. The synthetic reference is `chrSynthetic` (500 bp).

Validation results (2026-10-04):

- `validate-compute`: passed with 0 warnings and 0 errors.
- `run-compute`: passed; `compute_manifest.json` reports `completed`.
- ngsViz read count: 18.
- Raw base-level coverage: all 500 positions matched the analytical expectation; 0 mismatches, maximum absolute error 0, MAE 0.
- BEDTools v2.31.1: all 500 positions matched the analytical expectation.
- Final ngsViz coverage CSV: after applying the source code's buffer, binning, and boundary rules to the expected values, all 501 output points matched; 0 mismatches, maximum absolute error 0, MAE 0.
- `figure/Supplementary_Figure_3`: synthetic reads, coverage from three sources, the Cluster B overlap pattern, and per-position absolute errors; available as PDF, PNG, and 600 dpi LZW TIFF.

Raw coverage sums to 360, whereas the final CSV sums to 235 because it contains binned values. These sums are not directly comparable.

Verification commands:

```bash
java -cp NGSViz-1.3.jar validation/synthetic_chipseq/03_verify_raw.java \
  validation/synthetic_chipseq/input/synthetic_chipseq.bam \
  validation/synthetic_chipseq/input/expected_coverage.tsv
python3 validation/synthetic_chipseq/04_verify_matrix.py \
  validation/synthetic_chipseq/input/expected_coverage.tsv \
  validation/synthetic_chipseq/output/synthetic_chipseq_coverage_matrix_heatmap.csv

synthetic=validation/synthetic_chipseq
bedtools_out=/scratch/synthetic_bedtools
bash "$synthetic/validate_with_bedtools.sh" validate \
  "$synthetic/input/synthetic_chipseq.bam" "$synthetic/input/expected_coverage.tsv" "$bedtools_out"
bash "$synthetic/validate_with_bedtools.sh" run \
  "$synthetic/input/synthetic_chipseq.bam" "$synthetic/input/expected_coverage.tsv" "$bedtools_out"
```

Independent BEDTools verification requires samtools and bedtools. It writes `bedtools_coverage.tsv` to a new directory.

Suggested reviewer response:

> We thank the reviewer for this suggestion. We performed a numerical validation using a synthetic coordinate-sorted BAM containing 18 unspliced 20-bp reads aligned to a 500-bp reference with analytically defined overlap patterns. With fragment length set to 20 bp and raw-count scaling, ngsViz's per-base coverage matched the analytical expectation at all 500 positions (0 mismatches; maximum absolute error = 0; MAE = 0). BEDTools `genomecov` independently matched the same expected coverage at all 500 positions. We also compared the exported ngsViz coverage matrix with the analytical coverage after applying ngsViz's buffer and binning transformations; all 501 output values matched (maximum absolute error = 0; MAE = 0).

After adding the validation methods, results, and dataset to the revised manuscript and supplementary materials, cite their locations in the response.
