#' Match on anon_chi to a dataset using CHI numbers
#'
#' @param chi_cohort a [tibble][tibble::tibble-package] or data frame.
#' @param chi_var CHI variable: the name of the variable containing CHI
#' (default is chi).
#' @param drop Optional boolean indicating whether the existing `chi_var`
#' should be dropped - default is TRUE.
#' @param check Optional boolean, should the CHIs be checked using
#' [phsmethods::chi_check()] - default is TRUE. If unavailable, warn and
#'   continue without validation.
#' @details The resulting identifier is reversible Base64, not anonymisation.
#'
#'
#' @return a [tibble][tibble::tibble-package]
#' @export
#'
#' @examples
#' \dontrun{
#' chi_cohort |> get_anon_chi()
#' chi_cohort |> get_anon_chi(chi_var = "upi_number")
#' }
get_anon_chi <- function(
  chi_cohort,
  chi_var = "chi",
  drop = TRUE,
  check = TRUE
) {
  validate_identifier_columns(chi_cohort, chi_var, "anon_chi")
  values <- chi_cohort[[chi_var]]
  unique_values <- unique(values)
  index <- match(values, unique_values)

  if (check) {
    if (rlang::is_installed("phsmethods")) {
      checked <- phsmethods::chi_check(unique_values)
      invalid <- !(checked %in%
        c("Valid CHI", "Missing (Blank)", "Missing (NA)"))
      if (any(invalid)) {
        counts <- tabulate(index, nbins = length(unique_values))
        n_invalid <- sum(counts[invalid])
        cli::cli_warn(
          "{n_invalid} input CHI value{?s} failed validation; conversion will continue."
        )
      }
    } else {
      cli::cli_warn(
        "CHI validation skipped because {.pkg phsmethods} is unavailable."
      )
    }
  }

  chi_cohort[["anon_chi"]] <- convert_chi_to_anon_chi(unique_values)[index]
  finish_identifier_conversion(chi_cohort, chi_var, "anon_chi", drop)
}

convert_chi_to_anon_chi <- function(chi) {
  vapply(
    chi,
    function(value) {
      if (is.na(value) || !nzchar(value)) {
        return(NA_character_)
      }
      openssl::base64_encode(value)
    },
    character(1),
    USE.NAMES = FALSE
  )
}
