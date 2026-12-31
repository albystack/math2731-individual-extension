# 5. Do people keep the same movement preferences when the dots disappear?

gap_by_mode <- with(round_paths, tapply(step_gap, list(session, mode), mean))
gap_visible <- gap_by_mode[, "visible"]
gap_hidden <- gap_by_mode[, "hidden"]
stopifnot(identical(names(gap_visible), names(gap_hidden)),
          sd(gap_visible) > 0, sd(gap_hidden) > 0)

r_pearson <- cor(gap_visible, gap_hidden)
r_spearman <- cor(gap_visible, gap_hidden, method = "spearman")
same_direction <- sum(gap_visible * gap_hidden > 0)
both_shorter <- sum(gap_visible < 0 & gap_hidden < 0)
both_longer <- sum(gap_visible > 0 & gap_hidden > 0)

# Under a random pairing, each visible score has an equal chance of receiving
# any hidden score. Exact zeros count as neither shorter nor longer.
visible_shorter <- sum(gap_visible < 0)
hidden_shorter <- sum(gap_hidden < 0)
visible_longer <- sum(gap_visible > 0)
hidden_longer <- sum(gap_hidden > 0)
expected_same_sign <- (visible_shorter * hidden_shorter +
                       visible_longer * hidden_longer) / n_sessions
fingerprint_model <- lm(gap_hidden ~ gap_visible)

# Shuffle which hidden score goes with each visible score, leaving both sets intact.
set.seed(273106)
B_cor <- 99999
r_sim <- replicate(B_cor, cor(gap_visible, gap_hidden[sample.int(n_sessions)]))
pairing_test <- permutation_test(r_sim, r_pearson)
cor_extreme <- pairing_test$extreme
cor_p_value <- pairing_test$p

# Under random pairing, the variance of Pearson's r is 1 / (n - 1).
theoretical_cor_sd <- 1 / sqrt(n_sessions - 1)

cat(sprintf("\nPearson r = %.4f, Spearman rho = %.4f, permutation p = %g\n",
            r_pearson, r_spearman, cor_p_value))
cat(sprintf("Same direction in both modes: %d of %d sessions (%.2f expected under random pairing)\n",
            same_direction, n_sessions, expected_same_sign))
cat(sprintf("Shorter in both: %d. Longer in both: %d.\n", both_shorter, both_longer))
cat(sprintf("Null SD: %.4f simulated, %.4f theoretical\n", sd(r_sim), theoretical_cor_sd))
