# Section 6 uses the same paired scores, shuffles and predictions as the report.
# Run from the project root. Generated files stay in video/.build.
data_dir <- "results"
source("R/01_import.R")
source("R/02_spatial.R")
source("R/03_paths.R")
source("R/04_permutations.R")
source("R/05_fingerprint.R")
source("R/06_robustness.R")
source("R/07_prediction.R")

out <- "video/.build/prediction"
dir.create(out, recursive = TRUE, showWarnings = FALSE)
save_table <- function(table, name) {
  write.csv(table, file.path(out, name), row.names = FALSE)
}

# Recover the fitted lines for the animation, always excluding the target session.
scores <- cv_predictions[[1]]
fits <- t(vapply(seq_len(n_sessions), function(i) {
  coef(lm(hidden ~ visible, data = scores[-i, ]))
}, numeric(2)))
scores$intercept <- fits[, 1]
scores$slope <- fits[, 2]
stopifnot(max(abs(scores$intercept + scores$slope * scores$visible -
                  scores$predicted)) < 1e-10)

# Keep following the same session as the first window in section 5.
scores$example <- as.integer(rownames(scores) == "S8E17935E6AFC")
stopifnot(sum(scores$example) == 1L)
save_table(scores, "scores.csv")
example <- subset(round_paths, session == rownames(scores)[scores$example == 1])
save_table(data.frame(visible = example$step_gap[example$mode == "visible"],
                      hidden = example$step_gap[example$mode == "hidden"]), "rounds.csv")

# Reproduce the first three pairings in the permutation test.
set.seed(273106)
orders <- replicate(3, sample.int(n_sessions))
stopifnot(all.equal(unname(r_sim[1:3]),
                    apply(orders, 2, function(i) cor(gap_visible, gap_hidden[i]))))
save_table(orders, "pairings.csv")
save_table(data.frame(r = r_sim), "correlations.csv")
save_table(data.frame(r = r_pearson, same = same_direction, extreme = cor_extreme,
                      p = cor_p_value, cv_summary[1, ]), "summary.csv")
