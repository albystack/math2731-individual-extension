# Sensitivity to the exploratory exclusions. Totals add across disjoint sets
# of sessions, so the excluded group needs no public IDs or tap coordinates.
session_totals <- function(spacing_difference, visible, hidden) {
  stopifnot(length(spacing_difference) == length(visible), length(visible) == length(hidden))
  data.frame(n = length(visible), sum_spacing = sum(spacing_difference),
             sum_v = sum(visible), sum_h = sum(hidden),
             sum_v2 = sum(visible^2), sum_h2 = sum(hidden^2), sum_vh = sum(visible * hidden))
}

restore_exclusions <- function(included, excluded, n_flagged = 0L) {
  # Aggregate totals cannot identify overlap. Every original exclusion
  # meets the flagging rule, so only pool when the current inputs are clear.
  if (n_flagged > 0) {
    warning("Skipped pooling. Check flagged sessions in results/ for overlap with exclusions.",
            call. = FALSE)
    return(c(restored_n = NA_real_, restored_spacing_difference = NA_real_,
             restored_mean_gap = NA_real_, restored_r = NA_real_))
  }
  stopifnot(identical(names(included), names(excluded)), nrow(excluded) == 1,
            all(is.finite(as.matrix(excluded))), excluded$n > 0,
            excluded$n == floor(excluded$n))
  # Centre the combined cross-products before computing Pearson's r.
  # Four rounds per condition give equal weight to V and H in the overall gap.
  with(included + excluded, {
    cross <- sum_vh - sum_v * sum_h / n
    ss_v <- sum_v2 - sum_v^2 / n
    ss_h <- sum_h2 - sum_h^2 / n
    stopifnot(ss_v > 0, ss_h > 0)
    c(restored_n = n, restored_spacing_difference = sum_spacing / n,
      restored_mean_gap = (sum_v + sum_h) / (2 * n),
      restored_r = cross / sqrt(ss_v * ss_h))
  })
}
