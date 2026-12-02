# Synthetic files exercise the public readers without the confidential drive.
local_slf_files <- function(.env = parent.frame()) {
  dir <- withr::local_tempdir(.local_envir = .env)
  episode <- tibble::tibble(
    year = rep("2324", 6),
    anon_chi = c("A", "A", "B", "C", NA, ""),
    recid = c("01B", "GLS", "01B", "HC", "DD", "01B"),
    hscp2018 = c(
      "S37000001",
      "S37000002",
      "S37000001",
      "S37000003",
      "S37000002",
      "S37000001"
    ),
    age = c(45, 45, 72, 81, NA, 60),
    yearstay = c(5, 2, 10, NA, 3, 1)
  )
  individual <- dplyr::distinct(episode, anon_chi, .keep_all = TRUE) |>
    dplyr::select(-recid, -yearstay)
  for (year in c("2324", "2425")) {
    arrow::write_parquet(
      dplyr::mutate(episode, year = .env$year),
      file.path(dir, paste0("source-episode-file-", year, ".parquet")),
      chunk_size = 2
    )
    arrow::write_parquet(
      dplyr::mutate(individual, year = .env$year),
      file.path(dir, paste0("source-individual-file-", year, ".parquet"))
    )
  }
  testthat::local_mocked_bindings(
    gen_file_path = function(year, file_version, ...) {
      file.path(
        dir,
        paste0("source-", file_version, "-file-", format_year(year), ".parquet")
      )
    },
    .package = "slfhelper",
    .env = .env
  )
  episode
}

test_that("episode projection and hidden filter columns work", {
  episode <- local_slf_files()
  expected <- episode |>
    dplyr::filter(recid == "01B", hscp2018 == "S37000001") |>
    dplyr::select(anon_chi, age) |>
    dplyr::mutate(age = as.integer(age))
  expect_identical(
    read_slf_episode(
      "2324",
      c("anon_chi", "age"),
      partnerships = "S37000001",
      recids = "01B"
    ) |>
      dplyr::arrange(age),
    dplyr::arrange(expected, age)
  )
  expect_identical(
    read_slf_episode("2324", dplyr::starts_with("year")) |>
      dplyr::arrange(yearstay),
    dplyr::select(episode, year, yearstay) |> dplyr::arrange(yearstay)
  )
  expect_equal(nrow(read_slf_episode("2324", "age", recids = "missing")), 0L)
})

test_that("multiple years and Arrow pipelines work", {
  local_slf_files()
  result <- read_slf_episode(
    c("2324", "2425"),
    c("year", "yearstay"),
    recids = "01B",
    as_data_frame = FALSE
  ) |>
    dplyr::group_by(year) |>
    dplyr::summarise(beddays = sum(yearstay), .groups = "drop") |>
    dplyr::collect() |>
    dplyr::arrange(year)
  expect_equal(
    result,
    tibble::tibble(year = c("2324", "2425"), beddays = c(16, 16))
  )
})

test_that("individual reader filters without returning the filter column", {
  local_slf_files()
  result <- read_slf_individual("2324", "age", partnerships = "S37000001")
  expect_identical(
    dplyr::arrange(result, age),
    tibble::tibble(age = c(45L, 60L, 72L))
  )
})

test_that("FALSE returns a lazy dataset query", {
  local_slf_files()
  query <- read_slf_episode("2324", as_data_frame = FALSE)
  expect_s3_class(query, "arrow_dplyr_query")
  expect_identical(
    query |>
      dplyr::filter(recid == "01B") |>
      dplyr::select(anon_chi) |>
      dplyr::collect() |>
      dplyr::arrange(anon_chi),
    tibble::tibble(anon_chi = c("", "A", "B"))
  )
  expect_true(inherits(dplyr::compute(query), "Table"))
})

test_that("individual reader combines multiple years", {
  local_slf_files()
  result <- read_slf_individual(
    c("2324", "2425"),
    c("year", "age"),
    partnerships = "S37000001"
  ) |>
    dplyr::arrange(year, age)
  expect_identical(
    result,
    tibble::tibble(
      year = rep(c("2324", "2425"), each = 3L),
      age = rep(c(45L, 60L, 72L), 2L)
    )
  )
})
