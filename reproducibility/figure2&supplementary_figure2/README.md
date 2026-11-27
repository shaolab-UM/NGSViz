# Figure 2 and Supplementary Figure 2 (50-run benchmark)

This directory reproduces Figure 2A–B and Supplementary Figure 2A–C from 1,500 benchmark runs: three tools, five BAM fractions (0.10, 0.25, 0.50, 0.75 and 1.00), two thread counts (1 and 4), and 50 repeated runs per combination. All commands below are run from the ngsViz repository root. Quote the directory name because it contains an ampersand.

## 1. Replot the published measurements

The included `published_p1.csv` and `published_p4.csv` contain 750 measurements each, copied directly from the completed 50-run benchmark. Only base R is needed for replotting (the manuscript figures were generated with R 4.5.0).

```bash
BENCH='reproducibility/figure2&supplementary_figure2'
Rscript "$BENCH/04_plot.R" "$BENCH/published_p1.csv" \
  "$BENCH/published_p4.csv" "$BENCH/replotted"
```

Figure 2A–B shows elapsed time (mean ± SD). Supplementary Figure 2A–B shows peak RSS (mean ± SD); panel C shows the ratio of mean elapsed times, T1/T4, for the same tool and BAM fraction. A ratio above 1 indicates faster execution with four cores. The dashed line marks 1×. No panel D is generated. Memory values are calculated as GNU time %M / 1024 (MiB; labeled MB to retain the manuscript convention). The ratio uses group means, not the mean of per-run ratios.

Output: `figure2.{pdf,png}` and `Supplementary_Figure_2.{pdf,png}`. Use a new output directory if replotting again.

## 2. Benchmark environment

The original measurements were obtained on an Apple M4 Mac mini (10 CPU cores, 16 GB RAM), using a Linux/amd64 Docker container under Rosetta 2 x86-64 emulation. The same container was used for all three tools, with runs executed sequentially.

| Component | Version / reference |
| --- | --- |
| Docker base | `kwellswrasman/ngsplot:v1` (pinned digest in Dockerfile) |
| OS / architecture | Ubuntu 22.04.3 LTS, linux/amd64 |
| ngsViz | v1.3, original benchmark JAR (checksum below) |
| Java | OpenJDK 17.0.20.1 |
| deepTools | 3.5.6 (Conda; explicit linux-64 package lock included) |
| ngs.plot | 2.63; installed hg38 database: GRCh38, Ensembl 76.0, ngs.plot annotation version 3.0 |
| R / jsonlite | 4.3.1 / 1.8.7 in the benchmark container |
| GNU time | 1.9 (Ubuntu package 1.9-0.1build2) |
| ngsViz reference | hg38 RefSeq; `database/genomeCoordinate.db` |
| deepTools reference | Included 19,303-row hg38 BED6 file, derived from ngsViz RefSeq coordinates (0-based BED start) |

The Dockerfile reconstructs the environment from the original base image, the observed Ubuntu package versions and the explicit deepTools Conda package list. The original container was configured before benchmarking; the Dockerfile is a reconstruction, not an archived image of that configured container. Building it requires access to the pinned base image and package repositories.

```bash
BENCH='reproducibility/figure2&supplementary_figure2'
docker build --platform linux/amd64 -t ngsviz-benchmark:50runs "$BENCH"
```

On Apple Silicon, enable Docker Desktop's Rosetta x86-64 emulation to match the original execution mode. Performance values may differ on other hardware or Docker resource configurations.

## 3. Input BAM files and reference database

