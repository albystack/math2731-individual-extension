# 1. Each CSV contains eight rounds of twenty taps from one session.

files <- list.files(data_dir, pattern = "\\.csv$", full.names = TRUE, ignore.case = TRUE)
if (!length(files)) stop("No participant CSV files found in ", data_dir)

read_session <- function(file) {
  d <- read.csv(file, stringsAsFactors = FALSE, check.names = FALSE)
  invalid <- function(reason) stop(basename(file), " - ", reason, call. = FALSE)

  columns <- c("version", "session", "round", "mode", "tap", "x", "y")
  if (!identical(names(d), columns)) invalid("Unexpected columns")
  if (nrow(d) != 160 || anyNA(d)) invalid("Expected 160 complete rows")
  if (!all(d$version == "sc1")) invalid("Unknown study version")
  if (length(unique(d$session)) != 1 || !grepl("^S[0-9A-F]{12}$", d$session[1])) {
    invalid("Invalid session ID")
  }
  if (!all(d$round == rep(1:8, each = 20))) invalid("Invalid round order")
  if (!all(d$tap == rep(1:20, times = 8))) invalid("Invalid tap order")

  # Each round uses one mode, with four rounds per mode.
  modes <- d$mode[seq(1, 160, by = 20)]
  if (sum(modes == "visible") != 4 || sum(modes == "hidden") != 4 ||
      !all(d$mode == rep(modes, each = 20))) {
    invalid("Invalid visibility conditions")
  }
  if (!is.numeric(d$x) || !is.numeric(d$y) ||
      any(d$x < 0 | d$x > 1 | d$y < 0 | d$y > 1)) {
    invalid("Coordinates must be between 0 and 1")
  }
  d
}

participants <- lapply(files, read_session)
session_ids <- vapply(participants, function(d) d$session[1], character(1))
paths <- lapply(participants, function(d) as.numeric(c(d$x, d$y)))
if (anyDuplicated(session_ids)) stop("Duplicate session IDs")
if (anyDuplicated(paths)) stop("Duplicate tap sequences")
n_sessions <- length(session_ids)
if (n_sessions < 4) stop("At least four sessions are needed for the example paths.")

data <- do.call(rbind, participants)
rownames(data) <- NULL

# Keep repeated taps. Section 6 checks how much they affect the results.
repeated <- duplicated(data[c("session", "round", "x", "y")])
repeats_per_session <- tapply(repeated, data$session, sum)
cat(sprintf("%d sessions, %d taps, %d repeated taps across %d sessions.\n",
            n_sessions, nrow(data), sum(repeated), sum(repeats_per_session > 0)))
