# Run from the project root. This checks the published results without writing any files.
snapshot <- read.csv("summary.csv")
stopifnot(!anyDuplicated(snapshot$metric))
saved <- setNames(snapshot$value, snapshot$metric)
check <- function(name, value) {
  if (!isTRUE(all.equal(as.numeric(saved[name]), as.numeric(value), tolerance = 1e-10))) {
    stop("Check ", name, " in summary.csv and rerun analysis.R", call. = FALSE)
  }
}

data_dir <- "results"
source("R/01_import.R")
source("R/02_spatial.R")
source("R/03_paths.R")
check("sessions", n_sessions)
check("rounds", length(rounds))
check("taps", nrow(data))
check("spacing_difference", mean(nn_difference))
check("spacing_lower_95", spacing_ci[1])
check("spacing_upper_95", spacing_ci[2])
check("mean_gap", mean(session_gap))

# All six labelled orders of three taps, two at the same location.
toy <- data.frame(x = c(0, 0, 1), y = c(0, 0, 0))
orders <- rbind(c(1,2,3), c(1,3,2), c(2,1,3), c(2,3,1), c(3,1,2), c(3,2,1))
steps <- apply(orders, 1, function(i) mean_step(toy[i, ]))
stopifnot(abs(mean_nearest(toy) - 1/3) < 1e-12,
          abs(mean(steps) - expected_step(toy)) < 1e-12)

# Use the least-squares deletion identity to check all held-out errors
# independently of the refitting loop in R/07_prediction.R.
pairs <- with(round_paths, tapply(step_gap, list(session, mode), mean))
V <- pairs[, "visible"]
H <- pairs[, "hidden"]
fit <- lm(H ~ V)
regression <- residuals(fit) / (1 - hatvalues(fit))
direct <- H - V
baseline <- H - (sum(H) - H) / (n_sessions - 1)
rmse <- function(errors) sqrt(mean(errors^2))
check("pearson", cor(V, H))
check("step_gap_difference", mean(V - H))
check("baseline_rmse", rmse(baseline))
check("model_rmse", rmse(regression))
check("direct_rmse", rmse(direct))
check("direct_beats_model", sum(abs(direct) < abs(regression)))
cat("Spacing, path and prediction checks passed.\n")
