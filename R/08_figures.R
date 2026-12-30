# 8. Draw the figures from the results above.

blue <- "#1B5A87"
teal <- "#14796F"
orange <- "#BF5228"

# Screen coordinates start at the top left.
tap_map <- function(d, title, colour, subtitle = "") {
  plot(d$x, d$y, xlim = c(0, 1), ylim = c(1, 0), asp = 1, xaxs = "i", yaxs = "i",
       pch = 16, cex = 0.55, col = adjustcolor(colour, alpha.f = 0.28),
       xlab = "Horizontal position", ylab = "Vertical position",
       main = title, sub = subtitle)
}

plot_taps <- function() {
  par(pty = "s", mar = c(5.6, 4.5, 3.5, 2))
  tap_map(data, "Recorded taps", blue, sprintf("%d taps in %d sessions", nrow(data), n_sessions))
}

plot_modes <- function() {
  par(mfrow = c(1, 2), pty = "s", mar = c(4, 4, 3, 1))
  tap_map(subset(data, mode == "visible"), "Visible dots", blue)
  tap_map(subset(data, mode == "hidden"), "Hidden dots", orange)
}

# Match the 2.7-inch column in the report. Leave room for horizontal tick labels.
report_axes <- function(top = 0.6) {
  par(mar = c(3.3, 3.6, top, 0.8), mgp = c(2.2, 0.45, 0),
      las = 1, tcl = -0.22, cex.axis = 0.9, fg = "grey35", col.axis = "grey20")
}

plot_spacing <- function() {
  report_axes()
  par(pty = "s")
  limits <- c(0, 1.05 * max(nn_by_mode))
  plot(nn_by_mode[, "hidden"], nn_by_mode[, "visible"], type = "n",
       xlim = limits, ylim = limits, asp = 1, xlab = "Hidden", ylab = "Visible")
  abline(0, 1, col = "grey45", lty = 2, lwd = 1.2)
  points(nn_by_mode[, "hidden"], nn_by_mode[, "visible"],
         pch = 21, bg = blue, col = "white", cex = 1.08)
}

plot_paths <- function() {
  par(mfrow = c(2, 2), pty = "s", mar = c(3, 3, 3, 1))
  for (i in seq_along(selected_sessions)) {
    d <- subset(data, session == selected_sessions[i] & round == 1)
    plot(d$x, d$y, type = "l", col = "grey65", xlim = c(0, 1), ylim = c(1, 0),
         asp = 1, xaxs = "i", yaxs = "i", xlab = "", ylab = "",
         main = sprintf("Session %d - %s", i, d$mode[1]))
    points(d$x, d$y, pch = 19, col = blue)
    ends <- c(1, nrow(d))
    points(d$x[ends], d$y[ends], pch = 21, bg = c(teal, orange), col = "white", cex = 1.8)
    label <- sprintf("Mean step = %.4f", mean_step(d))
    if (mean_step(d) == 0) label <- "20 taps at one position"
    mtext(label, side = 1, line = 2, cex = 0.8)
  }
}

# The horizontal scale includes both the null distribution and the observed value.
null_histogram <- function(simulated, observed, title, label, limit, p) {
  par(mar = c(6.2, 4.6, 4.3, 1.5))
  hist(simulated, breaks = 55, probability = TRUE, xlim = c(-limit, limit),
       col = "#A9C7DD", border = NA, main = title, xlab = label,
       ylab = "Probability density")
  abline(v = 0, col = "grey35", lty = 2)
  abline(v = observed, col = orange, lwd = 2)
  mtext(sprintf("Observed = %.4f     Two-sided p = %g", observed, p), side = 3, cex = 0.85)
}

# Keep the key below the axis so it never covers the tails of a distribution.
plot_key <- function(labels, colours, styles) {
  legend(0, grconvertY(0.05, "ndc", "user"), legend = labels, horiz = TRUE,
         col = colours, lty = styles, lwd = 2, cex = 0.85, bty = "n",
         xjust = 0.5, yjust = 0.5, xpd = NA)
}

