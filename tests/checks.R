# Run from the project root. Add --full to replay the shuffles and bootstraps.
snapshot <- read.csv("summary.csv")
stopifnot(!anyDuplicated(snapshot$metric), is.numeric(snapshot$value))
saved <- setNames(snapshot$value, snapshot$metric)
check <- function(name, value) {
  if (!name %in% names(saved) ||
      !isTRUE(all.equal(as.numeric(saved[name]), as.numeric(value), tolerance = 1e-10))) {
    stop("Check ", name, " in summary.csv and rerun analysis.R", call. = FALSE)
  }
}

data_dir <- "results"
source("R/01_import.R")
source("R/02_spatial.R")
source("R/03_paths.R")
check("sessions", n_sessions)
check("rounds", length(rounds))
check("taps", nrow(data))
check("repeated_taps", sum(repeated))
check("sessions_with_repeats", sum(repeats_per_session > 0))
check("edge_uniform", integrate(function(t) (1 - 2 * t)^2, 0, 0.5)$value)
check("edge_mean", mean(session_edge))
check("edge_above_uniform", sum(session_edge > 1/6))
check("spacing_greater", sum(nn_difference > 0))
check("spacing_increase_pct", 100 * (mean_nn_visible / mean_nn_hidden - 1))
check("spacing_difference", mean(nn_difference))
check("spacing_lower_95", spacing_ci[1])
check("spacing_upper_95", spacing_ci[2])
check("mean_step", mean(round_paths$observed_step))
check("random_order_mean", mean(round_paths$expected_step))
check("mean_gap", mean(session_gap))
check("shorter", sum(session_gap < 0))
check("longer", sum(session_gap > 0))
check("order_sd_theory", order_null_sd)

# Enumerate small rounds, including distinct labels at the same location.
# Each order is equally likely, so divide by n! when computing the variance.
check_orders <- function(d) {
  n <- nrow(d)
  grid <- as.matrix(expand.grid(rep(list(seq_len(n)), n)))
  orders <- grid[apply(grid, 1, anyDuplicated) == 0, , drop = FALSE]
  steps <- apply(orders, 1, function(i) mean_step(d[i, ]))
  stopifnot(length(steps) == factorial(n),
            abs(mean(steps) - expected_step(d)) < 1e-12,
            abs(mean((steps - mean(steps))^2) - step_variance(d)) < 1e-12)
}
toy <- data.frame(x = c(0, 0, 1), y = c(0, 0, 0))
stopifnot(abs(mean_nearest(toy) - 1/3) < 1e-12)
check_orders(toy)
check_orders(rbind(toy, data.frame(x = 0, y = 1)))
check_orders(data.frame(x = c(0, 0.2, 1, 0.4, 1), y = c(0, 0.3, 0.5, 1, 1)))
check_orders(toy[c(1, 1, 1), ])

# Check the expected match count by considering every possible pairing.
pairs <- with(round_paths, tapply(step_gap, list(session, mode), mean))
V <- pairs[, "visible"]
H <- pairs[, "hidden"]
check("both_shorter", sum(V < 0 & H < 0))
check("both_longer", sum(V > 0 & H > 0))
check("same_sign", sum(V * H > 0))
check("expected_same_sign", sum(outer(V, H) > 0) / n_sessions)
check("visible_shorter", sum(V < 0))
check("hidden_shorter", sum(H < 0))
check("visible_longer", sum(V > 0))
check("hidden_longer", sum(H > 0))
check("pearson", cor(V, H))
check("spearman", cor(rank(V), rank(H)))
check("pairing_sd_theory", 1 / sqrt(n_sessions - 1))
check("step_gap_difference", mean(V - H))
check("step_gap_difference", saved["observed_step_difference"] - saved["expected_step_difference"])

# Rebuild the overall gap from the two equally weighted condition scores.
# Each sampled index must select both scores from the same session.
set.seed(273111)
gap_draws <- replicate(B_boot, {
  i <- sample.int(n_sessions, replace = TRUE)
  mean((V[i] + H[i]) / 2)
})
check("mean_gap_lower_95", quantile(gap_draws, 0.025))
check("mean_gap_upper_95", quantile(gap_draws, 0.975))

# Independently remove the first round from each session, whichever mode came first.
per_session <- split(round_paths, round_paths$session)
round_check <- vapply(per_session, function(d) {
  d <- d[order(d$round), ]
  remaining <- d[-1, ]
  c(first = d$step_gap[1], later = mean(remaining$step_gap),
    visible = mean(remaining$step_gap[remaining$mode == "visible"]),
    hidden = mean(remaining$step_gap[remaining$mode == "hidden"]))
}, numeric(4))
check("round_one_mean_gap", mean(round_check["first", ]))
check("later_mean_gap", mean(round_check["later", ]))
check("omit_first_round_r", cor(round_check["visible", ], round_check["hidden", ]))

