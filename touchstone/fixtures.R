# Deterministic, entirely synthetic data; generation is outside the timed read.
make_fixtures <- function(dir, n = 100000L) {
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  set.seed(42)
  for (year in c("2223", "2324", "2425")) {
    data <- tibble::tibble(
      year = rep(year, n),
      anon_chi = sprintf("synthetic-%08d", sample.int(n, n, TRUE)),
      recid = sample(
        c("01B", "GLS", "HC", "DD"),
        n,
        TRUE,
        prob = c(.5, .1, .3, .1)
      ),
      hscp2018 = sprintf("S370%05d", sample.int(32L, n, TRUE)),
      age = sample(0:100, n, TRUE),
      yearstay = sample(0:30, n, TRUE)
    )
    for (i in seq_len(209L)) {
      data[[sprintf("variable_%03d", i)]] <- sample(
        c(NA_integer_, 0:10),
        n,
        TRUE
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
