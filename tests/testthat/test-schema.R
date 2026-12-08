test_that("historical missing columns and safe widening work", {
  dir <- withr::local_tempdir()
  withr::local_options(slfhelper.production_dir = dir)
  older <- tibble::tibble(year = "2324", age = 45L, count = 1L)
  newer <- tibble::tibble(year = "2425", age = 46, count = 2.5, new = "x")
  arrow::write_parquet(
    older,
    file.path(dir, "source-episode-file-2324.parquet")
  )
  arrow::write_parquet(
    newer,
    file.path(dir, "source-episode-file-2425.parquet")
  )
  expect_warning(
    result <- read_slf_episode(
      c("2324", "2425"),
      c("year", "age", "count", "new")
    ),
    "absent"
  )
  expect_identical(
    dplyr::arrange(result, year),
    tibble::tibble(
      year = c("2324", "2425"),
      age = c(45L, 46L),
      count = c(1, 2.5),
      new = c(NA_character_, "x")
    )
  )
  expect_error(read_slf_episode(c("2324", "2425"), "not_a_column"))
  expect_error(
    read_slf_episode(c("2324", "2425"), "age", recids = "01B"),
    "Filter column"
  )
  expect_identical(
    read_slf_episode(c("2425", "2024/25"), "age"),
    tibble::tibble(age = 46L)
  )
})

test_that("incompatible selected columns error but unrelated ones do not", {
  dir <- withr::local_tempdir()
  withr::local_options(slfhelper.production_dir = dir)
  arrow::write_parquet(
    tibble::tibble(year = "2324", changed = "x"),
    file.path(dir, "source-episode-file-2324.parquet")
  )
  arrow::write_parquet(
    tibble::tibble(year = "2425", changed = 1),
    file.path(dir, "source-episode-file-2425.parquet")
  )
  expect_error(
    read_slf_episode(c("2324", "2425"), "changed"),
    "Incompatible types"
  )
  expect_equal(
    sort(read_slf_episode(c("2324", "2425"), "year")$year),
    c("2324", "2425")
  )
})


test_that("unfiltered single-year reads preserve projection and age type", {
  dir <- withr::local_tempdir()
  withr::local_options(slfhelper.production_dir = dir)
  arrow::write_parquet(
    tibble::tibble(year = "2425", age = c(45, 60), count = c(1L, 2L)),
    file.path(dir, "source-episode-file-2425.parquet")
  )
  expect_identical(
    read_slf_episode("2425", c("age", "count")),
    tibble::tibble(age = c(45L, 60L), count = c(1L, 2L))
  )
  expect_error(read_slf_episode("2425", "not_a_column"))
})
