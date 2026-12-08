# Workloads are shared by both benchmark engines and the PHS runner.
diagnostic_names <- c(
  "full-file",
  "scot-1-recid",
  "scot-5-recids-3-years",
  "hscp-1-recid-all-columns",
  "3-hscps-5-recids-3-years",
  "scot-individual-ltc",
  "hscp-individual-ltc",
  "scot-beddays-lazy-3-years",
  "hscp-1-recid-narrow",
  "scot-beddays-projected-lazy-3-years",
  "scot-beddays-projected-eager-3-years",
  "3-hscps-hidden-filters-3-years"
)
if (identical(Sys.getenv("SLF_BENCH_EXTENDED"), "1")) {
  diagnostic_names <- c(
    diagnostic_names,
    "scot-5-recids-5-years",
    "3-hscps-5-recids-5-years",
    "scot-beddays-projected-lazy-5-years"
  )
}

# Review signals have directionally consistent real-file RSS measurements.
# The wide episode extract is the only validated timing signal.
review_names <- c(
  "scot-5-recids-3-years",
  "hscp-1-recid-all-columns",
  "3-hscps-5-recids-3-years",
  "scot-beddays-projected-lazy-3-years",
  "scot-beddays-lazy-3-years"
)
scale_names <- setdiff(
  diagnostic_names,
  c(
    "full-file",
    "hscp-1-recid-all-columns",
    "scot-beddays-lazy-3-years"
  )
)
benchmark_mode <- Sys.getenv("SLF_BENCH_MODE", "review")
benchmark_names <- switch(
  benchmark_mode,
  review = review_names,
  diagnostic = diagnostic_names,
  scale = scale_names,
  stop("Unknown SLF_BENCH_MODE: ", benchmark_mode)
)
timing_names <- if (benchmark_mode == "review") {
  "hscp-1-recid-all-columns"
} else {
  benchmark_names
}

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
  projected <- c("year", "hscp2018", "recid", "yearstay")
  years5 <- c("2021", "2122", years)
  aggregate_beddays <- function(x) {
    result <- x |>
      dplyr::filter(recid == "01B") |>
      dplyr::group_by(year, hscp2018) |>
      dplyr::summarise(
        beddays = sum(yearstay, na.rm = TRUE),
        .groups = "drop"
      )
    if (is.data.frame(result)) result else dplyr::collect(result)
  }
  switch(
    workload,
    "full-file" = slfhelper::read_slf_episode("2425"),
    "scot-1-recid" = slfhelper::read_slf_episode(
      "2425",
      dplyr::all_of(cols),
      recids = "01B"
    ),
    "scot-5-recids-3-years" = slfhelper::read_slf_episode(
      years,
      dplyr::all_of(cols),
      recids = recids
    ),
    "hscp-1-recid-all-columns" = slfhelper::read_slf_episode(
      "2425",
      partnerships = hscps[1],
      recids = "01B"
    ),
    "3-hscps-5-recids-3-years" = slfhelper::read_slf_episode(
      years,
      dplyr::all_of(cols),
      partnerships = hscps,
      recids = recids
    ),
    "scot-individual-ltc" = slfhelper::read_slf_individual(
      "2425",
      dplyr::all_of(ltc)
    ),
    "hscp-individual-ltc" = slfhelper::read_slf_individual(
      "2425",
      dplyr::all_of(ltc),
      partnerships = hscps[1]
    ),
    "scot-beddays-lazy-3-years" = aggregate_beddays(
      slfhelper::read_slf_episode(years, as_data_frame = FALSE)
    ),
    "hscp-1-recid-narrow" = slfhelper::read_slf_episode(
      "2425",
      dplyr::all_of(cols),
      partnerships = hscps[1L],
      recids = "01B"
    ),
    "scot-beddays-projected-lazy-3-years" = aggregate_beddays(
      slfhelper::read_slf_episode(
        years,
        dplyr::all_of(projected),
        as_data_frame = FALSE
      )
    ),
    "scot-beddays-projected-eager-3-years" = aggregate_beddays(
      slfhelper::read_slf_episode(years, dplyr::all_of(projected))
    ),
    "3-hscps-hidden-filters-3-years" = slfhelper::read_slf_episode(
      years,
      dplyr::all_of(setdiff(cols, "hscp2018")),
      partnerships = hscps,
      recids = recids
    ),
    "scot-5-recids-5-years" = slfhelper::read_slf_episode(
      years5,
      dplyr::all_of(cols),
      recids = recids
    ),
    "3-hscps-5-recids-5-years" = slfhelper::read_slf_episode(
      years5,
      dplyr::all_of(cols),
      partnerships = hscps,
      recids = recids
    ),
    "scot-beddays-projected-lazy-5-years" = aggregate_beddays(
      slfhelper::read_slf_episode(
        years5,
        dplyr::all_of(projected),
        as_data_frame = FALSE
      )
    ),
    stop("Unknown workload: ", workload)
  )
}
