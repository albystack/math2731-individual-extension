# 4. Monte Carlo permutation testing ---------------------------

# 4.1 Single-round permutation test

# Set seed for reproducibility
set.seed(273104)

# Number of Monte Carlo simulations
B <- 9999

# Select second example from previous trajectory plots
example_round <- subset(data, session == selected_sessions[2] & round == 1)

# Calculate observed and expected statistics
T_obs <- mean_step(example_round)
T_exp <- expected_step(example_round)

# Calculate observed deviation
G_obs <- T_obs - T_exp

# Permute coordinate pairs together. Calling mean_step() here would
# sort by tap and undo the shuffle.
permuted_step <- function(d) {

  # Randomly permute the observation indices
  index <- sample.int(nrow(d))

  # Reorder coordinates using the same permutation
  x <- d$x[index]
  y <- d$y[index]

  # Calculate mean consecutive distance
  mean(sqrt(diff(x)^2 + diff(y)^2))
}

# Generate the simulated null distribution
T_sim <- replicate(B, permuted_step(example_round))

# Calculate simulated deviations
G_sim <- T_sim - T_exp

# Compare theoretical and simulated expectations
cat("Observed mean step:", round(T_obs, 4), "\n")
cat("Theoretical expected mean step:", round(T_exp, 4), "\n")
cat("Simulated mean step:", round(mean(T_sim), 4), "\n")
cat("Simulated standard deviation:", round(sd(T_sim), 4), "\n")
cat("Observed deviation:", round(G_obs, 4), "\n")

# Count simulations at least as extreme as observed
extreme <- sum(abs(G_sim) >= abs(G_obs) - 1e-12)

# Count the observed arrangement once for the two-sided Monte Carlo test.
p_value <- (extreme + 1) / (B + 1)

# Display results
cat("Number of simulations:", B, "\n")
cat("Extreme simulations:", extreme, "\n")
cat("Monte Carlo p-value:", p_value, "\n")

# Determine symmetric horizontal axis limits
limit <- 1.1 * max(abs(c(G_sim, G_obs)))

# Plot simulated null distribution
hist(
  G_sim,
  breaks = 45,
  probability = TRUE,
  xlim = c(-limit, limit),
  col = "lightsteelblue",
  border = "white",
  main = "Monte Carlo permutation test",
  xlab = "Deviation from expected mean step",
  ylab = "Probability density"
)

# Add theoretical expectation
abline(v = 0, col = "black", lwd = 2, lty = 2)

# Add observed deviation
abline(v = G_obs, col = "red", lwd = 2.5)

# Add equally extreme opposite deviation
abline(v = -G_obs, col = "red", lwd = 2, lty = 2)

# Add legend
legend(
  "topright",
  legend = c(
    "Expected deviation",
    "Observed deviation",
    "Opposite threshold"
  ),
  col = c("black", "red", "red"),
  lty = c(2, 1, 2),
  lwd = c(2, 2.5, 2),
  bty = "n",
  cex = 0.8
)

# 4.2 Global Monte Carlo permutation test ---------------------

# Set seed for reproducibility
set.seed(273105)

# Number of simulations
B <- 9999

# Number of sessions and rounds
n_sessions <- length(session_ids)
n_rounds <- length(rounds)

# Verify experimental structure
stopifnot(
  n_rounds == 8 * n_sessions,
  all(table(round_paths$session) == 8)
)

# Calculate observed global test statistic
G_global_obs <- mean(session_gap)

# Initialise vector for simulated statistics
G_global_sim <- numeric(B)

# Simulate random orderings for a single round
simulate_round <- function(d, B) {

  # Number of taps
  n <- nrow(d)

  # Precompute pairwise distance matrix
  D <- as.matrix(dist(d[, c("x", "y")]))

  # Calculate exact expected mean step
  expected <- mean(D[upper.tri(D)])

  # Each column is one independently shuffled order of this round.
  permutations <- replicate(B, sample.int(n))

  # Identify consecutive pairs in each permutation
  from <- as.vector(permutations[-n, ])
  to <- as.vector(permutations[-1, ])

  # Retrieve distances from the distance matrix
  steps <- D[cbind(from, to)]

  # Arrange distances into one column per simulation
  step_matrix <- matrix(steps, nrow = n - 1)

  # Return simulated deviations
  return(colMeans(step_matrix) - expected)
}

# Record computation time
start_time <- Sys.time()

# Independently permute every experimental round
for (i in seq_along(rounds)) {

  # Generate simulated deviations for this round
  simulated_gaps <- simulate_round(rounds[[i]], B)

  # Accumulate simulated deviations
  G_global_sim <- G_global_sim + simulated_gaps

  # Display progress
  if (i %% 25 == 0 || i == n_rounds) {
    cat("Completed", i, "of", n_rounds, "rounds\n")
  }
}

# All sessions contribute eight rounds, so each has the same weight.
G_global_sim <- G_global_sim / n_rounds

# Record computation time
end_time <- Sys.time()

cat("Computation time:",
    round(as.numeric(difftime(
      end_time, start_time, units = "secs"
    )), 2), "seconds\n")

# Count simulated statistics at least as extreme as observed
global_extreme <- sum(abs(G_global_sim) >= abs(G_global_obs) - 1e-12)

# Count the observed arrangement once for the two-sided Monte Carlo test.
global_p_value <- (global_extreme + 1) / (B + 1)

# Calculate central 95% interval under the null hypothesis
null_interval <- quantile(G_global_sim, probs = c(0.025, 0.975))

# Display results
cat("\nGlobal Monte Carlo permutation test\n")
cat("Number of sessions:", n_sessions, "\n")
cat("Number of rounds:", n_rounds, "\n")
cat("Total permutations:", B * n_rounds, "\n")
cat("Observed global deviation:", round(G_global_obs, 6), "\n")
cat("Simulated mean deviation:", round(mean(G_global_sim), 6), "\n")
cat("Simulated standard deviation:", round(sd(G_global_sim), 6), "\n")
cat("Extreme simulations:", global_extreme, "\n")
cat("Global Monte Carlo p-value:", global_p_value, "\n")
cat("95% null interval:\n")
print(null_interval)

# Determine horizontal axis limits
global_limit <- 1.1 * max(
  abs(c(G_global_sim, G_global_obs))
)

# Plot global null distribution
hist(
  G_global_sim,
  breaks = 50,
  probability = TRUE,
  xlim = c(-global_limit, global_limit),
  col = "lightsteelblue",
  border = "white",
  main = "Global Monte Carlo permutation test",
  xlab = "Mean deviation from random ordering",
  ylab = "Probability density"
)

# Add theoretical expectation
abline(v = 0, col = "black", lwd = 2, lty = 2)

# Add observed statistic
abline(v = G_global_obs, col = "red", lwd = 2.5)

# Add central 95% null interval
abline(v = null_interval, col = "darkgreen", lwd = 2, lty = 3)

# Add legend
legend(
  "topright",
  legend = c(
    "Expected deviation",
    "Observed deviation",
    "95% null interval"
  ),
  col = c("black", "red", "darkgreen"),
  lty = c(2, 1, 3),
  lwd = c(2, 2.5, 2),
  bty = "n",
  cex = 0.8
)
