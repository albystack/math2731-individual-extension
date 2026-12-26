# 1. Data import and validation

# Directory containing participant CSV files
data_dir <- "results"

# Identify all CSV files
files <- list.files(
  path = data_dir,
  pattern = "\\.csv$",
  full.names = TRUE,
  ignore.case = TRUE
)

# Check that data files exist
if (length(files) == 0) {
  stop("No participant CSV files found.")
}

# Read each participant's data
participants <- lapply(files, read.csv, stringsAsFactors = FALSE)

# Combine all observations into a single data frame
data <- do.call(rbind, participants)

# Reset row numbers
rownames(data) <- NULL

# Inspect the imported dataset
head(data)
str(data)

# Initial dataset summary
cat("Number of files:", length(files), "\n")
cat("Unique sessions:", length(unique(data$session)), "\n")
cat("Total observations:", nrow(data), "\n")
cat("Total variables:", ncol(data), "\n")

# 1.3 Data validation ------------------------------------------

# Function to validate an individual experiment
validate_session <- function(d, file) {

  # Check for missing values
  if (anyNA(d)) {
    stop("Missing values detected in ", basename(file))
  }

  # Check number of observations
  if (nrow(d) != 160) {
    stop("Incorrect number of observations in ", basename(file))
  }

  # Check for a single session identifier
  if (length(unique(d$session)) != 1) {
    stop("Multiple session identifiers in ", basename(file))
  }

  # Check round structure
  if (!all(d$round == rep(1:8, each = 20))) {
    stop("Invalid round structure in ", basename(file))
  }

  # Check tap sequence
  if (!all(d$tap == rep(1:20, times = 8))) {
    stop("Invalid tap sequence in ", basename(file))
  }

  # Check experimental conditions
  modes <- d$mode[seq(1, 160, by = 20)]

  if (sum(modes == "visible") != 4 ||
      sum(modes == "hidden") != 4 ||
      !all(d$mode == rep(modes, each = 20))) {
    stop("Invalid experimental conditions in ", basename(file))
  }

  # Check coordinate boundaries
  if (!is.numeric(d$x) || !is.numeric(d$y) ||
      any(d$x < 0 | d$x > 1 | d$y < 0 | d$y > 1)) {
    stop("Invalid coordinates in ", basename(file))
  }
}

# Apply validation to every experiment
for (i in seq_along(participants)) {
  validate_session(participants[[i]], files[i])
}

# Extract individual session identifiers
session_ids <- sapply(participants, function(d) d$session[1])

# Check for duplicate session identifiers
if (anyDuplicated(session_ids)) {
  stop("Duplicate session identifiers detected.")
}

# Check for identical coordinate sequences
paths <- lapply(participants, function(d) c(d$x, d$y))

if (anyDuplicated(paths)) {
  stop("Identical coordinate sequences detected.")
}

cat("All experiments passed validation.\n")

# Identify repeated coordinates within each round
repeated <- duplicated(data[c("session", "round", "x", "y")])

# Summarise repeated observations
cat("Repeated coordinates:", sum(repeated), "\n")

cat("Sessions containing repeated coordinates:",
    length(unique(data$session[repeated])), "\n")

cat("Percentage of repeated coordinates:",
    round(100 * mean(repeated), 2), "%\n")

# Distribution of repeated coordinates across sessions
repeats_per_session <- tapply(repeated, data$session, sum)

# Display the frequency distribution of repeated coordinates
print(table(repeats_per_session))

# 2. Exploratory data analysis ---------------------------------

# 2.1 Spatial distribution of taps

# Set square plotting region
old_par <- par(pty = "s")

# Plot all recorded tap locations
plot(
  data$x, data$y,
  xlim = c(0, 1),
  ylim = c(1, 0),
  xaxs = "i",
  yaxs = "i",
  asp = 1,
  pch = 16,
  cex = 0.5,
  col = rgb(0.1, 0.3, 0.6, alpha = 0.25),
  xlab = "Horizontal position",
  ylab = "Vertical position",
  main = "Spatial distribution of recorded taps",
  sub = paste(nrow(data), "taps across",
              length(session_ids), "sessions")
)

