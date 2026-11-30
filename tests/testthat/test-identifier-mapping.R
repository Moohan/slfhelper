test_that("CHI conversion preserves duplicates, row order and missingness", {
  data <- tibble::tibble(
    id = 1:5,
    source = c("0123456789", "", NA_character_, "0123456789", "1234567890")
  )
  encoded <- get_anon_chi(data, chi_var = "source", check = FALSE)
  expect_identical(encoded$id, data$id)
  expect_equal(nrow(encoded), nrow(data))
  expect_identical(
    encoded$anon_chi,
    c(
      "MDEyMzQ1Njc4OQ==",
      NA_character_,
      NA_character_,
      "MDEyMzQ1Njc4OQ==",
      "MTIzNDU2Nzg5MA=="
    )
  )
  expect_identical(
    get_chi(encoded)$chi,
    c("0123456789", NA_character_, NA_character_, "0123456789", "1234567890")
  )
  expect_named(
    get_anon_chi(data, chi_var = "source", drop = FALSE, check = FALSE),
    c("id", "source", "anon_chi")
  )
  expect_error(
    get_chi(tibble::tibble(anon_chi = "not base64")),
    "Invalid Base64"
  )
  expect_error(
    get_chi(tibble::tibble(anon_chi = "", chi = "")),
    "already exists"
  )
  expect_identical(
    get_chi(tibble::tibble(anon_chi = character()))$chi,
    character()
  )
})
