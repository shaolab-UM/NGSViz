suppressPackageStartupMessages({library(data.table); library(ggplot2)})
args <- commandArgs(TRUE)
if (length(args) != 4L || !args[1] %in% c("validate", "run"))
  stop("Usage: Rscript 01_plot_correlation.R validate|run NGSVIZ_CSV NGSPLOT_DIR OUTPUT_DIR")
ngsviz <- fread(args[2])
ngsplot_dir <- args[3]
out <- args[4]
map <- data.table(panel=c("A_up", "B_down", "C_genebody"), code=c("A", "B", "C"),
                  gene_set=c("Up-regulated", "Down-regulated", "Gene body"))
groups <- c("NSD1WT", "NSD1KO")
pairs <- rbindlist(lapply(seq_len(nrow(map)), function(i) {
  dataset <- map[i]
  ngsplot <- fread(file.path(ngsplot_dir, dataset$code, "avgprof.txt"))
  stopifnot(nrow(ngsplot) == 101L, all(groups %in% names(ngsplot)))
  rbindlist(lapply(groups, function(g) {
    profile <- ngsviz[panel == dataset$panel & group == g][order(x)]
    stopifnot(nrow(profile) == 101L, all(profile$x == 0:100), length(unique(profile$n)) == 1L,
              all(is.finite(ngsplot[[g]])), all(is.finite(profile$mean)))
    data.table(gene_set=dataset$gene_set, group=g, position=profile$x, ngsplot=ngsplot[[g]],
               ngsviz=profile$mean, n_genes_ngsviz=unique(profile$n))
  }))
}))
pairs[, gene_set := factor(gene_set, map$gene_set)]
pairs[, group := factor(group, groups)]
pairs[, segment := cut(position, c(-1,19,80,100), c("Upstream", "Gene body", "Downstream"))]
summary <- pairs[, .(n_points=.N, n_genes_ngsviz=first(n_genes_ngsviz),
                    pearson_r=cor(ngsplot, ngsviz),
                    pearson_p=cor.test(ngsplot, ngsviz)$p.value), by=.(gene_set, group)]
if (args[1] == "validate") {
  fwrite(summary, "")
  quit(status=0)
}
stopifnot(dir.create(out, recursive=TRUE))
fwrite(pairs, file.path(out, "profile_point_pairs.csv"))
fwrite(summary, file.path(out, "correlation_summary.csv"))
summary[, label := sprintf("Pearson r = %.3f", pearson_r)]
p <- ggplot(pairs, aes(ngsplot, ngsviz, color=segment)) + geom_point(size=1.4, alpha=0.8) +
  geom_smooth(method="lm", se=FALSE, color="#333333", linewidth=0.6) +
  geom_text(data=summary, aes(x=-Inf, y=Inf, label=label), inherit.aes=FALSE,
            hjust=-0.08, vjust=1.15, size=3.1) +
  facet_grid(group ~ gene_set, scales="free") +
  scale_color_manual(values=c("#0072B2", "#009E73", "#D55E00")) +
  labs(x="ngs.plot mean coverage (RPM)", y="ngsViz mean coverage (CPM)", color="Region") +
  theme_bw(base_size=9) + theme(panel.grid=element_blank(), strip.text=element_text(face="bold"),
                                legend.position="bottom")
stem <- file.path(out, "ngsplot_vs_latest_ngsviz_ABC_correlation")
ggsave(paste0(stem, ".pdf"), p, width=180, height=125, units="mm")
ggsave(paste0(stem, ".png"), p, width=180, height=125, units="mm", dpi=300)
