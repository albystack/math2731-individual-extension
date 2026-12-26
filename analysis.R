# 1. Data import and validation

# Directory containing participant CSV files
data_dir <- "results"

# Identify all CSV files
files <- list.files(
  path = data_dir,
  pattern = "\\.csv$",
  full.names = TRUE,
  ignore.case = TRUE
)

# Check that data files exist
if (length(files) == 0) {
  stop("No participant CSV files found.")
}

# Read each participant's data
participants <- lapply(files, read.csv, stringsAsFactors = FALSE)

# Combine all observations into a single data frame
data <- do.call(rbind, participants)

# Reset row numbers
rownames(data) <- NULL

# Inspect the imported dataset
head(data)
str(data)

# Initial dataset summary
cat("Number of files:", length(files), "\n")
cat("Unique sessions:", length(unique(data$session)), "\n")
cat("Total observations:", nrow(data), "\n")
cat("Total variables:", ncol(data), "\n")

# 1.3 Data validation ------------------------------------------

# Function to validate an individual experiment
validate_session <- function(d, file) {

  # Check for missing values
  if (anyNA(d)) {
    stop("Missing values detected in ", basename(file))
  }

  # Check number of observations
  if (nrow(d) != 160) {
    stop("Incorrect number of observations in ", basename(file))
  }

  # Check for a single session identifier
  if (length(unique(d$session)) != 1) {
    stop("Multiple session identifiers in ", basename(file))
  }

  # Check round structure
  if (!all(d$round == rep(1:8, each = 20))) {
    stop("Invalid round structure in ", basename(file))
  }

  # Check tap sequence
  if (!all(d$tap == rep(1:20, times = 8))) {
    stop("Invalid tap sequence in ", basename(file))
  }

  # Check experimental conditions
  modes <- d$mode[seq(1, 160, by = 20)]

  if (sum(modes == "visible") != 4 ||
      sum(modes == "hidden") != 4 ||
      !all(d$mode == rep(modes, each = 20))) {
    stop("Invalid experimental conditions in ", basename(file))
  }

  # Check coordinate boundaries
  if (!is.numeric(d$x) || !is.numeric(d$y) ||
      any(d$x < 0 | d$x > 1 | d$y < 0 | d$y > 1)) {
    stop("Invalid coordinates in ", basename(file))
  }
}

# Apply validation to every experiment
for (i in seq_along(participants)) {
  validate_session(participants[[i]], files[i])
}

# Extract individual session identifiers
session_ids <- sapply(participants, function(d) d$session[1])

# Check for duplicate session identifiers
if (anyDuplicated(session_ids)) {
  stop("Duplicate session identifiers detected.")
}

# Check for identical coordinate sequences
paths <- lapply(participants, function(d) c(d$x, d$y))

if (anyDuplicated(paths)) {
  stop("Identical coordinate sequences detected.")
}

cat("All experiments passed validation.\n")

# Identify repeated coordinates within each round
repeated <- duplicated(data[c("session", "round", "x", "y")])

# Summarise repeated observations
cat("Repeated coordinates:", sum(repeated), "\n")

cat("Sessions containing repeated coordinates:",
    length(unique(data$session[repeated])), "\n")

cat("Percentage of repeated coordinates:",
    round(100 * mean(repeated), 2), "%\n")

# Distribution of repeated coordinates across sessions
repeats_per_session <- tapply(repeated, data$session, sum)

# Display the frequency distribution of repeated coordinates
print(table(repeats_per_session))

# 2. Exploratory data analysis ---------------------------------

# 2.1 Spatial distribution of taps

# Set square plotting region
old_par <- par(pty = "s")

# Plot all recorded tap locations
plot(
  data$x, data$y,
  xlim = c(0, 1),
  ylim = c(1, 0),
  xaxs = "i",
  yaxs = "i",
  asp = 1,
  pch = 16,
  cex = 0.5,
  col = rgb(0.1, 0.3, 0.6, alpha = 0.25),
  xlab = "Horizontal position",
  ylab = "Vertical position",
  main = "Spatial distribution of recorded taps",
  sub = paste(nrow(data), "taps across",
              length(session_ids), "sessions")
)

# Restore previous plotting settings
par(old_par)

# 2.2 Distance from the nearest edge

# Calculate the distance of each tap from its nearest edge
data$edge_distance <- pmin(
  data$x,
  1 - data$x,
  data$y,
  1 - data$y
)

# Theoretical expectation under uniform randomness
expected_edge <- 1 / 6

# Observed mean distance
observed_edge <- mean(data$edge_distance)

# Percentage difference from theoretical expectation
percentage_difference <- 100 * (
  (observed_edge - expected_edge) / expected_edge
)

# Calculate mean edge distance for each session
session_edge <- tapply(
  data$edge_distance,
  data$session,
  mean
)

# Display results
cat("Theoretical mean edge distance:",
    round(expected_edge, 4), "\n")

cat("Observed mean edge distance:",
    round(observed_edge, 4), "\n")

cat("Percentage difference:",
    round(percentage_difference, 2), "%\n")

cat("Sessions exceeding theoretical expectation:",
    sum(session_edge > expected_edge),
    "out of", length(session_edge), "\n")