keep <- names(repeats_per_session)[repeats_per_session == 0]
check("no_repeats_n", length(keep))
check("no_repeats_spacing_greater", sum(nn_difference[keep] > 0))
if (length(keep)) {
  check("no_repeats_spacing_difference", mean(nn_difference[keep]))
  check("no_repeats_mean_gap", mean(session_gap[keep]))
}
if (length(keep) >= 2) check("no_repeats_r", cor(V[keep], H[keep]))

# Validate the pooling formula on a split of the public sessions first.
source("R/exclusions.R")
totals_for <- function(i) session_totals(nn_difference[i], V[i], H[i])
part <- 1:3
combined <- restore_exclusions(totals_for(-part), totals_for(part))
direct_values <- c(n_sessions, mean(nn_difference), mean(session_gap), cor(V, H))
stopifnot(isTRUE(all.equal(unname(combined), direct_values, tolerance = 1e-12)))
excluded <- read.csv("sensitivity/excluded_totals.csv")
included <- totals_for(seq_len(n_sessions))
overlap <- suppressWarnings(restore_exclusions(included, excluded, n_flagged = 1))
stopifnot(length(overlap) == 4, all(is.na(overlap)))
distinct <- vapply(rounds, function(d) nrow(unique(d[c("x", "y")])), integer(1))
n_flagged <- sum(tapply(distinct <= 3, round_paths$session, sum) >= 2)
check("flagged_sessions", n_flagged)
restored <- suppressWarnings(restore_exclusions(included, excluded, n_flagged))
for (field in names(restored)) check(field, restored[field])
omit_one <- vapply(names(V), function(id) {
  keep <- names(V) != id
  cor(V[keep], H[keep])
}, numeric(1))
check("omit_one_r_min", min(omit_one))
check("omit_one_r_max", max(omit_one))

# Use the least-squares deletion identity to check held-out errors
# independently of the refitting loop in R/07_prediction.R.
fit <- lm(H ~ V)
regression <- residuals(fit) / (1 - hatvalues(fit))
direct <- H - V
baseline <- H - (sum(H) - H) / (n_sessions - 1)
rmse <- function(errors) sqrt(mean(errors^2))
check("baseline_rmse", rmse(baseline))
check("model_rmse", rmse(regression))
check("direct_rmse", rmse(direct))
check("rmse_reduction_pct", 100 * (1 - rmse(regression) / rmse(baseline)))
check("model_mae", mean(abs(regression)))
check("baseline_mae", mean(abs(baseline)))
check("direct_mae", mean(abs(direct)))
check("model_closer", sum(abs(regression) < abs(baseline)))
check("direct_closer", sum(abs(direct) < abs(baseline)))
check("direct_beats_model", sum(abs(direct) < abs(regression)))

for (test in c("order", "pairing")) {
  b <- saved[paste0(test, "_extreme")]
  B <- saved[paste0(test, "_draws")]
  stopifnot(b >= 0, b <= B, B > 0, b == floor(b), B == floor(B))
  check(paste0(test, "_p"), (b + 1) / (B + 1))
}
cat("Spacing, order, sign agreement, sensitivity and prediction checks passed.\n")

if ("--full" %in% commandArgs(trailingOnly = TRUE)) {
  source("R/04_permutations.R")
  # Include both tails and ties, even when no draw is strictly more extreme.
  stopifnot(permutation_test(c(-2, 2, 0, -3), -2)$p == 4/5,
            permutation_test(c(1, 2, 3), 4)$p == 1/4,
            permutation_test(rep(0, 5), 0)$p == 1)
  source("R/05_fingerprint.R")
  source("R/06_robustness.R")
  check("order_draws", length(G_global_sim))
  check("order_extreme", sum(abs(G_global_sim) >= abs(G_global_obs) - 1e-12))
  check("order_sd", sd(G_global_sim))
  check("pairing_draws", length(r_sim))
  check("pairing_extreme", sum(abs(r_sim) >= abs(r_pearson) - 1e-12))
  check("pairing_sd", sd(r_sim))
  check("flagged_sessions", length(flagged_sessions))
  check("bootstrap_draws", B_boot)
  check("pearson_lower_95", robustness$lower_95[1])
  check("pearson_upper_95", robustness$upper_95[1])
  for (measure in rownames(feedback)) {
    for (field in colnames(feedback)) {
      check(paste(measure, field, sep = "_"), feedback[measure, field])
    }
  }
  cat("Permutation and paired bootstrap checks passed.\n")
}
