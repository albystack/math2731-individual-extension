# Use the same paired bootstrap interval as the report. Run from the project root.
data_dir <- "results"
source("R/01_import.R")
source("R/02_spatial.R")

out <- "video/.build/spacing"
dir.create(out, recursive = TRUE, showWarnings = FALSE)
write.csv(data.frame(sessions = n_sessions, hidden = mean_nn_hidden,
                     visible = mean_nn_visible, difference = mean(nn_difference),
                     lower = spacing_ci[1], upper = spacing_ci[2]),
          file.path(out, "summary.csv"), row.names = FALSE)
