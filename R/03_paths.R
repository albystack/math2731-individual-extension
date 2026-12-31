# 3. Compare the recorded path with random orders of the same dots.

# The import checks ensure that each round is already in tap order.
mean_step <- function(d) {
  mean(sqrt(diff(d$x)^2 + diff(d$y)^2))
}

# In a random ordering, any pair of taps is adjacent with probability 2/n.
# The expected step is therefore the mean distance over all unordered pairs.
expected_step <- function(d) {
  mean(dist(d[c("x", "y")]))
}

# Conditional variance of the mean step for one randomly ordered round.
step_variance <- function(d) {
  n <- nrow(d)
  w <- as.matrix(dist(d[c("x", "y")]))
  w <- w - mean(w[upper.tri(w)])
  diag(w) <- 0

  # For two distinct pairs, the chance both are consecutive is 2/(n(n-1))
  # if they share a tap and 4/(n(n-1)) otherwise. Grouping the cross terms
  # by their shared tap gives the variance of the centred path length.
  path_var <- (sum(w^2) - 2 * sum(rowSums(w)^2) / (n - 1)) / n
  path_var / (n - 1)^2
}

round_paths <- round_spacing[c("session", "round", "mode")]
round_paths$observed_step <- vapply(rounds, mean_step, numeric(1))
round_paths$expected_step <- vapply(rounds, expected_step, numeric(1))

# A negative gap means shorter steps than expected under random ordering.
round_paths$step_gap <- round_paths$observed_step - round_paths$expected_step
session_gap <- with(round_paths, tapply(step_gap, session, mean))

# Under the conditional null the rounds are shuffled independently. Subtracting
# each fixed expectation changes the mean of a step, but leaves its variance.
round_variances <- vapply(rounds, step_variance, numeric(1))
order_null_sd <- sqrt(sum(round_variances)) / length(rounds)

set.seed(2731)
selected_sessions <- sample(session_ids, 4)

cat(sprintf("\nMean step: %.4f observed, %.4f under random ordering\n",
            mean(round_paths$observed_step), mean(round_paths$expected_step)))
cat(sprintf("Shorter steps than expected: %d of %d sessions\n",
            sum(session_gap < 0), n_sessions))
