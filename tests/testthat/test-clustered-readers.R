# Small, deliberately clustered fixtures exercise the real-file access patterns.
test_that("clustered episode extracts preserve values across five years", {
  dir <- withr::local_tempdir()
  years <- c("2021", "2122", "2223", "2324", "2425")
  recids <- c("01B", "GLS", "04B", "00B", "AE2")
  hscps <- c("S37000001", "S37000002", "S37000003")
  groups <- c(
    "00B",
    rep("01B", 3),
    "04B",
    "AE2",
    rep("DD", 2),
    "GLS",
    rep("HC", 4)
  )
  n <- length(groups) * 8L
  episode <- tibble::tibble(
    year = rep("", n),
    recid = rep(groups, each = 8L),
    hscp2018 = rep(c(hscps, "S37000004"), length.out = n),
    anon_chi = sprintf("synthetic-%03d", seq_len(n)),
    age = rep(c(40, 80, NA_real_, 20), length.out = n),
    yearstay = rep(c(1L, 2L, NA_integer_, 4L), length.out = n)
  )
  expected <- lapply(years, function(year) {
    data <- dplyr::mutate(episode, year = .env$year)
    arrow::write_parquet(
      data,
      file.path(dir, paste0("source-episode-file-", year, ".parquet")),
      chunk_size = 8L
    )
    data
  }) |>
    dplyr::bind_rows()
  testthat::local_mocked_bindings(
    gen_file_path = function(year, file_version, ...) {
      file.path(
        dir,
        paste0("source-", file_version, "-file-", format_year(year), ".parquet")
      )
    },
    .package = "slfhelper"
  )

  columns <- c("year", "anon_chi", "age", "yearstay")
  reference <- expected |>
    dplyr::filter(recid %in% recids, hscp2018 %in% hscps) |>
    dplyr::mutate(age = as.integer(age)) |>
    dplyr::select(dplyr::all_of(columns)) |>
    dplyr::arrange(year, anon_chi)
  actual <- read_slf_episode(
    years,
    dplyr::all_of(columns),
    partnerships = hscps,
    recids = recids
  ) |>
    dplyr::arrange(year, anon_chi)
  expect_identical(actual, reference)

  summarise_beddays <- function(data) {
    data |>
      dplyr::filter(recid == "01B") |>
      dplyr::group_by(year, hscp2018) |>
      dplyr::summarise(
        beddays = sum(yearstay, na.rm = TRUE),
        .groups = "drop"
      ) |>
      dplyr::collect() |>
      dplyr::arrange(year, hscp2018)
  }
  projected <- c("year", "recid", "hscp2018", "yearstay")
  reference <- summarise_beddays(expected)
  expect_equal(
    summarise_beddays(read_slf_episode(
      years,
      dplyr::all_of(projected),
      as_data_frame = FALSE
    )),
    reference
  )
  expect_equal(
    summarise_beddays(read_slf_episode(years, dplyr::all_of(projected))),
    reference
  )
  expect_equal(
    summarise_beddays(read_slf_episode(years, as_data_frame = FALSE)),
    reference
  )
})
