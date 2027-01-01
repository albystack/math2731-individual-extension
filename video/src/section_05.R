# Section 5 uses the same two-sided test and random seed as the report.
# Run from the project root. All generated files stay in video/.build.
data_dir <- "results"
source("R/01_import.R")
source("R/02_spatial.R")
source("R/03_paths.R")
source("R/04_permutations.R")

out <- "video/.build/permutations"
dir.create(out, recursive = TRUE, showWarnings = FALSE)
write.csv(data.frame(gap = G_global_sim), file.path(out, "simulations.csv"), row.names = FALSE)
write.csv(data.frame(gap = as.vector(session_gap)), file.path(out, "sessions.csv"),
          row.names = FALSE)

# Keep the example from section 4 in the first window, beside two more rounds.
demo <- which(round_paths$session == "S8E17935E6AFC" & round_paths$round == 1)
stopifnot(length(demo) == 1)
show_rounds <- c(demo, head(setdiff(2:n_rounds, demo), 2))

# Replay the global seed, advancing by all B shuffles for each preceding round.
# This gives the actual orders used in the first three simulations.
set.seed(273105)
examples <- vector("list", length(show_rounds))
for (i in seq_len(max(show_rounds))) {
  d <- rounds[[i]]
  orders <- replicate(B, sample.int(nrow(d)))
  if (i %in% show_rounds) {
    examples[[match(i, show_rounds)]] <- data.frame(x = d$x, y = d$y, orders[, 1:3])
  }
}
write.csv(do.call(rbind, examples), file.path(out, "examples.csv"), row.names = FALSE)
write.csv(data.frame(rounds = n_rounds, observed = G_global_obs,
                     extreme = global_extreme, p = global_p_value),
          file.path(out, "test.csv"), row.names = FALSE)
