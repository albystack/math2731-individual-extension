# 3. Sequential dependence ------------------------------------

# 3.1 Mean consecutive distance

# Function to calculate mean consecutive distance
mean_step <- function(d) {

  # Ensure observations are ordered chronologically
  d <- d[order(d$tap), ]

  # Calculate differences between consecutive coordinates
  dx <- diff(d$x)
  dy <- diff(d$y)

  # Calculate Euclidean distances between consecutive taps
  distances <- sqrt(dx^2 + dy^2)

  # Return mean consecutive distance
  return(mean(distances))
}

# 3.2 Trajectories from four first rounds

# Set seed for reproducibility
set.seed(2731)

# Randomly select four sessions
selected_sessions <- sample(session_ids, 4)

# Configure plotting region
old_par <- par(mfrow = c(2, 2), pty = "s", mar = c(3, 3, 3, 1))

# Plot the first round of each selected session
for (i in seq_along(selected_sessions)) {

  # Extract observations
  d <- subset(data, session == selected_sessions[i] & round == 1)

  # Order observations chronologically
  d <- d[order(d$tap), ]

  # Plot trajectory
  plot(
    d$x, d$y,
    type = "l",
    xlim = c(0, 1),
    ylim = c(1, 0),
    xaxs = "i",
    yaxs = "i",
    asp = 1,
    col = "grey60",
    lwd = 1.2,
    xlab = "",
    ylab = "",
    main = paste("Session", i, "-", d$mode[1])
  )

  # Plot individual taps
  points(d$x, d$y, pch = 19, col = "steelblue", cex = 0.9)

  # Highlight first tap in green
  points(d$x[1], d$y[1], pch = 19, col = "darkgreen", cex = 1.5)

  # Highlight final tap in red
  points(d$x[nrow(d)], d$y[nrow(d)], pch = 19, col = "red", cex = 1.5)

  # Display mean consecutive distance
  mtext(paste("Mean step =", round(mean_step(d), 4)), side = 1, line = 2, cex = 0.8)
}

# Restore previous plotting settings
par(old_par)

# Calculate mean consecutive distance for each round
round_paths <- do.call(rbind, lapply(rounds, function(d) {

  data.frame(
    session = d$session[1],
    round = d$round[1],
    mode = d$mode[1],
    observed_step = mean_step(d)
  )

}))

# Reset row numbers
rownames(round_paths) <- NULL

# Display descriptive statistics
print(summary(round_paths$observed_step))

cat("Overall mean consecutive distance:", round(mean(round_paths$observed_step), 4), "\n")
cat("Standard deviation:", round(sd(round_paths$observed_step), 4), "\n")

# 3.3 Expected mean consecutive distance -----------------------
# A given pair of labelled taps is adjacent in a random order with
# probability 2/n. The expected step is the mean over all n(n-1)/2 pairs.

# Calculate exact expectation under random ordering
expected_step <- function(d) {

  # Extract coordinates
  coordinates <- d[, c("x", "y")]

  # Calculate all unordered pairwise distances
  distances <- dist(coordinates)

  # Return theoretical expected mean step
  return(mean(distances))
}

# Calculate expected mean step for every round
round_paths$expected_step <- sapply(rounds, expected_step)

# A negative gap means shorter steps than a random order of these points.
round_paths$step_gap <- round_paths$observed_step -
                       round_paths$expected_step

# Display overall descriptive statistics
cat("Overall observed mean step:", round(mean(round_paths$observed_step), 4), "\n")
cat("Overall expected mean step:", round(mean(round_paths$expected_step), 4), "\n")
cat("Mean deviation from expectation:", round(mean(round_paths$step_gap), 4), "\n")

# Calculate average deviation for each session
session_gap <- with(
  round_paths,
  tapply(step_gap, session, mean)
)

# Count sessions exhibiting shorter and longer movements
cat("Sessions with shorter movements:", sum(session_gap < 0), "\n")
cat("Sessions with longer movements:", sum(session_gap > 0), "\n")

# Display distribution of session deviations
print(summary(session_gap))

# Extract the first round of each selected session
example_paths <- subset(round_paths, round == 1)

# Match the order used in the trajectory plots
example_paths <- example_paths[
  match(selected_sessions, example_paths$session),
]

# Display observed and expected distances
print(data.frame(
  Session = seq_along(selected_sessions),
  Mode = example_paths$mode,
  Observed = round(example_paths$observed_step, 4),
  Expected = round(example_paths$expected_step, 4),
  Gap = round(example_paths$step_gap, 4)
))
