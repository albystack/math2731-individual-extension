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
data$edge_distance <- pmin(data$x, 1 - data$x, data$y, 1 - data$y)

# Theoretical expectation under uniform randomness
expected_edge <- 1 / 6

# Observed mean distance
observed_edge <- mean(data$edge_distance)

# Percentage difference from theoretical expectation
percentage_difference <- 100 * (
  (observed_edge - expected_edge) / expected_edge
)

# Calculate mean edge distance for each session
session_edge <- tapply(data$edge_distance, data$session, mean)

# Display results
cat("Theoretical mean edge distance:", round(expected_edge, 4), "\n")
cat("Observed mean edge distance:", round(observed_edge, 4), "\n")
cat("Percentage difference:", round(percentage_difference, 2), "%\n")
cat("Sessions exceeding theoretical expectation:",
    sum(session_edge > expected_edge),
    "out of", length(session_edge), "\n")

# 2.3 Visible vs hidden spatial distributions

# Separate observations by experimental condition
visible <- subset(data, mode == "visible")
hidden <- subset(data, mode == "hidden")

# Configure two side-by-side square plots
old_par <- par(mfrow = c(1, 2), pty = "s", mar = c(4, 4, 3, 1))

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
plot_distribution(visible, "Visible dots", rgb(0.1, 0.3, 0.6, alpha = 0.3))

# Hidden condition
plot_distribution(hidden, "Hidden dots", rgb(0.8, 0.2, 0.1, alpha = 0.3))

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
cat("Mean edge distance (visible):", round(mean(edge_by_mode[, "visible"]), 4), "\n")
cat("Mean edge distance (hidden):", round(mean(edge_by_mode[, "hidden"]), 4), "\n")
cat("Mean paired difference:", round(mean(edge_difference), 4), "\n")
cat("Standard deviation of paired differences:", round(sd(edge_difference), 4), "\n")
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

# Never calculate distances between taps from different boards.
# The path analysis in 03_paths.R reuses this split.
rounds <- split(data, list(data$session, data$round), drop = TRUE)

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
cat("Mean nearest-neighbour distance (visible):", round(mean_nn_visible, 4), "\n")
cat("Mean nearest-neighbour distance (hidden):", round(mean_nn_hidden, 4), "\n")
cat("Mean paired difference:", round(mean(nn_difference), 4), "\n")
cat("Standard deviation of paired differences:", round(sd(nn_difference), 4), "\n")
cat("Percentage difference:", round(nn_percentage, 2), "%\n")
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

# 2.5 Sensitivity to exact repeats within a round

# Only the sensitivity analysis uses this subset. Keep the full data for later sections.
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
cat("Filtered mean paired difference:", round(mean(nn_diff_filtered), 4), "\n")
cat("Filtered percentage difference:", round(nn_percentage_filtered, 2), "%\n")
cat("Sessions with greater visible spacing:",
    sum(nn_diff_filtered > 0),
    "out of", nrow(nn_filtered), "\n")