# Restore previous plotting settings
par(old_par)

# 2.2 Distance from the nearest edge

# Calculate the distance of each tap from its nearest edge
data$edge_distance <- pmin(
  data$x,
  1 - data$x,
  data$y,
  1 - data$y
)

# Theoretical expectation under uniform randomness
expected_edge <- 1 / 6

# Observed mean distance
observed_edge <- mean(data$edge_distance)

# Percentage difference from theoretical expectation
percentage_difference <- 100 * (
  (observed_edge - expected_edge) / expected_edge
)

# Calculate mean edge distance for each session
session_edge <- tapply(
  data$edge_distance,
  data$session,
  mean
)

# Display results
cat("Theoretical mean edge distance:",
    round(expected_edge, 4), "\n")

cat("Observed mean edge distance:",
    round(observed_edge, 4), "\n")

cat("Percentage difference:",
    round(percentage_difference, 2), "%\n")

cat("Sessions exceeding theoretical expectation:",
    sum(session_edge > expected_edge),
    "out of", length(session_edge), "\n")

# 2.3 Visible vs hidden spatial distributions

# Separate observations by experimental condition
visible <- subset(data, mode == "visible")
hidden <- subset(data, mode == "hidden")

# Configure two side-by-side square plots
old_par <- par(
  mfrow = c(1, 2),
  pty = "s",
  mar = c(4, 4, 3, 1)
)

# Function to plot spatial distributions
plot_distribution <- function(d, title, colour) {

  plot(
    d$x, d$y,
    xlim = c(0, 1),
    ylim = c(1, 0),
    xaxs = "i",
    yaxs = "i",
    asp = 1,
    pch = 16,
    cex = 0.5,
    col = colour,
    xlab = "Horizontal position",
    ylab = "Vertical position",
    main = title
  )
}

# Visible condition
plot_distribution(
  visible,
  "Visible dots",
  rgb(0.1, 0.3, 0.6, alpha = 0.3)
)

# Hidden condition
plot_distribution(
  hidden,
  "Hidden dots",
  rgb(0.8, 0.2, 0.1, alpha = 0.3)
)

# Restore previous plotting settings
par(old_par)

# Calculate mean edge distance by session and condition
edge_by_mode <- with(
  data,
  tapply(edge_distance, list(session, mode), mean)
)

# Calculate paired differences
edge_difference <- edge_by_mode[, "visible"] -
                   edge_by_mode[, "hidden"]

# Display descriptive statistics
cat("Mean edge distance (visible):",
    round(mean(edge_by_mode[, "visible"]), 4), "\n")

cat("Mean edge distance (hidden):",
    round(mean(edge_by_mode[, "hidden"]), 4), "\n")

cat("Mean paired difference:",
    round(mean(edge_difference), 4), "\n")

cat("Standard deviation of paired differences:",
    round(sd(edge_difference), 4), "\n")

cat("Sessions with greater visible edge distance:",
    sum(edge_difference > 0),
    "out of", length(edge_difference), "\n")

    # 2.4 Nearest-neighbour distances ------------------------------

# Function to calculate mean nearest-neighbour distance
mean_nearest <- function(d) {

  # Extract coordinates
  coordinates <- d[, c("x", "y")]

  # Construct Euclidean distance matrix
  distances <- as.matrix(dist(coordinates))

  # Exclude distances from points to themselves
  diag(distances) <- Inf

  # Identify nearest neighbour of each point
  nearest <- apply(distances, 1, min)

  # Return mean nearest-neighbour distance
  return(mean(nearest))
}

# Separate observations by session and round
rounds <- split(
  data,
  list(data$session, data$round),
  drop = TRUE
)

# Calculate mean nearest-neighbour distance for each round
round_spacing <- do.call(rbind, lapply(rounds, function(d) {

  data.frame(
    session = d$session[1],
    round = d$round[1],
    mode = d$mode[1],
    mean_nn = mean_nearest(d)
  )

}))

# Reset row numbers
rownames(round_spacing) <- NULL

# Inspect results
print(head(round_spacing))

