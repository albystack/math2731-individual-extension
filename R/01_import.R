# 1. Import and validate one CSV per session ----------------------
# The study records 8 ordered rounds of 20 taps. Repeated positions
# within a round are allowed. Duplicate submissions must be reviewed.

files <- list.files(data_dir, pattern = "\\.csv$", full.names = TRUE, ignore.case = TRUE)
if (!length(files)) {
  stop("No participant CSV files found in ", data_dir)
}

validate_session <- function(d, file) {
  columns <- c("version", "session", "round", "mode", "tap", "x", "y")
  if (!identical(names(d), columns)) {
    stop("Unexpected CSV columns in ", basename(file))
  }

  # Check for missing values
  if (anyNA(d)) {
    stop("Missing values detected in ", basename(file))
  }

  # Check number of observations
  if (nrow(d) != 160) {
    stop("Incorrect number of observations in ", basename(file))
  }

  if (!all(d$version == "sc1") || !all(grepl("^S[0-9A-F]{12}$", d$session))) {
    stop("Invalid version or session code in ", basename(file))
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

# Check each file before combining, so errors identify the affected return.
participants <- lapply(files, function(file) {
  d <- read.csv(file, stringsAsFactors = FALSE, check.names = FALSE)
  validate_session(d, file)
  d
})

# Extract individual session identifiers
session_ids <- sapply(participants, function(d) d$session[1])

# Check for duplicate session identifiers
if (anyDuplicated(session_ids)) {
  stop("Duplicate session identifiers detected.")
}

# Check for identical coordinate sequences
paths <- lapply(participants, function(d) as.numeric(c(d$x, d$y)))

if (anyDuplicated(paths)) {
  stop("Identical coordinate sequences detected.")
}

cat("All experiments passed validation.\n")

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

# Identify repeated coordinates within each round
repeated <- duplicated(data[c("session", "round", "x", "y")])

# Summarise repeated observations
cat("Repeated coordinates:", sum(repeated), "\n")
cat("Sessions containing repeated coordinates:",
    length(unique(data$session[repeated])), "\n")

cat("Percentage of repeated coordinates:", round(100 * mean(repeated), 2), "%\n")

# Distribution of repeated coordinates across sessions
repeats_per_session <- tapply(repeated, data$session, sum)

# Display the frequency distribution of repeated coordinates
print(table(repeats_per_session))
