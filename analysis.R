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

# Keep the excluded returns separate from all primary estimates and figures.
source(file.path(script_dir, "exclusions.R"), local = TRUE)
excluded <- read.csv(file.path(project_dir, "sensitivity", "excluded_totals.csv"))
included <- session_totals(nn_difference, gap_visible, gap_hidden)
restored <- restore_exclusions(included, excluded, length(flagged_sessions))
cat("\nSensitivity to restoring the excluded sessions\n")
print(round(restored, 5))
omit_one_r <- vapply(seq_len(n_sessions), function(i) {
  cor(gap_visible[-i], gap_hidden[-i])
}, numeric(1))

source(file.path(script_dir, "08_figures.R"), local = TRUE)

# Keep the unrounded estimates behind the text and charts together.
# This file contains aggregate statistics only. It is never an input to the analysis.
summary_values <- c(
  sessions = n_sessions, rounds = n_rounds, taps = nrow(data),
  repeated_taps = sum(repeated), sessions_with_repeats = sum(repeats_per_session > 0),
  flagged_sessions = length(flagged_sessions),
  edge_uniform = expected_edge, edge_mean = observed_edge, edge_above_uniform = edge_above,
  spacing_increase_pct = nn_percentage, spacing_greater = sum(nn_difference > 0),
  mean_step = mean(round_paths$observed_step), random_order_mean = mean(round_paths$expected_step),
  mean_gap = G_global_obs, mean_gap_lower_95 = mean_gap_ci[1], mean_gap_upper_95 = mean_gap_ci[2],
  shorter = sum(session_gap < 0), longer = sum(session_gap > 0),
  order_draws = B, order_extreme = global_extreme, order_p = global_p_value,
  order_sd = sd(G_global_sim), order_sd_theory = order_null_sd,
  both_shorter = both_shorter, both_longer = both_longer, same_sign = same_direction,
  visible_shorter = visible_shorter, hidden_shorter = hidden_shorter,
  visible_longer = visible_longer, hidden_longer = hidden_longer,
  expected_same_sign = expected_same_sign,
  pearson = r_pearson, pearson_lower_95 = robustness$lower_95[1],
  pearson_upper_95 = robustness$upper_95[1], spearman = r_spearman,
  pairing_draws = B_cor, pairing_extreme = cor_extreme, pairing_p = cor_p_value,
  pairing_sd = sd(r_sim), pairing_sd_theory = theoretical_cor_sd,
  no_repeats_n = length(no_repeats),
  no_repeats_spacing_greater = sum(nn_difference[no_repeats] > 0),
  no_repeats_spacing_difference = if (length(no_repeats)) mean(nn_difference[no_repeats]) else NA_real_,
  no_repeats_mean_gap = if (length(no_repeats)) mean(session_gap[no_repeats]) else NA_real_,
  no_repeats_r = if (length(no_repeats) >= 2) cor(gap_visible[no_repeats], gap_hidden[no_repeats]) else NA_real_,
  restored, omit_one_r_min = min(omit_one_r), omit_one_r_max = max(omit_one_r),
  round_one_mean_gap = round_one_mean_gap, later_mean_gap = later_mean_gap,
  omit_first_round_r = omit_first_round_r,
  bootstrap_draws = B_boot
)
for (measure in rownames(feedback)) {
  values <- feedback[measure, ]
  names(values) <- paste(measure, names(values), sep = "_")
  summary_values <- c(summary_values, values)
}
summary_values <- c(summary_values, unlist(cv_summary[1, -1], use.names = TRUE))
stopifnot(!anyDuplicated(names(summary_values)))
write.csv(data.frame(metric = names(summary_values), value = unname(summary_values)),
          file.path(project_dir, "summary.csv"), row.names = FALSE)
cat("Saved aggregate estimates in summary.csv\n")
