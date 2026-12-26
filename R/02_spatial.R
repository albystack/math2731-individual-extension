# 2. Where do people place the dots?

# A uniform point in the unit square has mean distance 1/6 to the nearest edge.
data$edge_distance <- with(data, pmin(x, 1 - x, y, 1 - y))
expected_edge <- 1 / 6
observed_edge <- mean(data$edge_distance)
session_edge <- tapply(data$edge_distance, data$session, mean)
edge_by_mode <- with(data, tapply(edge_distance, list(session, mode), mean))
edge_difference <- edge_by_mode[, "visible"] - edge_by_mode[, "hidden"]

# Exclude a tap's distance to itself. Two taps at the same position still count.
mean_nearest <- function(d) {
  distances <- as.matrix(dist(d[c("x", "y")]))
  diag(distances) <- Inf
  mean(apply(distances, 1, min))
}

rounds <- split(data, list(data$session, data$round), drop = TRUE)
round_spacing <- do.call(rbind, lapply(rounds, function(d) {
  data.frame(session = d$session[1], round = d$round[1],
             mode = d$mode[1], mean_nn = mean_nearest(d))
}))
rownames(round_spacing) <- NULL

# Average the four rounds of each mode before comparing the two scores.
nn_by_mode <- with(round_spacing, tapply(mean_nn, list(session, mode), mean))
nn_difference <- nn_by_mode[, "visible"] - nn_by_mode[, "hidden"]
mean_nn_visible <- mean(nn_by_mode[, "visible"])
mean_nn_hidden <- mean(nn_by_mode[, "hidden"])
nn_percentage <- 100 * (mean_nn_visible - mean_nn_hidden) / mean_nn_hidden

cat(sprintf("\nMean edge distance: %.4f (uniform %.4f)\n", observed_edge, expected_edge))
cat(sprintf("Mean spacing: %.4f visible, %.4f hidden (%+.2f%%)\n",
            mean_nn_visible, mean_nn_hidden, nn_percentage))
cat(sprintf("Greater spacing with visible dots: %d of %d sessions\n",
            sum(nn_difference > 0), n_sessions))
