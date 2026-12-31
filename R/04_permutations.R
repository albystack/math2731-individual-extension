# 4. Would random tap orders produce a gap this large?

# Count both tails, including ties up to rounding error. The observed
# arrangement contributes once to both the numerator and denominator.
permutation_test <- function(simulated, observed) {
  extreme <- sum(abs(simulated) >= abs(observed) - 1e-12)
  list(extreme = extreme, p = (extreme + 1) / (length(simulated) + 1))
}

# Start with the second path in the figure. Shuffle whole (x, y) pairs.
set.seed(273104)
B <- 9999
example_round <- subset(data, session == selected_sessions[2] & round == 1)
T_obs <- mean_step(example_round)
T_exp <- expected_step(example_round)
G_obs <- T_obs - T_exp
T_sim <- replicate(B, mean_step(example_round[sample.int(nrow(example_round)), ]))
G_sim <- T_sim - T_exp
p_value <- permutation_test(G_sim, G_obs)$p

# Compute the distances once per round. Each column represents one shuffle.
simulate_round <- function(d, B) {
  n <- nrow(d)
  distances <- as.matrix(dist(d[c("x", "y")]))
  expected <- mean(distances[upper.tri(distances)])
  orders <- replicate(B, sample.int(n))

  from <- as.vector(orders[-n, ])
  to <- as.vector(orders[-1, ])
  steps <- matrix(distances[cbind(from, to)], nrow = n - 1)
  colMeans(steps) - expected
}

# Shuffle each round independently. Every session contributes eight rounds.
set.seed(273105)
n_rounds <- length(rounds)
G_global_obs <- mean(session_gap)
G_global_sim <- numeric(B)
cat(sprintf("\nSimulating %d random orders for each of %d rounds...\n", B, n_rounds))
for (d in rounds) {
  G_global_sim <- G_global_sim + simulate_round(d, B)
}
G_global_sim <- G_global_sim / n_rounds
order_test <- permutation_test(G_global_sim, G_global_obs)
global_extreme <- order_test$extreme
global_p_value <- order_test$p
null_interval <- quantile(G_global_sim, c(0.025, 0.975))

cat(sprintf("Example round: gap %.4f, p = %g\n", G_obs, p_value))
cat(sprintf("All rounds: mean gap %.4f, p = %g\n", G_global_obs, global_p_value))
