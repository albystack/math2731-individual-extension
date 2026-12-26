# 7. Can the visible rounds predict the hidden rounds? ------------

# 7.1 Leave out one complete session at a time
# Each row contains two mean step gaps, each based on four rounds.
# The held-out visible score is available for prediction. Its hidden
# score is used only when we measure the error.
leave_one_out <- function(scores) {
  n <- nrow(scores)
  scores$predicted <- rep(NA_real_, n)
  scores$baseline <- rep(NA_real_, n)
  if (n < 3) {
    warning("At least three sessions are needed for leave-one-out regression.")
    return(scores)
  }

  for (i in seq_len(n)) {
    training <- scores[-i, c("visible", "hidden")]
    held_out <- scores[i, "visible", drop = FALSE]

    # Both predictions use the same training sessions.
    scores$baseline[i] <- mean(training$hidden)
    if (sd(training$visible) == 0) {
      # With no variation in the predictor, only the mean is estimable.
      scores$predicted[i] <- scores$baseline[i]
    } else {
      model <- lm(hidden ~ visible, data = training)
      scores$predicted[i] <- predict(model, newdata = held_out)
    }
  }
  scores
}

# Fit the models again within each sensitivity group. The full sample
# is the primary analysis. Both restrictions use taps from both modes.
cv_predictions <- lapply(sensitivity_groups, function(group) {
  scores <- data.frame(visible = gap_visible[group], hidden = gap_hidden[group],
                       row.names = group)
  leave_one_out(scores)
})

# 7.2 Compare predictions with the average from the other sessions
# Pool the squared errors before taking the square root. Both RMSE
# and mean absolute error are measured in fractions of the square's width.
prediction_summary <- function(scores) {
  model_error <- scores$hidden - scores$predicted
  baseline_error <- scores$hidden - scores$baseline
  model_rmse <- sqrt(mean(model_error^2))
  baseline_rmse <- sqrt(mean(baseline_error^2))

  reduction <- NA_real_
  if (is.finite(baseline_rmse) && baseline_rmse > 0) {
    reduction <- 100 * (1 - model_rmse / baseline_rmse)
  }

  data.frame(
    sessions = nrow(scores),
    model_rmse = model_rmse,
    baseline_rmse = baseline_rmse,
    rmse_reduction_pct = reduction,
    model_mae = mean(abs(model_error)),
    baseline_mae = mean(abs(baseline_error)),
    model_closer = sum(abs(model_error) < abs(baseline_error))
  )
}

cv_summary <- do.call(rbind, lapply(cv_predictions, prediction_summary))
stopifnot(identical(cv_summary$sessions, robustness$sessions))

cat("\nLeave-one-out prediction of hidden step gaps\n")
cat("The baseline uses the mean hidden score of the other sessions.\n")
print(round(cv_summary, 4))

# 7.3 Each point compares two predictions for the same held-out session.
plot_prediction_errors <- function(scores) {
  baseline <- abs(scores$hidden - scores$baseline)
  model <- abs(scores$hidden - scores$predicted)
  limits <- c(0, 1.08 * max(baseline, model, 0.001))

  # The diagonal marks equal errors. Lower absolute error is better.
  outcome <- ifelse(model < baseline, 1L, ifelse(model > baseline, 2L, 3L))
  colours <- c("#14796F", "#BF5228", "grey50")
  counts <- tabulate(outcome, nbins = 3)
  labels <- c("Regression closer", "Mean closer", "Equal errors")

  old_par <- par(pty = "s")
  on.exit(par(old_par))
  plot(baseline, model, type = "n", xlim = limits, ylim = limits,
       xaxs = "r", yaxs = "r", asp = 1, las = 1,
       main = "Predicting movement with hidden dots",
       xlab = "Absolute error using the training mean",
       ylab = "Absolute error using the visible score")
  mtext(sprintf("Each point is one of %d held-out sessions.", nrow(scores)),
        side = 3, line = 0.4, cex = 0.85)
  abline(a = 0, b = 1, col = "grey50", lty = 2, lwd = 1.5)
  points(baseline, model, pch = 21, bg = colours[outcome], col = "white", cex = 1.4)
  legend("topleft", legend = sprintf("%s (%d)", labels, counts)[counts > 0],
         pch = 19, col = colours[counts > 0], bty = "n", cex = 0.85)
}

plot_prediction_errors(cv_predictions[[1]])