# Verify number of rounds
cat("Total rounds analysed:", nrow(round_spacing), "\n")

# Calculate mean nearest-neighbour distance by condition
nn_by_mode <- with(
  round_spacing,
  tapply(mean_nn, list(session, mode), mean)
)

# Calculate paired differences
nn_difference <- nn_by_mode[, "visible"] -
                 nn_by_mode[, "hidden"]

# Calculate overall means
mean_nn_visible <- mean(nn_by_mode[, "visible"])
mean_nn_hidden <- mean(nn_by_mode[, "hidden"])

# Calculate percentage difference
nn_percentage <- 100 * (
  (mean_nn_visible - mean_nn_hidden) / mean_nn_hidden
)

# Display descriptive statistics
cat("Mean nearest-neighbour distance (visible):",
    round(mean_nn_visible, 4), "\n")

cat("Mean nearest-neighbour distance (hidden):",
    round(mean_nn_hidden, 4), "\n")

cat("Mean paired difference:",
    round(mean(nn_difference), 4), "\n")

cat("Standard deviation of paired differences:",
    round(sd(nn_difference), 4), "\n")

cat("Percentage difference:",
    round(nn_percentage, 2), "%\n")

cat("Sessions with greater visible spacing:",
    sum(nn_difference > 0),
    "out of", length(nn_difference), "\n")

    # Determine common axis limits
limits <- c(0, max(nn_by_mode) * 1.1)

# Set square plotting region
old_par <- par(pty = "s")

# Plot paired nearest-neighbour distances
plot(
  nn_by_mode[, "hidden"],
  nn_by_mode[, "visible"],
  xlim = limits,
  ylim = limits,
  asp = 1,
  pch = 19,
  cex = 1.2,
  col = rgb(0.1, 0.3, 0.6, alpha = 0.75),
  xlab = "Mean nearest-neighbour distance (hidden)",
  ylab = "Mean nearest-neighbour distance (visible)",
  main = "Effect of visibility on dot spacing"
)

# Add line of equality
abline(a = 0, b = 1, col = "red", lty = 2, lwd = 2)

# Restore previous plotting settings
par(old_par)
# 2.4.5 Sensitivity analysis excluding repeated coordinates

# Identify sessions without repeated coordinates
valid_sessions <- names(repeats_per_session)[
  repeats_per_session == 0
]

# Restrict analysis to these sessions
nn_filtered <- nn_by_mode[valid_sessions, , drop = FALSE]

# Calculate paired differences
nn_diff_filtered <- nn_filtered[, "visible"] -
                    nn_filtered[, "hidden"]

# Calculate percentage difference
nn_percentage_filtered <- 100 * (
  mean(nn_diff_filtered) / mean(nn_filtered[, "hidden"])
)

# Display sensitivity analysis results
cat("Sessions retained:", nrow(nn_filtered), "\n")

cat("Filtered mean paired difference:",
    round(mean(nn_diff_filtered), 4), "\n")

cat("Filtered percentage difference:",
    round(nn_percentage_filtered, 2), "%\n")

cat("Sessions with greater visible spacing:",
    sum(nn_diff_filtered > 0),
    "out of", nrow(nn_filtered), "\n")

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

# 3.1.2 Visualisation of individual trajectories

# Set seed for reproducibility
set.seed(2731)

# Randomly select four sessions
selected_sessions <- sample(session_ids, 4)

# Configure plotting region
old_par <- par(
  mfrow = c(2, 2),
  pty = "s",
  mar = c(3, 3, 3, 1)
)