plot_round_test <- function() {
  # A constant result is a point mass. A density histogram would be misleading.
  if (min(G_sim) == max(G_sim) && G_sim[1] == G_obs) {
    plot(G_obs, 1, type = "n", xlim = G_obs + c(-0.1, 0.1), ylim = c(0, 1.1),
         xlab = "Mean step minus its random-order expectation", ylab = "Probability",
         main = "Random tap orders in one round")
    segments(G_obs, 0, G_obs, 1, col = blue, lwd = 3)
    points(G_obs, 1, pch = 19, col = orange, cex = 1.5)
    mtext(sprintf("All %d shuffles gave the same gap as the observed order (p = %g).",
                  B, p_value), side = 3, cex = 0.85)
    return(invisible(NULL))
  }
  limit <- 1.1 * max(abs(c(G_sim, G_obs)))
  null_histogram(G_sim, G_obs, "Random tap orders in one round",
                 "Mean step minus its random-order expectation", limit, p_value)
  abline(v = -G_obs, col = orange, lty = 2, lwd = 2)
  plot_key(c("Observed gap", "Opposite threshold"), c(orange, orange), c(1, 2))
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

plot_global_test <- function() {
  bins <- hist(G_global_sim, breaks = 35, plot = FALSE)
  span <- max(abs(bins$breaks))
  limits <- extendrange(c(bins$breaks, G_global_obs), f = 0.10)
  label <- sprintf("Observed = %.4f", G_global_obs)

  # Only add a close-up if it fits between the observation and the shuffles.
  gap <- if (G_global_obs < 0) {
    c(G_global_obs, min(bins$breaks))
  } else {
    c(max(bins$breaks), G_global_obs)
  }
  show_detail <- diff(gap) > 0.62 * diff(limits)

  # Both views use the same bins, density scale and normal approximation.
  variances <- vapply(rounds, step_variance, numeric(1))
  se <- sqrt(sum(variances)) / length(rounds)
  height <- 1.10 * max(bins$density, dnorm(0, sd = se))

  report_axes(top = if (show_detail) 0.6 else 1.6)
  plot(bins, freq = FALSE, xlim = limits, ylim = c(0, height),
       xaxs = "i", yaxs = "i", col = "#93B7D2", border = NA,
       main = "", xlab = "Mean step gap", ylab = "Density")
  abline(v = null_interval, col = "grey45", lty = 2, lwd = 1.2)
  curve(dnorm(x, sd = se), from = -span, to = span, add = TRUE, col = blue, lwd = 1.5)
  abline(v = G_global_obs, col = orange, lwd = 1.9)
  box()

  if (!show_detail) {
    mtext(label, side = 3, line = 0.3, cex = 0.9, col = orange)
    return(invisible(NULL))
  }

  text(mean(gap), 0.895 * height, label, cex = 0.9, col = orange)

  # Convert the free space in data units to a plotting region inside the frame.
  inset_x <- mean(gap) + c(-1, 1) * 0.265 * diff(limits)
  inset_y <- c(0.235, 0.625) * height
  par(plt = c(grconvertX(inset_x, to = "nfc"), grconvertY(inset_y, to = "nfc")),
      new = TRUE)
  plot(bins, freq = FALSE, xlim = c(-span, span), ylim = c(0, height),
       xaxs = "i", yaxs = "i",
       col = "#93B7D2", border = "white", lwd = 0.45, axes = FALSE,
       main = "", xlab = "", ylab = "")
  abline(v = null_interval, col = "grey45", lty = 2)
  curve(dnorm(x, sd = se), add = TRUE, col = blue, lwd = 1.2)
  ticks <- c(-1, 0, 1) * signif(0.62 * span, 1)
  axis(1, at = ticks, labels = as.character(ticks), cex.axis = 0.85)
  mtext("Null (magnified)", side = 3, line = 0.32, cex = 0.86)
  box(col = "grey65", lwd = 0.75)
}

plot_fingerprint <- function() {
  report_axes()
  par(pty = "s")
  limits <- range(gap_by_mode, 0)
  plot(gap_visible, gap_hidden, type = "n", asp = 1, xlim = limits, ylim = limits,
       xlab = "Mean gap (visible)", ylab = "Mean gap (hidden)")
  abline(h = 0, v = 0, col = "grey85", lty = 2)
  abline(0, 1, col = "grey45", lty = 2, lwd = 1.2)
  abline(fingerprint_model, col = orange, lwd = 1.6)
  points(gap_visible, gap_hidden, pch = 21, bg = blue, col = "white", cex = 1.08)
  legend("topleft", c("Fitted line", "Equality"), seg.len = 1.5,
         col = c(orange, "grey45"), lty = c(1, 2), lwd = 1.5, bty = "n", cex = 0.9)
}

plot_correlation_test <- function() {
  null_histogram(r_sim, r_pearson, "Random pairings of movement scores",
                 "Pearson correlation", 1, cor_p_value)
  curve(dnorm(x, sd = theoretical_cor_sd), from = -1, to = 1, add = TRUE, col = blue, lwd = 2)
  abline(v = -r_pearson, col = orange, lty = 2, lwd = 2)
  plot_key(c("Normal approximation", "Observed", "Opposite threshold"),
           c(blue, orange, orange), c(1, 1, 2))
}

# Points show the observed correlations. Lines show 95% intervals.
plot_robustness <- function(results) {
  par(mar = c(5, 1.5, 4, 1.5))

  y <- rev(seq_len(nrow(results)))
  colours <- c(blue, rep(teal, nrow(results) - 1))
  bounds <- range(results$lower_95, results$upper_95, results$pearson_r, na.rm = TRUE)
  padding <- max(0.04, 0.15 * diff(bounds))
  limits <- c(max(-1, bounds[1] - padding), min(1, bounds[2] + padding))

  plot(NA, xlim = limits, ylim = c(0.5, max(y) + 0.7), axes = FALSE,
       xlab = "Pearson r for visible and hidden scores", ylab = "",
       main = "Do repeated taps change the correlation?")
  mtext("Bars show 95% paired bootstrap confidence intervals.",
        side = 3, line = 0.4, cex = 0.8)
  axis(1, col = "grey70", col.axis = "grey25")
  abline(v = results$pearson_r[1], col = "grey70", lty = 2)
  segments(results$lower_95, y, results$upper_95, y, col = colours, lwd = 3)
  points(results$pearson_r, y, pch = 21, bg = colours, col = "white", cex = 1.7)

  labels <- sprintf("%s (n = %d)", rownames(results), results$sessions)
  values <- sprintf("%.3f  [%.3f, %.3f]", results$pearson_r, results$lower_95, results$upper_95)
  label_width <- max(strwidth(labels, font = 2) + strwidth(values))
  size <- min(0.85, 0.94 * diff(limits) / label_width)
  text(limits[1], y + 0.26, labels, adj = 0, col = colours, font = 2, cex = size)
  text(limits[2], y + 0.26, values, adj = 1, col = "grey25", cex = size)
}

# The same session is shown in both panels. Below the diagonal, the rule
# on the vertical axis is closer to the true hidden score.
plot_prediction_errors <- function(scores) {
  errors <- abs(scores$hidden - cbind(scores$baseline, scores$predicted, scores$direct))
  limits <- c(0, 1.08 * max(errors, 0.001))
  colours <- c(teal, orange, "grey50")
  panel <- function(x, y, x_name, y_name, title) {
    outcome <- ifelse(y < x, 1L, ifelse(y > x, 2L, 3L))
    counts <- tabulate(outcome, nbins = 3)
    labels <- c(paste(y_name, "closer"), paste(x_name, "closer"), "Equal errors")
    plot(x, y, type = "n", xlim = limits, ylim = limits, asp = 1, las = 1,
         main = title, xlab = paste(x_name, "absolute error"),
         ylab = paste(y_name, "absolute error"))
    abline(0, 1, col = "grey50", lty = 2)
    points(x, y, pch = 21, bg = colours[outcome], col = "white", cex = 1.15)
    legend("topleft", legend = sprintf("%s (%d)", labels, counts)[counts > 0],
           pch = 19, col = colours[counts > 0], bty = "n", cex = 0.82)
  }
  par(mfrow = c(1, 2), pty = "s", mar = c(3.8, 4.3, 2.3, 1.2), oma = c(2.5, 0, 3, 0))
  panel(errors[, 1], errors[, 2], "Training mean", "Regression", "Does the visible score help?")
  panel(errors[, 2], errors[, 3], "Regression", "Direct", "Does the fitted line help?")
  mtext(sprintf("Predicting the hidden score in %d held-out sessions", nrow(scores)),
        outer = TRUE, side = 3, line = 1.25, font = 2, cex = 1.05)
  mtext("Each dot represents one session. The direct rule uses the visible score unchanged.",
        outer = TRUE, side = 3, line = 0.05, cex = 0.87)
  rmse <- sqrt(colMeans(errors^2))
  mtext(sprintf("RMSE     Training mean  %.5f       Regression  %.5f       Direct  %.5f",
                rmse[1], rmse[2], rmse[3]), outer = TRUE, side = 1, line = 0.45, cex = 0.9)
}

# Build all ten PDFs before replacing the previous set.
export_figures <- function() {
  output <- file.path(project_dir, "figures")
  if (!dir.exists(output) && !dir.create(output)) stop("Cannot create ", output)
  staging <- tempfile("scatter-")
  if (!dir.create(staging)) stop("Cannot create a temporary figure folder")
  on.exit(unlink(staging, recursive = TRUE))

  save_plot <- function(name, draw, width = 7, height = 7, pointsize = 12) {
    path <- file.path(staging, paste0("scatter-", name, ".pdf"))
    settings <- list(file = path, width = width, height = height,
                     pointsize = pointsize, useDingbats = FALSE)
    # Omit the date where supported so identical runs produce identical files.
    if ("timestamp" %in% names(formals(pdf))) settings$timestamp <- FALSE
    do.call(pdf, settings)
    tryCatch(draw(), finally = dev.off())

    if (interactive()) {
      previous <- par(no.readonly = TRUE)
      on.exit(par(previous))
      draw()
    }
  }

  # Use a 10-point font at the final print size for the three report figures.
  save_report_plot <- function(name, draw, height = 2.7) {
    save_plot(name, draw, width = 2.7, height = height, pointsize = 10)
  }

  save_plot("01-taps", plot_taps)
  save_plot("02-visibility", plot_modes, width = 10, height = 5.5)
  save_report_plot("03-spacing", plot_spacing)
  save_plot("04-paths", plot_paths, width = 8, height = 8)
  save_plot("05-round-test", plot_round_test, height = 5.5)
  save_report_plot("06-global-test", plot_global_test, height = 2.4)
  save_report_plot("07-fingerprint", plot_fingerprint)
  save_plot("08-correlation-test", plot_correlation_test, height = 5.5)
  save_plot("09-robustness", function() plot_robustness(robustness), height = 5)
  save_plot("10-prediction", function() plot_prediction_errors(cv_predictions[[1]]),
            width = 10.5, height = 6.65)

  # Only remove old Scatter exports. Leave other files in this folder alone.
  current <- list.files(staging)
  previous <- list.files(output, pattern = "^scatter-[0-9]{2}-.*[.]pdf$")
  if (!all(file.copy(file.path(staging, current), output, overwrite = TRUE))) {
    stop("Could not update all figures in ", output)
  }
  stale <- setdiff(previous, current)
  if (length(stale)) file.remove(file.path(output, stale))
  cat(sprintf("\nSaved %d PDFs in figures/\n", length(current)))
}

export_figures()
