test_that("demographic pack uses the current urban-rural classification", {
  expect_type(demog_vars, "character")
  expect_length(demog_vars, 30)
  expect_true(all(paste0("ur", c(8, 6, 3, 2), "_2022") %in% demog_vars))
  expect_false(any(grepl("^ur[8632]_2016$", demog_vars)))
})