# Plot the first round of each selected session
for (i in seq_along(selected_sessions)) {

  # Extract observations
  d <- subset(
    data,
    session == selected_sessions[i] & round == 1
  )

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
  points(
    d$x, d$y,
    pch = 19,
    col = "steelblue",
    cex = 0.9
  )

  # Highlight first tap in green
  points(
    d$x[1], d$y[1],
    pch = 19,
    col = "darkgreen",
    cex = 1.5
  )

  # Highlight final tap in red
  points(
    d$x[nrow(d)], d$y[nrow(d)],
    pch = 19,
    col = "red",
    cex = 1.5
  )

  # Display mean consecutive distance
  mtext(
    paste("Mean step =", round(mean_step(d), 4)),
    side = 1,
    line = 2,
    cex = 0.8
  )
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

cat("Overall mean consecutive distance:",
    round(mean(round_paths$observed_step), 4), "\n")

cat("Standard deviation:",
    round(sd(round_paths$observed_step), 4), "\n")

    # 3.2 Expected mean consecutive distance -----------------------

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

# Calculate deviation from theoretical expectation
round_paths$step_gap <- round_paths$observed_step -
                       round_paths$expected_step

                       # Display overall descriptive statistics
cat("Overall observed mean step:",
    round(mean(round_paths$observed_step), 4), "\n")

cat("Overall expected mean step:",
    round(mean(round_paths$expected_step), 4), "\n")

cat("Mean deviation from expectation:",
    round(mean(round_paths$step_gap), 4), "\n")

# Calculate average deviation for each session
session_gap <- with(
  round_paths,
  tapply(step_gap, session, mean)
)

# Count sessions exhibiting shorter and longer movements
cat("Sessions with shorter movements:",
    sum(session_gap < 0), "\n")

cat("Sessions with longer movements:",
    sum(session_gap > 0), "\n")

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

# 4. Monte Carlo permutation testing ---------------------------

# 4.1 Single-round permutation test

# Set seed for reproducibility
set.seed(273104)

# Number of Monte Carlo simulations
B <- 9999

# Select second example from previous trajectory plots
example_round <- subset(
  data,
  session == selected_sessions[2] & round == 1
)

# Calculate observed and expected statistics
T_obs <- mean_step(example_round)
T_exp <- expected_step(example_round)

# Calculate observed deviation
G_obs <- T_obs - T_exp

# Function to calculate mean step under random ordering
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
cat("Observed mean step:",
    round(T_obs, 4), "\n")

cat("Theoretical expected mean step:",
    round(T_exp, 4), "\n")

cat("Simulated mean step:",
    round(mean(T_sim), 4), "\n")

cat("Simulated standard deviation:",
    round(sd(T_sim), 4), "\n")

cat("Observed deviation:",
    round(G_obs, 4), "\n")

    # Count simulations at least as extreme as observed
extreme <- sum(abs(G_sim) >= abs(G_obs) - 1e-12)

# Calculate two-sided Monte Carlo p-value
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
abline(
  v = 0,
  col = "black",
  lwd = 2,
  lty = 2
)

# Add observed deviation
abline(
  v = G_obs,
  col = "red",
  lwd = 2.5
)

# Add equally extreme opposite deviation
abline(
  v = -G_obs,
  col = "red",
  lwd = 2,
  lty = 2
)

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
# 4.5 Global Monte Carlo permutation test ---------------------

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

  # Generate B independent random permutations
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

# Calculate average deviation across all rounds
G_global_sim <- G_global_sim / n_rounds

# Record computation time
end_time <- Sys.time()

cat("Computation time:",
    round(as.numeric(difftime(
      end_time, start_time, units = "secs"
    )), 2), "seconds\n")

    # Count simulated statistics at least as extreme as observed
global_extreme <- sum(
  abs(G_global_sim) >= abs(G_global_obs) - 1e-12
)

# Calculate two-sided Monte Carlo p-value
global_p_value <- (global_extreme + 1) / (B + 1)

# Calculate central 95% interval under the null hypothesis
null_interval <- quantile(
  G_global_sim,
  probs = c(0.025, 0.975)
)

# Display results
cat("\nGlobal Monte Carlo permutation test\n")

cat("Number of sessions:", n_sessions, "\n")

cat("Number of rounds:", n_rounds, "\n")

cat("Total permutations:", B * n_rounds, "\n")

cat("Observed global deviation:",
    round(G_global_obs, 6), "\n")

cat("Simulated mean deviation:",
    round(mean(G_global_sim), 6), "\n")

cat("Simulated standard deviation:",
    round(sd(G_global_sim), 6), "\n")

cat("Extreme simulations:", global_extreme, "\n")

cat("Global Monte Carlo p-value:",
    global_p_value, "\n")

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

# 5. Does randomness have a fingerprint? -----------------------

# 5.1 Calculate mean sequential deviation by condition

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

cat("Mean visible deviation:",
    round(mean(gap_visible), 4), "\n")

cat("Mean hidden deviation:",
    round(mean(gap_hidden), 4), "\n")

cat("Standard deviation (visible):",
    round(sd(gap_visible), 4), "\n")

cat("Standard deviation (hidden):",
    round(sd(gap_hidden), 4), "\n")

    # 5.2 Correlation analysis

# Pearson correlation coefficient
r_pearson <- cor(
  gap_visible,
  gap_hidden,
  method = "pearson"
)

# Spearman rank correlation coefficient
r_spearman <- cor(
  gap_visible,
  gap_hidden,
  method = "spearman"
)

# Count sessions exhibiting consistent movement preferences
same_direction <- sum(gap_visible * gap_hidden > 0)

# Calculate percentage consistency
consistency <- 100 * same_direction / n_sessions

# Display results
cat("Pearson correlation:",
    round(r_pearson, 4), "\n")

cat("Spearman correlation:",
    round(r_spearman, 4), "\n")

cat("Sessions with consistent movement preferences:",
    same_direction, "out of", n_sessions, "\n")

cat("Percentage consistency:",
    round(consistency, 2), "%\n")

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
abline(
  fingerprint_model,
  col = "firebrick",
  lwd = 2
)

# Plot individual observations
points(
  gap_visible,
  gap_hidden,
  pch = 21,
  bg = "steelblue",
  col = "white",
  cex = 1.6
)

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

  # Randomly permute hidden scores between sessions
  index <- sample.int(n_sessions)

  # Calculate correlation under random pairing
  cor(gap_visible, gap_hidden[index])

})

