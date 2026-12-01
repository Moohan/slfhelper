test_that("published variable lists and packs are consistent", {
  expect_type(ep_file_vars, "character")
  expect_type(indiv_file_vars, "character")
  expect_length(unique(ep_file_vars), 266L)
  expect_length(unique(indiv_file_vars), 206L)
  expect_false(anyDuplicated(ep_file_vars) > 0L)
  expect_false(anyDuplicated(indiv_file_vars) > 0L)
  common <- intersect(ep_file_vars, indiv_file_vars)
  expect_true(all(demog_vars %in% common))
  expect_true(all(ltc_vars %in% common))
  expect_true(all(ep_file_bedday_vars %in% ep_file_vars))
  expect_true(all(ep_file_cost_vars %in% ep_file_vars))
  expect_true(all(
    c("datazone2022", paste0("ur", c(8, 6, 3, 2), "_2022")) %in% demog_vars
  ))
  expect_true("ms" %in% ltc_vars)
  expect_length(ltc_vars, 19L)
  expect_false(any(grepl("^ur[8632]_2016$", demog_vars)))
})
