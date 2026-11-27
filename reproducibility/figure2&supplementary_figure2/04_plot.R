args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) == 3L)
p1 <- read.csv(args[1], check.names = FALSE)
p4 <- read.csv(args[2], check.names = FALSE)
p1$Fraction <- p1$Sample
p4$Fraction <- p4$Sample
out <- args[3]
stopifnot(dir.create(out, recursive = TRUE))
cols <- c(deeptools = "#F8766D", ngsplot = "#00BA38", ngsViz = "#619CFF")
tools <- names(cols)
fracs <- c(0.10, 0.25, 0.50, 0.75, 1.00)
stat <- function(d, value) {
  do.call(rbind, lapply(tools, function(tool) do.call(rbind, lapply(fracs, function(fraction) {
    x <- d[d$Tool == tool & d$Fraction == fraction, value]
    data.frame(Tool = tool, Fraction = fraction, Mean = mean(x), SD = sd(x))
  }))))
}
panel <- function(s, tag, title, ylab) {
  top <- max(s[, "Mean"] + s[, "SD"]) * 1.12
  plot(NA, xlim = c(0.07, 1.03), ylim = c(0, top), xlab = "Fraction", ylab = ylab,
       xaxt = "n", yaxt = "n", bty = "n", font.lab = 2, font.axis = 2, cex.lab = 1.1)
  axis(1, at = fracs, labels = sprintf("%.2f", fracs), font.axis = 2)
  axis(2, las = 1, font.axis = 2)
  box(lwd = 2)
  for (tool in tools) {
    z <- s[s[, "Tool"] == tool, , drop = FALSE]
    lines(z[, "Fraction"], z[, "Mean"], col = cols[tool], lwd = 2.8)
    # Draw SD bars explicitly to retain very short error bars.
    x <- z$Fraction
    lo <- z$Mean - z$SD
    hi <- z$Mean + z$SD
    cap <- xinch(0.04)
    segments(x, lo, x, hi, col = cols[tool], lwd = 2)
    segments(x - cap, lo, x + cap, lo, col = cols[tool], lwd = 2)
    segments(x - cap, hi, x + cap, hi, col = cols[tool], lwd = 2)
    points(z[, "Fraction"], z[, "Mean"], pch = 16, cex = 1.25, col = cols[tool])
  }
  mtext(tag, side = 3, line = 0.35, adj = 0.08, font = 2, cex = 1.35)
  mtext(title, side = 3, line = 0.35, adj = 0.5, font = 2, cex = 1.15)
}
ratio_panel <- function(a, b, tag, title, ylab, limits, ticks) {
  stopifnot(identical(a[c("Tool", "Fraction")], b[c("Tool", "Fraction")]),
            all(is.finite(a$Mean)), all(is.finite(b$Mean)), all(b$Mean > 0))
  ratio <- a$Mean / b$Mean
  if (any(ratio < limits[1] | ratio > limits[2])) {
    ticks <- pretty(range(c(limits, ratio)))
    limits <- range(ticks, ratio)
  }
  plot(NA, xlim = c(0.07, 1.03), ylim = limits, xlab = "Fraction", ylab = ylab,
       xaxt = "n", yaxt = "n", bty = "n", font.lab = 2, font.axis = 2, cex.lab = 1.1)
  axis(1, at = fracs, labels = sprintf("%.2f", fracs), font.axis = 2)
  ticks <- sort(unique(c(ticks, 1)))
  axis(2, at = ticks, labels = paste0(ticks, "\u00d7"), las = 1, font.axis = 2)
  abline(h = 1, col = "grey45", lty = 2, lwd = 1.8)
  box(lwd = 2)
  for (tool in tools) {
    keep <- a$Tool == tool
    lines(a$Fraction[keep], ratio[keep], type = "o", pch = 16, cex = 1.25,
          col = cols[tool], lwd = 2.8)
  }
  mtext(tag, side = 3, line = 0.35, adj = 0.08, font = 2, cex = 1.35)
  mtext(title, side = 3, line = 0.35, adj = 0.5, font = 2, cex = 1.15)
}
tool_legend <- function() {
  par(mar = c(0, 0, 0, 0)); plot.new()
  legend("center", legend = tools, col = cols, lwd = 2.8, pch = 16, pt.cex = 1.25,
         title = "Tool", bty = "n", cex = 1.3, text.font = 2, title.font = 2, title.adj = 0)
}
save_figure <- function(draw, stem, height) {
  pdf(file.path(out, paste0(stem, ".pdf")), width = 10, height = height); draw(); dev.off()
  png(file.path(out, paste0(stem, ".png")), width = 3000, height = round(height * 300), res = 300)
  draw(); dev.off()
}
figure <- function(a, b, ylab, stem) {
  draw <- function() {
    layout(matrix(1:3, 1), widths = c(1, 1, 0.42))
    par(mar = c(4.4, 4.8, 2.0, 0.5), mgp = c(2.8, 0.7, 0))
    panel(a, "A", "Single thread", ylab)
    panel(b, "B", "4 threads", ylab)
    tool_legend()
  }
  save_figure(draw, stem, 4.7)
}
supplementary_figure <- function(time_p1, time_p4, memory_p1, memory_p4) {
  draw <- function() {
    layout(rbind(c(1, 2, 4), c(3, 0, 4)), widths = c(1, 1, 0.42))
    par(mar = c(4.4, 4.8, 2.0, 0.5), mgp = c(2.8, 0.7, 0))
    panel(memory_p1, "A", "Single thread", "Max resident memory (MB)")
    panel(memory_p4, "B", "4 threads", "Max resident memory (MB)")
    ratio_panel(time_p1, time_p4, "C", "4-core speedup",
                "Elapsed time ratio (T1/T4)", c(0.9, 2.70), c(1, 1.5, 2, 2.5))
    # ratio_panel(memory_p1, memory_p4, "D", "Peak memory ratio",
    # "Max RSS ratio (M1/M4)", c(0.75, 1.40), c(0.8, 1, 1.2, 1.4))
    tool_legend()
  }
  save_figure(draw, "Supplementary_Figure_2", 9.4)
}
p1$MaxMemory_MB <- p1$MaxMemory_KB / 1024
p4$MaxMemory_MB <- p4$MaxMemory_KB / 1024
time_p1 <- stat(p1, "ElapsedTime_s")
time_p4 <- stat(p4, "ElapsedTime_s")
memory_p1 <- stat(p1, "MaxMemory_MB")
memory_p4 <- stat(p4, "MaxMemory_MB")
figure(time_p1, time_p4, "Elapsed time (s)", "figure2")
supplementary_figure(time_p1, time_p4, memory_p1, memory_p4)
