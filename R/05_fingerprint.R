# 5. Does randomness have a fingerprint? -----------------------

# 5.1 Each session contributes one matched pair of four-round means.

gap_by_mode <- with(
  round_paths,
  tapply(step_gap, list(session, mode), mean)
)

# Extract visible and hidden deviations
gap_visible <- gap_by_mode[, "visible"]
gap_hidden <- gap_by_mode[, "hidden"]

# Verify that every session has both conditions
stopifnot(
  length(gap_visible) == n_sessions,
  length(gap_hidden) == n_sessions,
  !anyNA(gap_by_mode)
)

# Display descriptive statistics
cat("\nIndividual movement preferences\n")
cat("Mean visible deviation:", round(mean(gap_visible), 4), "\n")
cat("Mean hidden deviation:", round(mean(gap_hidden), 4), "\n")
cat("Standard deviation (visible):", round(sd(gap_visible), 4), "\n")
cat("Standard deviation (hidden):", round(sd(gap_hidden), 4), "\n")

# 5.2 Correlation analysis

# Pearson correlation coefficient
r_pearson <- cor(gap_visible, gap_hidden, method = "pearson")

# Spearman rank correlation coefficient
r_spearman <- cor(gap_visible, gap_hidden, method = "spearman")

# Count sessions exhibiting consistent movement preferences
same_direction <- sum(gap_visible * gap_hidden > 0)

# Calculate percentage consistency
consistency <- 100 * same_direction / n_sessions

# Display results
cat("Pearson correlation:", round(r_pearson, 4), "\n")
cat("Spearman correlation:", round(r_spearman, 4), "\n")
cat("Sessions with consistent movement preferences:",
    same_direction, "out of", n_sessions, "\n")

cat("Percentage consistency:", round(consistency, 2), "%\n")

# 5.3 Visualising individual movement preferences

# Determine symmetric axis limits
gap_limit <- 1.15 * max(abs(gap_by_mode))

# Set square plotting region
old_par <- par(pty = "s")

# Create empty plotting region
plot(
  gap_visible,
  gap_hidden,
  type = "n",
  xlim = c(-gap_limit, gap_limit),
  ylim = c(-gap_limit, gap_limit),
  xaxs = "i",
  yaxs = "i",
  asp = 1,
  xlab = "Mean deviation (visible)",
  ylab = "Mean deviation (hidden)",
  main = "Does randomness have a fingerprint?",
  sub = paste(
    "Pearson r =", round(r_pearson, 3),
    "| Sessions =", n_sessions
  )
)

# Add horizontal and vertical reference lines
abline(h = 0, v = 0, col = "grey70", lty = 2)

# Add line of perfect agreement
abline(a = 0, b = 1, col = "grey50", lty = 3, lwd = 1.5)

# Fit linear regression for visualisation
fingerprint_model <- lm(gap_hidden ~ gap_visible)

# Add fitted regression line
abline(fingerprint_model, col = "firebrick", lwd = 2)

# Plot individual observations
points(gap_visible, gap_hidden, pch = 21, bg = "steelblue", col = "white", cex = 1.6)

# Add legend
legend(
  "topleft",
  legend = c(
    "Individual session",
    "Regression line",
    "Perfect agreement"
  ),
  col = c("steelblue", "firebrick", "grey50"),
  pch = c(19, NA, NA),
  lty = c(NA, 1, 3),
  lwd = c(NA, 2, 1.5),
  bty = "n",
  cex = 0.8
)

# Restore previous plotting settings
par(old_par)

# 5.4 Permutation test for individual movement preferences -----

# Set seed for reproducibility
set.seed(273106)

# Number of Monte Carlo simulations
B_cor <- 99999

# Verify that session identifiers are correctly aligned
stopifnot(
  identical(names(gap_visible), names(gap_hidden)),
  sd(gap_visible) > 0,
  sd(gap_hidden) > 0
)

# Observed Pearson correlation
r_obs <- r_pearson

# Generate simulated null distribution
r_sim <- replicate(B_cor, {

  # Keep each score intact. Shuffle the matching between sessions.
  index <- sample.int(n_sessions)

  # Calculate correlation under random pairing
  cor(gap_visible, gap_hidden[index])

})

# Count correlations at least as extreme as observed
cor_extreme <- sum(abs(r_sim) >= abs(r_obs) - 1e-12)

# Calculate two-sided Monte Carlo p-value
cor_p_value <- (cor_extreme + 1) / (B_cor + 1)

# Calculate central 95% null interval
cor_null_interval <- quantile(r_sim, probs = c(0.025, 0.975))

# Display results
cat("\nCorrelation permutation test\n")
cat("Number of sessions:", n_sessions, "\n")
cat("Number of simulations:", B_cor, "\n")
cat("Observed Pearson correlation:", round(r_obs, 6), "\n")
cat("Mean simulated correlation:", round(mean(r_sim), 6), "\n")
cat("Standard deviation of simulated correlations:", round(sd(r_sim), 6), "\n")
cat("Extreme simulations:", cor_extreme, "\n")
cat("Monte Carlo p-value:", cor_p_value, "\n")
cat("95% null interval:\n")
print(cor_null_interval)

# Theoretical standard deviation under random pairing
theoretical_cor_sd <- 1 / sqrt(n_sessions - 1)

# Compare simulated and theoretical standard deviations
cat("Theoretical standard deviation:", round(theoretical_cor_sd, 6), "\n")
cat("Simulated standard deviation:", round(sd(r_sim), 6), "\n")

# Calculate relative simulation error
cor_sd_error <- 100 * abs(
  sd(r_sim) - theoretical_cor_sd
) / theoretical_cor_sd

cat("Relative simulation error:", round(cor_sd_error, 4), "%\n")

# Plot permutation distribution of correlations
hist(
  r_sim,
  breaks = 65,
  probability = TRUE,
  xlim = c(-1, 1),
  col = "lightsteelblue",
  border = "white",
  main = "Permutation test for movement preferences",
  xlab = "Pearson correlation coefficient",
  ylab = "Probability density"
)

# The normal curve is a visual guide. The p-value uses the permutations.
curve(
  dnorm(x, mean = 0, sd = theoretical_cor_sd),
  from = -1,
  to = 1,
  add = TRUE,
  col = "navy",
  lwd = 2
)

# Add expected correlation
abline(v = 0, col = "grey40", lwd = 1.5, lty = 2)

# Add observed correlation
abline(v = r_obs, col = "firebrick", lwd = 2.5)

# Add opposite threshold
abline(v = -r_obs, col = "firebrick", lwd = 2, lty = 2)

# Add legend
legend(
  "topleft",
  legend = c(
    "Normal approximation",
    "Observed correlation",
    "Opposite threshold"
  ),
  col = c("navy", "firebrick", "firebrick"),
  lty = c(1, 1, 2),
  lwd = c(2, 2.5, 2),
  bty = "n",
  cex = 0.75
)
