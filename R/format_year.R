#' Format a year into the correct short FY format
#'
#' @inheritParams gen_file_path
#'
#' @return Year correctly formatted into short FY e.g. '1718'
format_year <- function(year) {
  year <- as.character(year)
  valid <- grepl("^(20)?[0-9]{2}/?[0-9]{2}$|^20[0-9]{2}/20[0-9]{2}$", year)
  short <- sub("^20([0-9]{2})/20([0-9]{2})$", "\\1\\2", year)
  short <- gsub("/", "", short, fixed = TRUE)
  result <- substr(short, nchar(short) - 3L, nchar(short))
  result[!valid | is.na(year)] <- NA_character_
  result
}
