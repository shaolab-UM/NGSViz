# Reproducing the manuscript figures

| Figure | Data | Entry point and outputs |
| --- | --- | --- |
| Figure 2A–B | Original timing summaries for GSE208913 H3K27me3 with 1 and 4 threads | [benchmark/04_plot.R](benchmark/04_plot.R) → `elapsed_time_threads.{pdf,png}` |
| Supplementary Figure 2A–D | Absolute peak RSS (A–B), elapsed-time ratio (C), and peak RSS ratio (D) from the same benchmark runs | [benchmark/04_plot.R](benchmark/04_plot.R) → `Supplementary_Figure_2.{pdf,png}` |
| Figure 3A–G | Five ENCODE BAM files with hg38 or mm10 RefSeq annotations | [Figure 3 scripts](figure3/) → `feature_figure_A_to_G.{pdf,png,tiff}` |
| Figure 4A–D | GSE186239 Cal27 NSD1WT/KO H3K36me2 CUT&Tag | [figure4/01_plot_profiles.R](figure4/01_plot_profiles.R) → `GSE186239_H3K36me2_ABCD_ngsViz.{pdf,png}` and an aggregate profiles CSV |
| Figure 5 | ngsViz and ngs.plot average profiles for GSE186239 | [figure5/01_plot_correlation.R](figure5/01_plot_correlation.R) → correlation scatter plots in PDF and PNG and two CSV files |
| Supplementary Figure 3A–D | Repository copies of synthetic ChIP-seq reads, expected coverage, and archived ngsViz and BEDTools results | [supplementary_figure3/01_plot_validation.py](supplementary_figure3/01_plot_validation.py) → `Supplementary_Figure_3.{pdf,png,tiff}` |
| Supplementary Figure 4A–C | Three native ngs.plot average-profile PDFs for GSE186239 | [supplementary_figure4/01_assemble_profiles.sh](supplementary_figure4/01_assemble_profiles.sh) → `Supplementary_Figure_4.{pdf,png}` |

Run the example commands from the repository root. To run the scripts from another directory, use their absolute paths. Replace `/path/to/...` and `/scratch/...` with local paths. Use a new output directory for each run.

