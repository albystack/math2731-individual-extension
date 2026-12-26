# Scatter | MATH2731 individual extension
# Run this file once to read the current CSVs and rebuild all results and plots.
# In RStudio use Source. From a terminal use Rscript analysis.R.

# Find this project's files even if the console is open in another directory.
analysis_directory <- function() {
  for (frame in rev(sys.frames())) {
    path <- frame[["ofile"]]
    if (is.character(path) && length(path) == 1L && file.exists(path)) {
      return(dirname(normalizePath(path)))
    }
  }
  file_arg <- grep("^--file=", commandArgs(), value = TRUE)
  if (length(file_arg) && file_arg[1] != "--file=-") {
    # Some Rscript versions encode spaces in the script path as ~+~.
    path <- sub("^--file=", "", file_arg[1])
    if (!file.exists(path)) path <- gsub("~+~", " ", path, fixed = TRUE)
    return(dirname(normalizePath(path, mustWork = TRUE)))
  }
  getwd()
}

project_dir <- analysis_directory()
data_dir <- file.path(project_dir, "results")
script_dir <- file.path(project_dir, "R")

# Each section uses the objects created by earlier sections.
source(file.path(script_dir, "01_import.R"), local = TRUE)
source(file.path(script_dir, "02_spatial.R"), local = TRUE)
source(file.path(script_dir, "03_paths.R"), local = TRUE)
source(file.path(script_dir, "04_permutations.R"), local = TRUE)
source(file.path(script_dir, "05_fingerprint.R"), local = TRUE)
source(file.path(script_dir, "06_robustness.R"), local = TRUE)
source(file.path(script_dir, "07_prediction.R"), local = TRUE)
source(file.path(script_dir, "08_figures.R"), local = TRUE)
