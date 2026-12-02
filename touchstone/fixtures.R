# Deterministic, entirely synthetic data; generation is outside the timed read.
make_fixtures <- function(dir, n = 500000L) {
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  set.seed(42)
  ltc_columns <- c(
    "arth",
    "asthma",
    "atrialfib",
    "cancer",
    "cvd",
    "liver",
    "copd",
    "dementia",
    "diabetes",
    "epilepsy",
    "chd",
    "hefailure",
    "ms",
    "parkinsons",
    "refailure",
    "congen"
  )
  for (year in c("2223", "2324", "2425")) {
    data <- tibble::tibble(
      year = rep(year, n),
      anon_chi = sprintf("synthetic-%08d", sample.int(n, n, TRUE)),
      recid = sample(
        c("01B", "GLS", "04B", "00B", "AE2", "DD", "HC"),
        n,
        TRUE,
        prob = c(.35, .08, .04, .19, .18, .02, .14)
      ),
      hscp2018 = sprintf("S370%05d", sample.int(32L, n, TRUE)),
      age = sample(0:100, n, TRUE),
      yearstay = sample(0:30, n, TRUE)
    )
    # Common LTC flags and a mix of types, rather than only small integers.
    for (name in ltc_columns) {
      data[[name]] <- sample(
        c(NA_integer_, 0L, 1L),
        n,
        TRUE,
        prob = c(0.05, 0.85, 0.10)
      )
    }
    data$dob <- as.Date("1900-01-01") + sample.int(40000L, n, TRUE)
    data$cost_total_net <- round(rexp(n, 1 / 500), 2)
    for (i in seq_len(215L - ncol(data))) {
      data[[sprintf("variable_%03d", i)]] <- switch(
        as.character(i %% 4L),
        "0" = sample(c(NA_integer_, 0:10), n, TRUE),
        "1" = sample(c(NA_character_, LETTERS), n, TRUE),
        "2" = sample(c(NA_real_, 0, 5.5, 100.25), n, TRUE),
        "3" = sample(c(NA_integer_, 0L, 1L), n, TRUE)
      )
    }
    arrow::write_parquet(
      data,
      file.path(dir, paste0("source-episode-file-", year, ".parquet")),
      chunk_size = 32768L,
      compression = "zstd"
    )
    arrow::write_parquet(
      dplyr::distinct(data, anon_chi, .keep_all = TRUE) |>
        dplyr::select(-recid, -yearstay),
      file.path(dir, paste0("source-individual-file-", year, ".parquet")),
      chunk_size = 32768L,
      compression = "zstd"
    )
  }
  invisible(dir)
}

use_fixtures <- function(dir) {
  # Works on the baseline too, before configurable paths are introduced.
  ns <- asNamespace("slfhelper")
  unlockBinding("gen_file_path", ns)
  assign(
    "gen_file_path",
    function(year, file_version, ...) {
      file.path(
        dir,
        paste0("source-", file_version, "-file-", year, ".parquet")
      )
    },
    envir = ns
  )
  lockBinding("gen_file_path", ns)
}
