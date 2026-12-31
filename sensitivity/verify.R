# Optional check for the data holder. Pass the directory of excluded CSVs as
# the only argument. This script never copies session files into the project.
args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 1 || !dir.exists(args[1])) {
  stop("Usage: Rscript --vanilla sensitivity/verify.R <excluded-directory>", call. = FALSE)
}
data_dir <- "results"
source("R/01_import.R")
source("R/02_spatial.R")
source("R/03_paths.R")
source("R/exclusions.R")

extra_files <- list.files(args[1], pattern = "[.]csv$", ignore.case = TRUE, full.names = TRUE)
if (!length(extra_files)) stop("No excluded CSVs found")
extra <- lapply(extra_files, read_session)
extra_ids <- vapply(extra, function(d) d$session[1], character(1))
extra_paths <- lapply(extra, function(d) as.numeric(c(d$x, d$y)))
stopifnot(!anyDuplicated(c(session_ids, extra_ids)), !anyDuplicated(c(paths, extra_paths)))

# Recheck eligibility from the raw taps before aggregating the excluded group.
excluded_scores <- function(d) {
  rounds <- split(d, d$round)
  positions <- vapply(rounds, function(r) nrow(unique(r[c("x", "y")])), integer(1))
  if (sum(positions <= 3) < 2) stop("An excluded return does not meet the exclusion rule")
  visible <- vapply(rounds, function(r) r$mode[1] == "visible", logical(1))
  spacing <- vapply(rounds, mean_nearest, numeric(1))
  gaps <- vapply(rounds, function(r) mean_step(r) - expected_step(r), numeric(1))
  c(spacing = mean(spacing[visible]) - mean(spacing[!visible]),
    V = mean(gaps[visible]), H = mean(gaps[!visible]))
}
scores <- t(vapply(extra, excluded_scores, numeric(3)))
totals <- session_totals(scores[, "spacing"], scores[, "V"], scores[, "H"])
write.csv(totals, stdout(), row.names = FALSE)
published <- read.csv("sensitivity/excluded_totals.csv")
stopifnot(isTRUE(all.equal(totals, published, tolerance = 1e-12)))

# Compare pooling the totals with directly combining the two sets of scores.
gaps <- with(round_paths, tapply(step_gap, list(session, mode), mean))
V <- c(gaps[, "visible"], scores[, "V"])
H <- c(gaps[, "hidden"], scores[, "H"])
direct <- c(length(V), mean(c(nn_difference, scores[, "spacing"])), mean(c(V, H)), cor(V, H))
included <- session_totals(nn_difference, gaps[, "visible"], gaps[, "hidden"])
pooled <- restore_exclusions(included, published)
stopifnot(isTRUE(all.equal(unname(pooled), direct, tolerance = 1e-12)))
print(round(pooled, 6))
cat("Exclusions, pooled totals and direct estimates agree.\n")