Data source: [GEO GSE208913](https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc=GSE208913), [ENCODE ENCSR337LGY](https://www.encodeproject.org/experiments/ENCSR337LGY/), H3K27me3 ChIP-seq aligned to GRCh38.

Provide the original five indexed BAM files with names `GSE208913_H3K27me3_<fraction>.sorted.bam`, where fraction is `0.1`, `0.25`, `0.5`, `0.75`, or `1.0`, and matching `.bam.bai` indexes. The benchmark starts from these prepared BAM files; the exact original subsampling commands and random seed were not recovered, so newly subsampled BAMs are not guaranteed to be identical.

Default inputs (paths relative to repository root):

| Input | Location |
| --- | --- |
| BAM and BAI files | `../Test/性能测试数据/` |
| Original ngsViz JAR | `../Test/archive/NGSViz-1.3.jar` |
| ngsViz SQLite database | `database/genomeCoordinate.db` |
| deepTools regions | `reproducibility/figure2&supplementary_figure2/hg38_genebody_deeptools.bed` |

The [ngsViz database archive](https://doi.org/10.5281/zenodo.19846457) is referenced in the repository reproduction guide. Verify that the retrieved database matches the benchmark checksum. The original JAR is required for exact executable identity; a later v1.3 JAR at the repository root is not byte-identical. BAMs, JAR and SQLite database are not bundled in this directory.

SHA-256 checksums:
- JAR: `b3ef84d4f0415d7c22619412720dc2ce39bf3dfa3a1af59ad1edf6ba5fc51b8d`
- SQLite DB: `4f48c6e95f72a9193b4e5b6ae51ab0fc06f7418a452c561b6734cd17c8b3629f`
- BED6: `9ae62e0d89f82f9bf8b2d49a8025bbc49a4b69d3226dcb282dd548c2e414b30e`

Override inputs with `BENCH_BAM_DIR`, `JAR`, and `HG38_DB` (relative to the working directory or absolute). The scripts resolve repository-relative defaults at runtime, and generated CLI request JSON files contain resolved runtime paths.

## 4. Rerun the benchmark

| Tool | 1 thread | 4 threads |
| --- | --- | --- |
| ngsViz | `02_ngsViz_1core.sh` | `03_ngsViz_4core.sh` |
| deepTools | `04_deepTools_1core.sh` | `05_deepTools_4core.sh` |
| ngs.plot | `06_ngsplot_1core.sh` | `07_ngsplot_4core.sh` |

The following command mounts the repository and its sibling Test directory. Run it from the repository root; the mount location is chosen at runtime.

```bash
BENCH='reproducibility/figure2&supplementary_figure2'
docker run --rm --platform linux/amd64 \
  --user "$(id -u):$(id -g)" -e HOME=/tmp \
  -v "$(pwd)/..:/work" -w "/work/$(basename "$PWD")" \
  --entrypoint /bin/bash ngsviz-benchmark:50runs \
  "$BENCH/09_run_all.sh"
```

Alternatively, run the six scripts sequentially inside a configured Linux container, with Java, R/jsonlite, deepTools, ngs.plot and GNU time available. Set `JAVA`, `DEEPTOOLS_BIN`, `NGSPLOT_CMD` or `GNU_TIME` to override executable locations. The existing ngs.plot `NGSPLOT` environment variable denotes its installation directory, not the executable.

`00_prepare_ngsViz.R` generates and `01_run.sh` validates the ngsViz requests before timing. Completed outputs are skipped on restart; incomplete outputs cause the run to stop. Do not reuse generated requests or results after changing input paths or data. Use a fresh working checkout for a new benchmark. Progress:

```bash
bash "$BENCH/11_progress.sh"
```

If running the six entry points individually, summarize and plot after all have completed:

```bash
Rscript "$BENCH/03_summarize.R" "$BENCH/results" "$BENCH/summary"
Rscript "$BENCH/04_plot.R" "$BENCH/summary/performance_p1.csv" \
  "$BENCH/summary/performance_p4.csv" "$BENCH/figures"
```

## 5. Analysis parameters and measurements

| Parameter | ngsViz | deepTools | ngs.plot |
| --- | --- | --- | --- |
| Genome and regions | hg38 RefSeq protein-coding transcripts; gene body | Included hg38 RefSeq BED6 | Built-in hg38 Ensembl gene bodies |
| Flanks | 2 kb on each side | 2 kb on each side | Program default |
| Binning/scaling | 100 data points; mean binning | 50 bp bigWig bins, 5 kb scaled body, default 10 bp matrix bins | Default spline algorithm |
| Filtering | MAPQ ≥20; fragment length 150 bp; both strands | Program defaults; `--skipZeros` | Program defaults |
| Normalization | CPM | CPM (`bamCoverage`) | Program default |
| Threads | `cores=1/4` | `--numberOfProcessors 1/4`, `-p 1/4` | `-P 1/4` |
| Timed scope | Java `run-compute`; R plotting excluded | BAM-to-bigWig and matrix calculation; plotting excluded | Native computation and built-in plotting |

GNU time records wall-clock elapsed time (%e) and peak RSS (%M, KiB), together with CPU usage, I/O and exit status. Peak RSS is not the sum of concurrent child-process memory. Because annotation, filtering, scaling and timed scope differ across tools, the benchmark compares the configured workflows rather than identical algorithms.

Each run writes `performance.tsv`, `command.txt`, stdout/stderr logs and tool-specific outputs under `results/p{1,4}/<tool>/run_<n>/<fraction>/`. The summary script requires 50 successful runs per group and writes `summary/performance_p1.csv` and `summary/performance_p4.csv`. The archived 1,500 measurements all have exit code 0 and positive, finite elapsed time and peak RSS.

## Verification

The two archived CSVs were reproduced byte-for-byte by summarizing the existing 1,500 timing files in the original container. Replotting succeeded in the original R 4.3.1 container and in R 4.5.0 on the host; the two host PNGs were identical to the updated manuscript figures. All 500 ngsViz requests were generated, and representative 1- and 4-thread requests passed CLI validation. A fresh Dockerfile build and a new full 1,500-run benchmark have not been tested.
