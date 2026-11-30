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
#'
#' @param columns `r lifecycle::badge("deprecated")` `columns` is no
#'   longer used, use `col_select` instead.
#'
#' @return The requested SLF data as a [tibble][tibble::tibble-package] or an
#' [Arrow Table][arrow::arrow-package].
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

  slf_table <- purrr::map(
    file_path,
    function(file_path) {
      slf_table <- arrow::read_parquet(
        file_path,
        col_select = {{ col_select }},
        as_data_frame = FALSE
      )

      selected_columns <- names(slf_table)

      # Check if recid/hscp is among the selected columns
      recid_present <- "recid" %in% selected_columns
      hscp_present <- "hscp2018" %in% selected_columns
      age_present <- "age" %in% selected_columns

      # check if we need add extra recid/hscp to do filter
      # remember to remove recid/hscp later
      add_extra_recid <- !recid_present && !is.null(recids)
      add_extra_hscp <- !hscp_present && !is.null(partnerships)

      col_select2 <- if (add_extra_recid && add_extra_hscp) {
        c("recid", "hscp2018")
      } else if (add_extra_recid && !add_extra_hscp) {
        c("recid")
      } else if (!add_extra_recid && add_extra_hscp) {
        c("hscp2018")
      } else {
        c("")
      }

      # If "recid" is not in col_select but was filtered by recids, ensure it's in the dataframe
      if (!identical(col_select2, "")) {
        # Read the "recid" and/or "hscp2018" column separately and
        # bind with the filtered dataframe
        slf_table <- slf_table %>%
          cbind(
            # bind_cols does not work
            arrow::read_parquet(
              file_path,
              col_select = dplyr::all_of(col_select2),
              as_data_frame = FALSE
            )
          )
      }

      # filter
      if (!is.null(recids)) {
        slf_table <- slf_table %>%
          dplyr::filter(.data$recid %in% recids)
      }
      if (!is.null(partnerships)) {
        slf_table <- slf_table %>%
          dplyr::filter(.data$hscp2018 %in% partnerships)
      }

      # remove hscp recid
      if (add_extra_recid) {
        slf_table <- slf_table %>% dplyr::select(-c("recid"))
      }
      if (add_extra_hscp) {
        slf_table <- slf_table %>% dplyr::select(-c("hscp2018"))
      }

      if (age_present) {
        slf_table <- slf_table %>%
          dplyr::mutate(age = as.integer(.data$age))
      }

      return(slf_table)
    }
  )

  # Collapse the list to a single Arrow Table object
  if (length(slf_table) == 1) {
    slf_table <- slf_table[[1]]
  } else {
    slf_table <- purrr::reduce(slf_table, dplyr::union_all)
  }

  if (as_data_frame) {
    return(dplyr::collect(slf_table))
  } else {
    return(slf_table)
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
