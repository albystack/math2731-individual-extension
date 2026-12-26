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

round_paths <- round_spacing[c("session", "round", "mode")]
round_paths$observed_step <- vapply(rounds, mean_step, numeric(1))
round_paths$expected_step <- vapply(rounds, expected_step, numeric(1))

# A negative gap means shorter steps than expected under random ordering.
round_paths$step_gap <- round_paths$observed_step - round_paths$expected_step
session_gap <- with(round_paths, tapply(step_gap, session, mean))

set.seed(2731)
selected_sessions <- sample(session_ids, 4)
first_rounds <- subset(round_paths, round == 1)
example_paths <- first_rounds[match(selected_sessions, first_rounds$session), ]

cat(sprintf("\nMean step: %.4f observed, %.4f under random ordering\n",
            mean(round_paths$observed_step), mean(round_paths$expected_step)))
cat(sprintf("Shorter steps than expected: %d of %d sessions\n",
            sum(session_gap < 0), n_sessions))