Computation requires Python 3, Bash, Java 17 or later, an ngsViz v1.3 JAR with native CLI support, and SQLite annotations that match the BAM files. Build the JAR using the [installation instructions](../README.md#build-the-java-application) and obtain reference databases from the [database archive](https://doi.org/10.5281/zenodo.19846457). Use `--java` to override the Java executable on `PATH`. Figure 3 requires the repository's [R environment and dependencies](../README.md#create-the-complete-conda-environment) and `magick`. Figure assembly uses Arial for the panel labels. Figure 4 requires `data.table`, `ggplot2`, `jsonlite`, `patchwork`, and `zoo`. Replotting the original benchmark summaries requires only R.

## Figure 2 and Supplementary Figure 2

### Replot the published benchmark results

Each of `published_p1.csv` and `published_p4.csv` contains 45 measurements. The absolute-value panels show the mean and standard deviation of three runs for each tool, BAM fraction, and thread count. Peak memory uses the original conversion, `GNU time %M / 1024`. The resulting values are in MiB, and the original figure labels them as MB.

In Supplementary Figure 2C, each point is the mean single-thread elapsed time divided by the mean four-core elapsed time for the same tool and BAM fraction. Panel D uses the same calculation for peak RSS. The dashed line at 1× marks equal elapsed time or peak RSS.

```bash
Rscript reproducibility/benchmark/04_plot.R \
  reproducibility/benchmark/published_p1.csv \
  reproducibility/benchmark/published_p4.csv /scratch/benchmark-published
```

The output directory contains Figure 2 (`elapsed_time_threads.{pdf,png}`), Supplementary Figure 2A–D (`Supplementary_Figure_2.{pdf,png}`), and the standalone absolute peak RSS panels (`max_resident_memory_threads.{pdf,png}`).

### Rerun the benchmark

[GEO GSE208913](https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc=GSE208913) corresponds to [ENCODE ENCSR337LGY](https://www.encodeproject.org/experiments/ENCSR337LGY/). The benchmark BAM files follow the naming pattern `GSE208913_H3K27me3_<fraction>.sorted.bam`, with fractions of `0.1`, `0.25`, `0.5`, `0.75`, and `1.0`. Use the archived CSV files above to reproduce the timing points in the manuscript.

The original benchmark ran in a Linux/amd64 container under Rosetta 2 on an Apple M4 Mac mini, using Java 17, deepTools 3.5.6, ngs.plot 2.63, and GNU time. The SHA-256 checksum of the original v1.3 benchmark JAR is `b3ef84d4f0415d7c22619412720dc2ce39bf3dfa3a1af59ad1edf6ba5fc51b8d`. This directory includes the 19,303-row [deepTools BED6 file](benchmark/hg38_genebody_deeptools.bed) used in the benchmark. See the [original benchmark parameters](benchmark/README.md) for BAM fractions, tool settings, and the scope of each timing measurement. The timed steps were ngsViz Java computation, deepTools BAM-to-bigWig conversion and coverage matrix computation, and native ngs.plot computation and plotting.

Run the six original entry points documented in the [benchmark README](benchmark/README.md), then use the summary and plotting commands in the same directory to process the new results.

## Figure 3A–G

Download the BAM files listed below from ENCODE and name them after their accessions or create symbolic links with those names. Place the matching `.bam.bai` or `.bai` indexes in the same directory. Prepare separate hg38 and mm10 RefSeq databases. Computation parameters are stored in [requests.json](figure3/requests.json), and plotting styles are stored in [plot_styles.json](figure3/plot_styles.json).

| Panel | Input BAM | Annotation and application |
| --- | --- | --- |
| A, D–G | [ENCFF752MYF](https://www.encodeproject.org/files/ENCFF752MYF/) | hg38, K562 H3K4me3, TSS |
| B | [ENCFF975JFV](https://www.encodeproject.org/files/ENCFF975JFV/) | hg38, K562 H3K36me3, gene body |
| C | [ENCFF675YXM](https://www.encodeproject.org/files/ENCFF675YXM/) | mm10, mouse macrophage RNA-seq, exon mode |
| D–G | [ENCFF973TUQ](https://www.encodeproject.org/files/ENCFF973TUQ/) | hg38, A549 H3K4me3, TSS |
| D–G | [ENCFF822ITP](https://www.encodeproject.org/files/ENCFF822ITP/) | hg38, lung H3K4me3, TSS |

Panel D shows a clustered heatmap, E shows average profiles, F shows Pearson correlations, and G shows PCA. The workflow writes per-sample computation outputs to `compute/<ENCFF>/`, plots and manifests to `visualization/{A,B,C,D,EFG}/`, and the assembled figure to `figure/`.

```bash
JAR=/path/to/NGSViz-1.3.jar
HG38_DB=/path/to/hg38/annotation.db
MM10_DB=/path/to/mm10/annotation.db
FIG3_WORK=/scratch/figure3

python3 reproducibility/01_prepare_requests.py figure3 --bam-dir /path/to/encode-bams \
  --work-dir "$FIG3_WORK" --jar "$JAR" --db-hg38 "$HG38_DB" --db-mm10 "$MM10_DB"
bash reproducibility/02_compute.sh validate "$FIG3_WORK/requests"
bash reproducibility/02_compute.sh run "$FIG3_WORK/requests"

python3 reproducibility/figure3/01_prepare_plot_settings.py "$FIG3_WORK"
Rscript reproducibility/figure3/02_plot_panels.R validate "$FIG3_WORK"
Rscript reproducibility/figure3/02_plot_panels.R run "$FIG3_WORK"
Rscript reproducibility/figure3/03_assemble_figure.R "$FIG3_WORK"
```

## Figure 4A–D

[GEO GSE186239](https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc=GSE186239) provides the original CUT&Tag data. The Cal27 WT sample is [GSM5641132](https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc=GSM5641132), and the NSD1KO sample is [GSM5641133](https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc=GSM5641133). Prepare and index the hg38 BAM files from the original analysis, `sgNC_K36me2_bowtie2_sorted_final.bam` and `sgNSD1_K36me2_bowtie2_sorted_final.bam`, or link the corresponding files under these names. The original BAM headers record Bowtie2 2.5.4 and samtools 1.22.1. The complete FASTQ trimming records still need verification.

- Figure 4A uses the [upregulated gene list](figure4/up-regulated-genes.csv) from the original analysis, with 117 entries after RefSeq matching.
- Figure 4B uses the [downregulated gene list](figure4/down-regulated-genes.csv) from the original analysis, with 467 entries after RefSeq matching.
- Figure 4C uses 19,303 hg38 RefSeq protein-coding gene bodies.
- Figure 4D uses 15,575 regions from the repository's [hg38 intergenic BED](../database/hg38_intergenic_regions_greater_1kb.bed).

```bash
JAR=/path/to/NGSViz-1.3.jar
HG38_DB=/path/to/hg38/annotation.db
FIG4_WORK=/scratch/figure4

python3 reproducibility/01_prepare_requests.py figure4 --bam-dir /path/to/cutntag-bams \
  --work-dir "$FIG4_WORK" --jar "$JAR" --db-hg38 "$HG38_DB"
bash reproducibility/02_compute.sh validate "$FIG4_WORK/requests"
bash reproducibility/02_compute.sh run "$FIG4_WORK/requests"

Rscript reproducibility/figure4/01_plot_profiles.R validate "$FIG4_WORK"
Rscript reproducibility/figure4/01_plot_profiles.R run "$FIG4_WORK"
```

The eight `compute/<sample_id>/compute_manifest.json` files each point to a single-sample computation result. The plotting script reads the coverage matrix referenced by each manifest, filters the matrices for panels A and B by gene symbol, and applies the original five-point moving average. It writes the assembled figure and the aggregate profiles CSV to `final/`.

## Figure 5

Use the existing results for the GSE186239 H3K36me2 CUT&Tag data from [Figure 4](#figure-4ad). The inputs are the Figure 4 output `GSE186239_H3K36me2_ABCD_ngsViz_aggregate_profiles.csv` and three `avgprof.txt` files from ngs.plot v2.63. The ngs.plot input directory must contain `A/avgprof.txt` (upregulated genes), `B/avgprof.txt` (downregulated genes), and `C/avgprof.txt` (gene bodies for all genes). Each file contains 101 rows in the original bin order and two columns, `NSD1WT` and `NSD1KO`. If these files are available, proceed directly to plotting Figure 5. To generate the inputs from BAM files, use the ngs.plot entry point below.

Figure 5 pairs ngsViz and ngs.plot average profiles separately for WT and KO in each of the three gene sets. It retains the 101 bins per group, the original colors for upstream, gene body, and downstream regions, and the Pearson correlation and linear fit. The plotting script reads only existing profiles. It requires R, `data.table`, and `ggplot2`.

```bash
NGSVIZ_PROFILES=/path/to/GSE186239_H3K36me2_ABCD_ngsViz_aggregate_profiles.csv
NGSPLOT_PROFILES=/path/to/ngsplot/compute
FIG5_OUT=/scratch/figure5

Rscript reproducibility/figure5/01_plot_correlation.R validate \
  "$NGSVIZ_PROFILES" "$NGSPLOT_PROFILES" "$FIG5_OUT"
Rscript reproducibility/figure5/01_plot_correlation.R run \
  "$NGSVIZ_PROFILES" "$NGSPLOT_PROFILES" "$FIG5_OUT"
```

The `validate` command prints correlation summaries for the six groups to standard output. The `run` command writes `ngsplot_vs_latest_ngsviz_ABC_correlation.{pdf,png}`, `profile_point_pairs.csv` (606 paired points), and `correlation_summary.csv` (six groups) to a new directory.

### Generate ngs.plot inputs from existing BAM files

[02_run_ngsplot_profiles.sh](figure5/02_run_ngsplot_profiles.sh) uses the two indexed hg38 BAM files from Figure 4 and the same upregulated and downregulated gene lists. It requires ngs.plot v2.63, its hg38 RefSeq annotations, and `unzip`. Run the script in the configured environment. Set `NGSPLOT` to specify the executable path. The `validate` command checks the inputs and prints the commands to be run and the TSV contents.

```bash
NSD1_BAMS=/path/to/cutntag-bams
NGSPLOT_WORK=/scratch/ngsplot_ABC

bash reproducibility/figure5/02_run_ngsplot_profiles.sh validate "$NSD1_BAMS" "$NGSPLOT_WORK"
bash reproducibility/figure5/02_run_ngsplot_profiles.sh run "$NSD1_BAMS" "$NGSPLOT_WORK"
```

After the run, pass `$NGSPLOT_WORK/compute` to both the Figure 5 plotting script and the Supplementary Figure 4 assembly script. Within that directory, `{A,B,C}/avgprof.txt` supplies Figure 5 and `{A,B,C}.avgprof.pdf` supplies Supplementary Figure 4. The working directory also retains the native ZIP files and run logs.

## Supplementary Figure 3A–D

The repository provides the [synthetic SAM](../validation/synthetic_chipseq/input/synthetic_chipseq.sam), [expected coverage](../validation/synthetic_chipseq/input/expected_coverage.tsv), [ngsViz per-base coverage](../validation/synthetic_chipseq/results/ngsviz_raw_coverage.tsv), and [BEDTools per-base coverage](../validation/synthetic_chipseq/results/bedtools_coverage.tsv). Panel A shows 18 synthetic reads, B compares the three coverage tracks, C zooms in on Cluster B, and D shows absolute error. See the [synthetic data validation README](../validation/synthetic_chipseq/README.md) for the original parameters and validation results. Plotting requires Python 3, Matplotlib, NumPy, and Pillow.

```bash
synthetic=validation/synthetic_chipseq
s3_args=(
  "$synthetic/input/synthetic_chipseq.sam"
  "$synthetic/input/expected_coverage.tsv"
  "$synthetic/results/ngsviz_raw_coverage.tsv"
  "$synthetic/results/bedtools_coverage.tsv"
  /scratch/supplementary_figure3
)
python3 reproducibility/supplementary_figure3/01_plot_validation.py validate "${s3_args[@]}"
python3 reproducibility/supplementary_figure3/01_plot_validation.py run "${s3_args[@]}"
```

The script writes `Supplementary_Figure_3.pdf`, `.png`, and a 600 dpi LZW-compressed `.tiff`.

## Supplementary Figure 4A–C

Use the original ngs.plot v2.63 plots for the same GSE186239 H3K36me2 CUT&Tag data as Figure 5. You can generate these files using the [ngs.plot entry point](#generate-ngsplot-inputs-from-existing-bam-files). Place `A.avgprof.pdf` (upregulated genes), `B.avgprof.pdf` (downregulated genes), and `C.avgprof.pdf` (gene bodies) in the same input directory. Each of panels A–C is a native, single-page ngs.plot average-profile plot measuring 576 × 504 pt, with WT and KO profiles, the original SEM, and an RPM axis. Assembly uses `pdflatex` and Poppler (`pdfinfo`, `pdftoppm`) to match the manuscript's page bounds and layout.

```bash
NGSPLOT_PLOTS=/path/to/ngsplot/compute
S4_OUT=/scratch/supplementary_figure4
bash reproducibility/supplementary_figure4/01_assemble_profiles.sh validate "$NGSPLOT_PLOTS" "$S4_OUT"
bash reproducibility/supplementary_figure4/01_assemble_profiles.sh run "$NGSPLOT_PLOTS" "$S4_OUT"
```

The script writes `Supplementary_Figure_4.pdf`, `.png`, and `assembly.log`.
