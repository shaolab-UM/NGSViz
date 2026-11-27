args <- commandArgs(TRUE)
stopifnot(length(args) == 2L)
root <- normalizePath(args[1], mustWork = TRUE)
out <- args[2]
tools <- c("deeptools", "ngsplot", "ngsViz")
fractions <- c("0.1", "0.25", "0.5", "0.75", "1.0")

summarize_runs <- function(cores) {
  grid <- expand.grid(Sample = fractions, Run = seq_len(50L), Tool = tools, stringsAsFactors = FALSE)
  rows <- lapply(seq_len(nrow(grid)), function(i) {
    run <- grid[i, ]
    tool_dir <- if (run$Tool == "deeptools") "deepTools" else run$Tool
    path <- file.path(root, paste0("p", cores), tool_dir, paste0("run_", run$Run),
                      run$Sample, "performance.tsv")
    time <- read.delim(path, header = FALSE)
    stopifnot(nrow(time) == 1L, ncol(time) == 8L, time[[8]] == 0L)
    data.frame(Tool = run$Tool, Threads = paste0("p", cores), Run = paste0("run_", run$Run),
               Sample = run$Sample, ElapsedTime_s = time[[1]], UserCPU_s = time[[2]],
               SystemCPU_s = time[[3]], CPUUtilization = as.numeric(sub("%", "", time[[4]])),
               MaxMemory_KB = time[[5]], ExitCode = time[[8]],
               TotalCPU = time[[2]] + time[[3]],
               CPU_Efficiency = (time[[2]] + time[[3]]) / (time[[1]] * cores))
  })
  do.call(rbind, rows)
}

p1 <- summarize_runs(1L)
p4 <- summarize_runs(4L)
dir.create(out, recursive = TRUE, showWarnings = FALSE)
write.csv(p1, file.path(out, "performance_p1.csv"), row.names = FALSE)
write.csv(p4, file.path(out, "performance_p4.csv"), row.names = FALSE)
