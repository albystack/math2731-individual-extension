# 6. Sensitivity to repeated taps and uncertainty in Pearson's r ----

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
# Keep every session in the main analysis, including flagged sessions.
flagged_sessions <- ids[rowSums(distinct_positions <= 3) >= 2]
sensitivity_groups <- list(
  "All sessions" = ids,
  "Without flagged sessions" = setdiff(ids, flagged_sessions),
  "No within-round repeats" = ids[repeats_per_session[ids] == 0]
)

# 6.2 Paired bootstrap for the visible and hidden movement scores
# Each session supplies one pair of scores. Sampling the same index
# for both scores preserves the pairing that section 5 shuffled.
B_boot <- 10000L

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

# 6.3 Compare effect sizes across the three groups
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

cat("\nSensitivity to repeated taps\n")
cat("Sessions flagged for using at most 3 positions in at least 2 rounds:",
    length(flagged_sessions), "\n")
cat("95% percentile intervals for Pearson's r from", B_boot, "paired resamples per group\n")
print(round(robustness, 4))

# 6.4 Points show the observed correlations. Lines show 95% intervals.
plot_robustness <- function(results) {
  old_par <- par(mar = c(5, 1.5, 4, 1.5))
  on.exit(par(old_par))

  y <- rev(seq_len(nrow(results)))
  colours <- c("#185583", "#307F78", "#307F78")
  bounds <- range(results$lower_95, results$upper_95, results$pearson_r, na.rm = TRUE)
  padding <- max(0.04, 0.15 * diff(bounds))
  limits <- c(max(-1, bounds[1] - padding), min(1, bounds[2] + padding))

  plot(NA, xlim = limits, ylim = c(0.5, max(y) + 0.7), axes = FALSE,
       xlab = "Pearson r for visible and hidden scores", ylab = "",
       main = "Do repeated taps change the correlation?")
  mtext("Bars show 95% paired bootstrap confidence intervals.",
        side = 3, line = 0.4, cex = 0.8)
  axis(1, col = "grey70", col.axis = "grey25")
  abline(v = results$pearson_r[1], col = "grey70", lty = 2)
  segments(results$lower_95, y, results$upper_95, y, col = colours, lwd = 3)
  points(results$pearson_r, y, pch = 21, bg = colours, col = "white", cex = 1.7)

  labels <- sprintf("%s (n = %d)", rownames(results), results$sessions)
  values <- sprintf("%.3f  [%.3f, %.3f]", results$pearson_r, results$lower_95, results$upper_95)
  label_width <- max(strwidth(labels, font = 2) + strwidth(values))
  size <- min(0.85, 0.94 * diff(limits) / label_width)
  text(limits[1], y + 0.26, labels, adj = 0, col = colours, font = 2, cex = size)
  text(limits[2], y + 0.26, values, adj = 1, col = "grey25", cex = size)
}

plot_robustness(robustness)
