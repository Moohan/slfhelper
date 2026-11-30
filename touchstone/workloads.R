run_workload <- function(workload) {
  switch(
    workload,
    national = slfhelper::read_slf_episode(
      "2425",
      c("year", "anon_chi", "yearstay"),
      recids = "01B"
    ),
    local = slfhelper::read_slf_episode(
      c("2223", "2324", "2425"),
      c("year", "anon_chi", "age", "yearstay"),
      partnerships = c("S37000001", "S37000002", "S37000003"),
      recids = c("01B", "GLS")
    ),
    wide = slfhelper::read_slf_episode("2425", partnerships = "S37000001"),
    lazy = slfhelper::read_slf_episode(
      c("2223", "2324", "2425"),
      as_data_frame = FALSE
    ) |>
      dplyr::filter(recid == "01B", hscp2018 == "S37000001") |>
      dplyr::group_by(year) |>
      dplyr::summarise(beddays = sum(yearstay), .groups = "drop") |>
      dplyr::collect(),
    individual = slfhelper::read_slf_individual(
      c("2223", "2324", "2425"),
      c("year", "anon_chi", "age"),
      partnerships = "S37000001"
    ),
    stop("Unknown workload: ", workload)
  )
}
