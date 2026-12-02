# Inspect schemas only; no episode rows are loaded during query construction.
scan_slf <- function(
  paths,
  col_select = NULL,
  partnerships = NULL,
  recids = NULL
) {
  paths <- unique(paths)
  datasets <- purrr::map(
    paths,
    ~ arrow::open_dataset(.x, format = "parquet", partitioning = NULL)
  )
  schemas <- purrr::map(datasets, ~ .x$schema)
  first_schema <- schemas[[1L]]
  same_schema <- length(schemas) == 1L ||
    all(purrr::map_lgl(
      schemas[-1L],
      ~ identical(.x$ToString(), first_schema$ToString()) &&
        identical(.x$metadata, first_schema$metadata)
    ))

  prototype <- if (same_schema) {
    first_schema
  } else {
    fields <- unlist(purrr::map(schemas, ~ .x$fields), recursive = FALSE)
    field_names <- purrr::map_chr(fields, ~ .x$name)
    arrow::schema(fields[!duplicated(field_names)])
  }
  all_columns <- names(prototype)
  selection <- rlang::enquo(col_select)
  selected <- if (rlang::quo_is_null(selection)) {
    all_columns
  } else {
    all_columns[unname(tidyselect::eval_select(
      selection,
      as.data.frame(prototype)
    ))]
  }

  if (!length(selected)) {
    cli::cli_abort("Select at least one SLF column.")
  }

  filter_columns <- c(
    if (!is.null(recids)) "recid",
    if (!is.null(partnerships)) "hscp2018"
  )
  for (i in seq_along(schemas)) {
    absent <- setdiff(filter_columns, names(schemas[[i]]))
    if (length(absent)) {
      cli::cli_abort(
        "Filter column(s) {.val {absent}} missing from {.file {paths[i]}}."
      )
    }
  }

  # Identical annual schemas need no per-column reconciliation. In particular,
  # reuse the dataset for a single file instead of opening its footer twice.
  schema <- if (same_schema) {
    first_schema
  } else {
    required <- union(selected, filter_columns)
    target <- purrr::map(required, function(column) {
      present <- purrr::map_lgl(schemas, ~ column %in% names(.x))
      types <- purrr::map(schemas[present], ~ .x$GetFieldByName(column)$type)
      if (!all(present)) {
        cli::cli_warn(c(
          "Column {.val {column}} is absent from some requested SLFs.",
          "i" = "Returning typed missing values for {.file {basename(paths[!present])}}."
        ))
      }
      arrow::field(column, reconcile_slf_type(types, column, paths[present]))
    })
    arrow::schema(target)
  }

  query <- if (length(datasets) == 1L) {
    datasets[[1L]]
  } else if (same_schema) {
    arrow::open_dataset(datasets, schema = schema)
  } else {
    arrow::open_dataset(
      paths,
      format = "parquet",
      schema = schema,
      partitioning = NULL
    )
  }
  if (!is.null(recids)) {
    query <- dplyr::filter(query, .data$recid %in% !!recids)
  }
  if (!is.null(partnerships)) {
    query <- dplyr::filter(query, .data$hscp2018 %in% !!partnerships)
  }
  query <- dplyr::select(query, tidyselect::all_of(selected))
  if (
    "age" %in%
      selected &&
      !schema$GetFieldByName("age")$type$Equals(arrow::int32())
  ) {
    query <- dplyr::mutate(query, age = as.integer(.data$age))
  }
  query
}

# Safe widening for common historical SLF type changes. Do not silently
# coerce identifier strings or lose precision converting int64 to double.
reconcile_slf_type <- function(types, column, paths) {
  non_null <- purrr::discard(types, ~ .x$Equals(arrow::null()))
  if (!length(non_null)) {
    return(arrow::null())
  }
  first <- non_null[[1L]]
  if (all(purrr::map_lgl(non_null, ~ .x$Equals(first)))) {
    return(first)
  }
  labels <- purrr::map_chr(non_null, ~ .x$ToString())
  signed <- c("int8", "int16", "int32", "int64")
  if (all(labels %in% signed)) {
    return(non_null[[which.max(match(labels, signed))]])
  }
  if (all(labels %in% c("int8", "int16", "int32", "float", "double"))) {
    return(arrow::float64())
  }
  cli::cli_abort(c(
    "Incompatible types for SLF column {.val {column}}.",
    "i" = "{.file {basename(paths)}}: {.val {purrr::map_chr(types, ~ .x$ToString())}}."
  ))
}
