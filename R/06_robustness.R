# 6. How uncertain are the estimates, and how sensitive are they to the data used?

# 6.1 Define the comparison groups using tap locations alone
# The first tap at each location counts once per round. A location
# used in two different rounds counts separately in each.
distinct_positions <- tapply(!repeated, list(data$session, data$round), sum)
ids <- rownames(distinct_positions)
stopifnot(
  setequal(ids, rownames(gap_by_mode)),
  all(rowSums(20 - distinct_positions) == repeats_per_session[ids])
)

# Exploratory rule chosen after inspecting the initial returns.
# Flag a session if at least two rounds each use at most three positions.
# Flag new cases for review without automatically removing any files.
flagged_sessions <- ids[rowSums(distinct_positions <= 3) >= 2]
no_repeats <- ids[repeats_per_session[ids] == 0]
sensitivity_groups <- list(
  "All included sessions" = ids,
  "Without flagged sessions" = setdiff(ids, flagged_sessions),
  "No within-round repeats" = no_repeats
)
# When no sessions are flagged, the first two groups are identical.
sensitivity_groups <- sensitivity_groups[!duplicated(sensitivity_groups)]

# 6.2 Paired bootstrap for the visible and hidden movement scores
# Each session supplies one pair of scores. Sampling the same index
# for both scores preserves the pairing that section 5 shuffled.
paired_bootstrap <- function(x, y, B) {
  n <- length(x)
  stopifnot(identical(names(x), names(y)), length(y) == n)
  if (n < 3 || sd(x) == 0 || sd(y) == 0) return(numeric(0))

  # Identical groups should produce identical intervals.
  set.seed(273107)
  replicate(B, {
    index <- sample.int(n, size = n, replace = TRUE)
    xb <- x[index]
    yb <- y[index]
    # A constant resampled score makes the correlation undefined.
    if (min(xb) == max(xb) || min(yb) == max(yb)) NA_real_ else cor(xb, yb)
  })
}

bootstrap_r <- lapply(sensitivity_groups, function(group) {
  paired_bootstrap(gap_visible[group], gap_hidden[group], B_boot)
})

# 6.3 Compare effect sizes across the distinct groups
# Spacing is visible minus hidden nearest-neighbour distance.
# Step gap is observed minus expected step, averaged over both modes.
summarise_group <- function(group, draws) {
  x <- gap_visible[group]
  y <- gap_hidden[group]
  n <- length(group)
  estimate <- lower <- upper <- NA_real_

  if (n >= 2 && sd(x) > 0 && sd(y) > 0) estimate <- cor(x, y)
  if (!length(draws)) {
    warning("Bootstrap interval unavailable: too few sessions or constant scores.")
  } else {
    if (anyNA(draws)) warning(sum(is.na(draws)), " undefined bootstrap correlations.")
    if (sum(is.finite(draws)) >= 2) {
      limits <- quantile(draws, c(0.025, 0.975), na.rm = TRUE, names = FALSE)
      lower <- limits[1]
      upper <- limits[2]
    }
  }

  data.frame(
    sessions = n, pearson_r = estimate, lower_95 = lower, upper_95 = upper,
    spacing = if (n) mean(nn_difference[group]) else NA_real_,
    step_gap = if (n) mean(session_gap[group]) else NA_real_
  )
}

robustness <- do.call(rbind, Map(summarise_group, sensitivity_groups, bootstrap_r))
stopifnot(isTRUE(all.equal(robustness$pearson_r[1], r_pearson)))

cat("\nSensitivity to repeated taps (spacing = visible minus hidden)\n")
cat("Sessions flagged for using at most 3 positions in at least 2 rounds:",
    length(flagged_sessions), "\n")
cat("95% percentile intervals for Pearson's r from", B_boot, "paired resamples per group\n")
print(round(robustness, 4))

# 6.4 Compare feedback on the final pattern with feedback on movement.
# The difference in raw steps includes any change in the geometry of the dots.
mode_contrast <- function(pairs, interval = NULL) {
  delta <- pairs[, "visible"] - pairs[, "hidden"]
  if (is.null(interval)) interval <- mean_interval(delta)
  c(hidden = mean(pairs[, "hidden"]), visible = mean(pairs[, "visible"]),
    difference = mean(delta), lower_95 = interval[1], upper_95 = interval[2])
}
set.seed(273110)
by_condition <- function(values) {
  tapply(values, list(round_paths$session, round_paths$mode), mean)
}
feedback <- rbind(
  spacing = mode_contrast(nn_by_mode, spacing_ci),
  observed_step = mode_contrast(by_condition(round_paths$observed_step)),
  expected_step = mode_contrast(by_condition(round_paths$expected_step)),
  step_gap = mode_contrast(gap_by_mode)
)
stopifnot(isTRUE(all.equal(unname(feedback["observed_step", "difference"] -
                                  feedback["expected_step", "difference"]),
                           unname(feedback["step_gap", "difference"]))))
cat("\nFeedback effects (visible minus hidden), 95% paired bootstrap intervals\n")
print(round(feedback, 5))

# 6.5 Resample whole sessions to estimate uncertainty in the overall mean gap.
# The order shuffles in section 4 instead hold the observed locations fixed.
set.seed(273111)
mean_gap_ci <- mean_interval(session_gap)
cat(sprintf("\nMean step gap: %.5f (95%% session bootstrap CI [%.5f, %.5f])\n",
            mean(session_gap), mean_gap_ci[1], mean_gap_ci[2]))

# 6.6 Exploratory check for a different pattern in the first round.
# The first round can be in either mode. Recompute each session's two
# scores using the three remaining rounds in one mode and four in the other.
round_one_mean_gap <- mean(round_paths$step_gap[round_paths$round == 1])
later_rounds <- subset(round_paths, round > 1)
later_mean_gap <- mean(later_rounds$step_gap)
later_scores <- with(later_rounds, tapply(step_gap, list(session, mode), mean))
omit_first_round_r <- cor(later_scores[, "visible"], later_scores[, "hidden"])
cat(sprintf("Mean gap in round 1: %.4f, rounds 2-8: %.4f. Pearson r without round 1: %.4f\n",
            round_one_mean_gap, later_mean_gap, omit_first_round_r))
