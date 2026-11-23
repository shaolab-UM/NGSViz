args <- commandArgs(TRUE)
stopifnot(length(args) == 2L, args[1] %in% c("validate", "run"))
root <- normalizePath(args[2], mustWork = TRUE)
file_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
script_path <- gsub("~+~", " ", sub("^--file=", "", file_arg), fixed = TRUE)
script_dir <- dirname(normalizePath(script_path, mustWork = TRUE))
lib <- normalizePath(file.path(script_dir, "../../lib"), mustWork = TRUE)
for (file in c("cli_response", "check_visualization_environment",
               "validate_plot_input", "visualization_manifest", "run_plot")) {
  source(file.path(lib, "cli", paste0(file, ".R")))
}
source(file.path(script_dir, "panel_renderers.R"))
options(ngsviz.library_dir = lib)
environment <- check_visualization_environment()
panels <- c("A", "B", "C", "D", "EFG")
inputs <- file.path(root, "visualization", panels)
for (path in inputs) {
  validation <- if (environment$valid) validate_plot_input(path) else NULL
  response <- build_validation_response("validate-plot", path, environment, validation)
  emit_cli_response(response)
  if (response$exit_code != 0L) quit(status = response$exit_code)
  if (args[1] == "run") {
    expected <- expected_visualization_outputs(path, validation$plot_setting_files)
    outputs <- c(vapply(expected, function(x) x$path, character(1)),
                 file.path(path, c("visualization_manifest.json", "NGSViz_visualization.log")))
    if (any(file.exists(outputs))) stop("Visualization outputs already exist in ", path)
  }
}
if (args[1] == "run") {
  options(ngsviz.visualization_packages = environment$required_packages, device = function(...) pdf(NULL))
  load_visualization_functions()
  native_merge <- mergeMultiVisResult
  native_correlation <- corPlot
  native_pca <- runPCA
  for (i in seq_along(panels)) {
    mergeMultiVisResult <- if (panels[i] == "D") clustered_heatmaps else native_merge
    corPlot <- if (panels[i] == "EFG") figure_correlation else native_correlation
    runPCA <- if (panels[i] == "EFG") figure_pca else native_pca
    response <- run_plot(inputs[i])
    emit_cli_response(response)
    if (response$exit_code != 0L) quit(status = response$exit_code)
  }
}
