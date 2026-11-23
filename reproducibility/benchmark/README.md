# Benchmark for Figure 2 and Supplementary Figure 2

Run the scripts from the repository root on Linux with Java 17, R with `jsonlite`, deepTools 3.5.6, ngs.plot 2.63 with hg38 annotations, and GNU time.

| Tool | 1 thread | 4 threads |
| --- | --- | --- |
| ngsViz v1.3 | `02_ngsViz_1core.sh` | `03_ngsViz_4core.sh` |
| deepTools | `04_deepTools_1core.sh` | `05_deepTools_4core.sh` |
| ngs.plot | `06_ngsplot_1core.sh` | `07_ngsplot_4core.sh` |

```bash
bash reproducibility/benchmark/02_ngsViz_1core.sh
```

By default, the scripts read `GSE208913_H3K27me3_<fraction>.sorted.bam` and the matching BAI files from `../Test/性能测试数据/`, relative to the repository root. The benchmark runs three replicates at each of five fractions (`0.1`, `0.25`, `0.5`, `0.75`, and `1.0`). The default JAR is `../Test/NGSViz-1.3.jar`, and the SQLite database is `database/genomeCoordinate.db` in the repository. Set `BENCH_BAM_DIR`, `JAR`, or `HG38_DB` to override these locations. The scripts look up tools on PATH by default. Use `JAVA`, `DEEPTOOLS_BIN` (the deepTools environment's bin directory), `NGSPLOT`, or `GNU_TIME` to override the tool locations.

`00_prepare_ngsViz.R` generates the ngsViz requests, and `01_run.sh` validates them before timing. `08_deepTools_pipeline.sh` times the two deepTools steps. The scripts reuse the generated `config/` and `requests/` directories. Regenerate them if the input locations change. Each run records its command, standard output, standard error, and `performance.tsv` in `results/p{1,4}/<tool>/run_<n>/<fraction>/`. The scripts preserve existing results.

After running all six scripts, use the new measurements to generate Figure 2 and Supplementary Figure 2A–D. The latter contains absolute peak RSS in A–B, the elapsed-time ratio in C, and the peak RSS ratio in D.

```bash
Rscript reproducibility/benchmark/03_summarize.R reproducibility/benchmark/results benchmark-summary
Rscript reproducibility/benchmark/04_plot.R benchmark-summary/performance_p1.csv \
  benchmark-summary/performance_p4.csv benchmark-figures
```

For commands to regenerate the figures from the original measurements reported in the paper, see the [figure reproduction guide](../README.md#figure-2-and-supplementary-figure-2).

| Parameter | ngsViz | deepTools | ngs.plot |
| --- | --- | --- | --- |
| Genome and regions | hg38 RefSeq protein-coding transcripts, gene body; 19,303 records | 19,303 BED6 regions derived from `hg38_ngsViz.bed` | Built-in hg38 Ensembl protein-coding gene bodies |
| Flanks | 2,000 bp on each side | 2,000 bp on each side | Not specified; program default |
| Binning or scaling | 100 data points; mean binning | `bamCoverage --binSize 50`; `computeMatrix scale-regions --regionBodyLength 5000`; default matrix bin size 10 bp | Default spline algorithm |
| Read filtering | MAPQ ≥20; fragment length 150 bp; both strands | No explicit MAPQ, duplicate, or fragment filters; program defaults | Default MAPQ ≥20, fragment length 150 bp, both strands |
| Normalization | CPM (`scale_ratio=null`) | `bamCoverage --normalizeUsing CPM` | No explicit CPM option; program default |
| Threads | `cores=1/4` | `--numberOfProcessors 1/4` and `-p 1/4` | `-P 1/4` |
| Timed scope | Java `run-compute`; R plotting excluded | BAM-to-bigWig plus coverage matrix; plotting excluded | Coverage calculation plus built-in average-profile and heatmap plotting |

deepTools uses `--skipZeros` to exclude regions with zero coverage throughout. The BED6 file included in the repository was derived from hg38 RefSeq coordinates by subtracting 1 from the 1-based start positions to obtain BED's 0-based starts and reordering the fields.

All three tools use the same set of BAM files. Annotation, filtering, binning, and timing scope follow the procedures in the table. GNU time's `%M` records peak RSS in KiB.
