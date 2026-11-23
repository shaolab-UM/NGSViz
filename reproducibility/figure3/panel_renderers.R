# Preserve the panel-specific formatting used in the manuscript.
clustered_heatmaps <- function(input) {
  settings <- lapply(file.path(input, unlist(getJsonFiles(input))), getPlotJsonParas)
  data <- lapply(settings, preparePlotData)
  coverage <- unlist(lapply(data, function(x) x$Coverage))
  limits <- quantile(coverage, c(0, 0.95), na.rm = TRUE)
  if (diff(limits) < 1e-9) limits[2] <- limits[2] + 1e-6
  peaks <- vapply(data, function(x) {
    x <- dplyr::summarise(dplyr::group_by(x, Split, XAsis),
                         coverage = mean(Coverage, na.rm = TRUE), .groups = "drop")
    max(x$coverage, na.rm = TRUE)
  }, numeric(1))
  last <- settings[[length(settings)]]
  ylim <- c(0, max(peaks) * (last$y_axis_multiplier %||% 1.1))
  panels <- Map(function(df, p) {
    top <- averageCovPlot(df, p, ylim = ylim)
    bottom <- coverageHeatmap(df, p, color_limits = limits)
    aplot::plot_list(gglist = list(top, bottom), ncol = 1, heights = c(1, 3))
  }, data, settings)
  plot <- cowplot::plot_grid(plotlist = panels, nrow = 1, align = "h", axis = "tb")
  ggsave(file.path(input, paste0("coverage_heatmap.", last$file_type)),
         plot = plot, dpi = last$dpi, width = last$width * length(panels),
         height = last$high, units = "cm")
}

figure_correlation <- function(input, matrix) {
  tiff(file.path(input, "correlation_plot.tiff"), width = 480, height = 480, res = 120)
  on.exit(dev.off())
  corrplot::corrplot(cor(matrix), method = "circle", type = "upper", diag = TRUE,
                     tl.col = "black", addgrid.col = "black", tl.cex = 1.8,
                     number.cex = 1.7, cl.cex = 0.8, cl.align.text = "l", rect.lwd = 3,
                     tl.srt = 45, addCoef.col = "grey", addCoefasPercent = TRUE,
                     mar = c(0, 0, 0, 0))
}

figure_pca <- function(matrix, input) {
  params <- getPlotJsonParas(file.path(input, getJsonFiles(input)[[1]]))
  gene <- t(matrix)
  components <- max(1L, min(2L, nrow(gene) - 1L, ncol(gene)))
  fit <- FactoMineR::PCA(gene, scale.unit = TRUE, graph = FALSE, ncp = components)
  prepared <- preparePcaPlotData(fit$ind$coord, fit$eig[, 2])
  plot <- ggplot(prepared$data, aes(x = PC1, y = PC2)) +
    geom_point(size = 2) +
    labs(title = "", x = getPCAVarianceText(prepared$variance, 1),
         y = getPCAVarianceText(prepared$variance, 2)) +
    ggrepel::geom_text_repel(aes(label = rownames(prepared$data)), size = 3) +
    myTheme(params)
  ggsave(file.path(input, paste0("PCA_plot.", params$file_type)),
         plot = plot, dpi = params$dpi, width = 7, height = 7, units = "cm")
}
