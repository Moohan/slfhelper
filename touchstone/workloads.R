# Workloads are shared by both benchmark engines and the PHS runner.
benchmark_names <- c(
  "full-file",
  "scot-1-recid",
  "scot-5-recids-3-years",
  "hscp-1-recid-all-columns",
  "3-hscps-5-recids-3-years",
  "scot-individual-ltc",
  "hscp-individual-ltc",
  "scot-beddays-lazy-3-years"
)

run_workload <- function(workload) {
  years <- c("2223", "2324", "2425")
  cols <- c("year", "anon_chi", "age", "yearstay", "hscp2018")
  recids <- c("01B", "GLS", "04B", "00B", "AE2")
  hscps <- c("S37000001", "S37000002", "S37000003")
  ltc <- c(
    "year",
    "anon_chi",
    "age",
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
  switch(
    workload,
    "full-file" = slfhelper::read_slf_episode("2425"),
    "scot-1-recid" = slfhelper::read_slf_episode("2425", cols, recids = "01B"),
    "scot-5-recids-3-years" = slfhelper::read_slf_episode(
      years,
      cols,
      recids = recids
    ),
    "hscp-1-recid-all-columns" = slfhelper::read_slf_episode(
      "2425",
      partnerships = hscps[1],
      recids = "01B"
    ),
    "3-hscps-5-recids-3-years" = slfhelper::read_slf_episode(
      years,
      cols,
      partnerships = hscps,
      recids = recids
    ),
    "scot-individual-ltc" = slfhelper::read_slf_individual("2425", ltc),
    "hscp-individual-ltc" = slfhelper::read_slf_individual(
      "2425",
      ltc,
      partnerships = hscps[1]
    ),
    "scot-beddays-lazy-3-years" = slfhelper::read_slf_episode(
      years,
      as_data_frame = FALSE
    ) |>
      dplyr::filter(recid == "01B") |>
      dplyr::group_by(year, hscp2018) |>
      dplyr::summarise(
        beddays = sum(yearstay, na.rm = TRUE),
        .groups = "drop"
      ) |>
      dplyr::collect(),
    stop("Unknown workload: ", workload)
  )
}
