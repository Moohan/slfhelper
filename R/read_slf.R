#' Read a Source Linkage File
#'
#' @param year Year of the file to be read, you can specify multiple years
#'  which will then be returned as one file. It will be converted to short FY
#'  using [format_year()].
#' @param file_version Version of the file (individual / episode).
#' @param partnerships Optional specify a partnership (hscp2018) or
#' partnerships to select.
#' @param recids Optional specify a recid or recids to select.
#' @param dev `r lifecycle::badge("experimental")` Whether to get the file from
#' the development area (`/conf/sourcedev/Source_Linkage_File_Updates`). The
#' default (`FALSE`) will get the production file from the usual area.
#'
#' @inheritParams arrow::read_parquet
#' @details With `as_data_frame = FALSE`, the returned query is lazy. Use
#'   `dplyr::collect()` to materialise it in R, or `dplyr::compute()` for an
#'   Arrow Table. Unsupported Arrow expressions may need an earlier `collect()`.
#'   Keep the underlying SLFs available and unchanged until the query completes.
#'   Row order is not guaranteed; arrange explicitly if needed.
#'
#' @param columns `r lifecycle::badge("deprecated")` `columns` is no
#'   longer used, use `col_select` instead.
#'
#' @return The requested SLF data as a [tibble][tibble::tibble-package] or an
#' lazy [Arrow Dataset query][arrow::open_dataset].
#' @importFrom rlang .data
read_slf <- function(
  year,
  file_version = c("episode", "individual"),
  dev = FALSE,
  col_select = NULL,
  columns = lifecycle::deprecated(),
  as_data_frame = TRUE,
  partnerships = NULL,
  recids = NULL
) {
  file_path <- gen_file_path(
    year,
    file_version,
    call = rlang::caller_env(),
    dev = dev,
    ext = "parquet"
  )

  files_exist <- fs::file_access(file_path, "read")

  if (!all(files_exist)) {
    cli::cli_abort(
      c(
        "x" = "{?The/Some of the} {cli::qty(length(year))} file{?s} you
        requested don't exist or you don't have permission to read {?it/them}.",
        ">" = "Please check: {.file {file_path[!files_exist]}}",
        "i" = "For production access, contact {.email phs.source@phs.scot}."
      ),
      call = rlang::caller_env()
    )
  }

  # An unfiltered single-year tibble does not benefit from a dataset scan.
  # Use the direct Parquet reader, retaining column projection and age type.
  if (
    as_data_frame &&
      length(file_path) == 1L &&
      is.null(recids) &&
      is.null(partnerships)
  ) {
    result <- arrow::read_parquet(
      file_path,
      col_select = {{ col_select }},
      as_data_frame = TRUE
    )
    if ("age" %in% names(result)) {
      result$age <- as.integer(result$age)
    }
    return(result)
  }

  query <- scan_slf(
    as.character(file_path),
    col_select = {{ col_select }},
    partnerships = partnerships,
    recids = recids
  )

  if (as_data_frame) {
    dplyr::collect(query)
  } else {
    query
  }
}

#' Read a Source Linkage episode file
#'
#' @inherit read_slf
#' @export
#'
#' @examples
#' \dontrun{
#' read_slf_episode("1718",
#'   col_select = c("anon_chi", "dob", "demographic_cohort")
#' )
#'
#' read_slf_episode(c("1718", "1819"),
#'   col_select = c("anon_chi", "dob", "demographic_cohort"),
#'   as_data_frame = FALSE
#' )
#' }
read_slf_episode <- function(
  year,
  col_select = NULL,
  partnerships = NULL,
  recids = NULL,
  as_data_frame = TRUE,
  dev = FALSE,
  columns = lifecycle::deprecated()
) {
  if (lifecycle::is_present(columns)) {
    lifecycle::deprecate_soft(
      "0.10.0",
      "read_slf_episode(columns)",
      "read_slf_episode(col_select)"
    )
    col_select <- columns
  }
  # TODO add option to drop blank CHIs?

  data <- read_slf(
    year = year,
    col_select = {{ col_select }},
    file_version = "episode",
    partnerships = unique(partnerships),
    recids = unique(recids),
    as_data_frame = as_data_frame,
    dev = dev
  )

  return(data)
}

#' Read a Source Linkage individual file
#'
#' @inherit read_slf
#'
#' @export
#'
#' @examples
#' \dontrun{
#' read_slf_individual("1718",
#'   col_select = c("anon_chi", "dob", "hri_scot")
#' )
#' read_slf_individual(c("1718", "1819"),
#'   col_select = c("anon_chi", "dob", "hri_scot"),
#'   as_data_frame = FALSE
#' )
#' }
read_slf_individual <- function(
  year,
  col_select = NULL,
  partnerships = NULL,
  as_data_frame = TRUE,
  dev = FALSE,
  columns = lifecycle::deprecated()
) {
  if (lifecycle::is_present(columns)) {
    lifecycle::deprecate_soft(
      "0.10.0",
      "read_slf_individual(columns)",
      "read_slf_individual(col_select)"
    )
    col_select <- columns
  }
  return(
    read_slf(
      year = year,
      col_select = {{ col_select }},
      file_version = "individual",
      partnerships = unique(partnerships),
      as_data_frame = as_data_frame,
      dev = dev
    )
  )
}