# Count correlations at least as extreme as observed
cor_extreme <- sum(
  abs(r_sim) >= abs(r_obs) - 1e-12
)

# Calculate two-sided Monte Carlo p-value
cor_p_value <- (cor_extreme + 1) / (B_cor + 1)

# Calculate central 95% null interval
cor_null_interval <- quantile(
  r_sim,
  probs = c(0.025, 0.975)
)

# Display results
cat("\nCorrelation permutation test\n")

cat("Number of sessions:", n_sessions, "\n")

cat("Number of simulations:", B_cor, "\n")

cat("Observed Pearson correlation:",
    round(r_obs, 6), "\n")

cat("Mean simulated correlation:",
    round(mean(r_sim), 6), "\n")

cat("Standard deviation of simulated correlations:",
    round(sd(r_sim), 6), "\n")

cat("Extreme simulations:", cor_extreme, "\n")

cat("Monte Carlo p-value:", cor_p_value, "\n")

cat("95% null interval:\n")
print(cor_null_interval)

# Theoretical standard deviation under random pairing
theoretical_cor_sd <- 1 / sqrt(n_sessions - 1)

# Compare simulated and theoretical standard deviations
cat("Theoretical standard deviation:",
    round(theoretical_cor_sd, 6), "\n")

cat("Simulated standard deviation:",
    round(sd(r_sim), 6), "\n")

# Calculate relative simulation error
cor_sd_error <- 100 * abs(
  sd(r_sim) - theoretical_cor_sd
) / theoretical_cor_sd

cat("Relative simulation error:",
    round(cor_sd_error, 4), "%\n")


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

# Add theoretical normal approximation
curve(
  dnorm(x, mean = 0, sd = theoretical_cor_sd),
  from = -1,
  to = 1,
  add = TRUE,
  col = "navy",
  lwd = 2
)

# Add expected correlation
abline(
  v = 0,
  col = "grey40",
  lwd = 1.5,
  lty = 2
)

# Add observed correlation
abline(
  v = r_obs,
  col = "firebrick",
  lwd = 2.5
)

# Add opposite threshold
abline(
  v = -r_obs,
  col = "firebrick",
  lwd = 2,
  lty = 2
)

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