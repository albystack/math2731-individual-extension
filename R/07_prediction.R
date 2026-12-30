# 7. Can the visible rounds predict the hidden rounds?

# 7.1 Leave out one complete session at a time
# Each row contains two mean step gaps, each based on four rounds.
# The held-out visible score is available for prediction. Its hidden
# score is used only when we measure the error.
leave_one_out <- function(scores) {
  n <- nrow(scores)
  scores$predicted <- rep(NA_real_, n)
  scores$baseline <- rep(NA_real_, n)
  # The visible score is available for the held-out session. An identity
  # prediction needs no training and tests how much the fitted line adds.
  scores$direct <- scores$visible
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

# Refit within each sensitivity group. The first group uses all included sessions.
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
  direct_error <- scores$hidden - scores$direct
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
    direct_rmse = sqrt(mean(direct_error^2)),
    rmse_reduction_pct = reduction,
    model_mae = mean(abs(model_error)),
    baseline_mae = mean(abs(baseline_error)),
    direct_mae = mean(abs(direct_error)),
    model_closer = sum(abs(model_error) < abs(baseline_error)),
    direct_closer = sum(abs(direct_error) < abs(baseline_error)),
    direct_beats_model = sum(abs(direct_error) < abs(model_error))
  )
}

cv_summary <- do.call(rbind, lapply(cv_predictions, prediction_summary))
stopifnot(identical(cv_summary$sessions, robustness$sessions))

cat("\nLeave-one-out prediction of hidden step gaps\n")
cat("Baseline = other sessions' hidden mean. Model = fitted line. Direct = visible score.\n")
cat("Closer counts compare each rule to the baseline. Ties count as wins for neither.\n")
print(round(cv_summary, 4))
