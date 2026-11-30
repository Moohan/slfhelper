#' Match on CHI numbers to a dataset using anon_chi
#'
#' @param data a [tibble][tibble::tibble-package] or data frame
#' @param anon_chi_var Anon CHI variable: the name of the variable
#' containing anonymised CHI (default is anon_chi)
#' @param drop Optional boolean indicating whether the existing `anon_chi_var`
#' should be dropped - default is TRUE
#'
#' @details Base64 identifiers are reversible and must be handled as sensitive data.
#' @return a [tibble][tibble::tibble-package]
#' @export
#'
#' @examples
#' \dontrun{
#' slf_1718 <- read_slf_individual("1718")
#' get_chi(slf_1718)
#' get_chi(slf_1718, drop = FALSE)
#' }
get_chi <- function(data, anon_chi_var = "anon_chi", drop = TRUE) {
  validate_identifier_columns(data, anon_chi_var, "chi")
  values <- data[[anon_chi_var]]
  unique_values <- unique(values)
  data[["chi"]] <- convert_anon_chi_to_chi(unique_values)[
    match(values, unique_values)
  ]
  finish_identifier_conversion(data, anon_chi_var, "chi", drop)
}

convert_anon_chi_to_chi <- function(anon_chi) {
  vapply(
    anon_chi,
    function(value) {
      if (is.na(value) || !nzchar(value)) {
        return(NA_character_)
      }
      tryCatch(
        {
          decoded <- openssl::base64_decode(value)
          # Retain the existing encoding for SLF digit strings, including zeros.
          if (!identical(openssl::base64_encode(decoded), value)) {
            stop("Invalid encoding")
          }
          rawToChar(decoded)
        },
        error = function(e) {
          cli::cli_abort("Invalid Base64 identifier supplied to get_chi().")
        }
      )
    },
    character(1),
    USE.NAMES = FALSE
  )
}

validate_identifier_columns <- function(data, from, to) {
  if (
    !is.character(from) ||
      length(from) != 1L ||
      is.na(from) ||
      !from %in% names(data)
  ) {
    cli::cli_abort("The source identifier column does not exist.")
  }
  if (to %in% names(data)) {
    cli::cli_abort("Destination column {.val {to}} already exists.")
  }
  if (!is.character(data[[from]])) {
    cli::cli_abort("The source identifier column must be character.")
  }
}

finish_identifier_conversion <- function(data, from, to, drop) {
  data <- dplyr::relocate(
    data,
    tidyselect::all_of(to),
    .after = tidyselect::all_of(from)
  )
  if (drop) {
    data <- dplyr::select(data, -tidyselect::all_of(from))
  }
  data
}
