#' Episode file variables
#'
#' The names of the variables in the episode files,
#' in standard producer order; some columns may be absent in historical files.
#'
#' @name ep_file_vars
#' @docType data
#' @keywords data
"ep_file_vars"

#' Individual file variables
#'
#' The names of the variables in the individual files,
#' in standard producer order; some columns may be absent in historical files.
#'
#' @name indiv_file_vars
#' @docType data
#' @keywords data
"indiv_file_vars"

#' Demographic variables
#'
#' A vector containing the names of the demographic variables, using the current producer's 2022 urban-rural classification.
#'
#' @name demog_vars
#' @docType data
#' @keywords data
"demog_vars"

#' LTC variables
#'
#' A vector containing the names of the
#' Long Term Condition (LTC) variables.
#'
#' @name ltc_vars
#' @docType data
#' @keywords data
"ltc_vars"

#' Episode file bedday variables
#'
#' A vector containing the names of the
#' bedday related variables in the
#' episode file.
#'
#' @name ep_file_bedday_vars
#' @docType data
#' @keywords data
"ep_file_bedday_vars"

#' Episode file cost variables
#'
#' A vector containing the names of the
#' cost related variables in the
#' episode file.
#'
#' @name ep_file_cost_vars
#' @docType data
#' @keywords data
"ep_file_cost_vars"

#' HSCP name / code lookup
#'
#' A [tibble][tibble::tibble-package]
#' containing the names and codes (hscp2018 configuration) of partnerships.
#' To be used with the \code{partnership} parameter when reading files.
#'
#' @format A [tibble][tibble::tibble-package] with 31 rows and 2 variables:
#' \describe{
#'   \item{partnership_name}{The official name of the Partnership}
#'   \item{hscp2018}{The hscp2018 standard code S370000??}
#' }
#' @name partnerships
#' @docType data
#' @keywords data
"partnerships"

#' Recid name / description lookup
#'
#' A [tibble][tibble::tibble-package]
#' containing the names and description of the recids.
#' To be used with the \code{recid} parameter when reading the episode files.
#'
#' @format A [tibble][tibble::tibble-package] with 18 rows and 2 variables:
#' \describe{
#'   \item{recid}{The short-form recid}
#'   \item{Description}{A description of the recid}
#' }
#' @name recids
#' @docType data
#' @keywords data
"recids"

#' A [tibble][tibble::tibble-package] containing an example
#' cohort of CHI numbers under different variable names.
#' It is used for testing and to illustrate examples.
#' It is likely that many of the 'chi numbers' are not valid.
#'
#' @name chi_cohort
#' @docType data
#' @keywords data
"chi_cohort"

#' Social Care Partnership names / sending location code / LCA code lookup
#'
#' A [tibble][tibble::tibble-package]
#' containing the names and codes (sending location/LCA configuration) of social care
#' partnerships.
#'
#' To be used with the \code{sc_partnerships} parameter when reading files.
#'
#' @format A [tibble][tibble::tibble-package] with 32 rows and 3 variables:
#' \describe{
#'   \item{partnership_name}{The official name of the Partnership}
#'   \item{lca}{The coresponding LCA code 05L}
#'   \item{sending_location}{The sending_location standard code 100L}
#' }
#' @name sc_partnerships
#' @docType data
#' @keywords data
"sc_partnerships"
