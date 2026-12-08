# Synthetic layout calibrated to aggregate real-file diagnostics, not real rows.
# No source records or real identifier distributions are used.
fixture_years <- function() {
  if (identical(Sys.getenv("SLF_BENCH_EXTENDED"), "1")) {
    c("2021", "2122", "2223", "2324", "2425")
  } else {
    c("2223", "2324", "2425")
  }
}

make_fixtures <- function(dir, n = 500000L) {
  stopifnot(length(n) == 1L, !is.na(n), n >= 13000L)
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  set.seed(42)
  scale <- identical(Sys.getenv("SLF_BENCH_MODE"), "scale")
  if (!scale && n > 2000000L) {
    stop(
      "Use SLF_BENCH_MODE=scale above two million rows to avoid wide allocations."
    )
  }
  episode_width <- if (scale) 27L else 266L
  individual_width <- if (scale) 25L else 206L
  ltc_columns <- c(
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
    "congen",
    "bloodbfo",
    "endomet",
    "digestive"
  )
  # Rounded, deliberately approximate group proportions; not copied records.
  # The older presence-only diagnostic found a third, very sparse 01B group.
  episode_profile <- function(year) {
    list(
      one = c(.001, rep(0, 10), .80, .90),
      five = c(
        .40,
        1,
        .30,
        .45,
        .98,
        if (year == "2324") .05 else 0,
        rep(0, 5),
        .82,
        .94
      ),
      distinct = c(.45, .65, .55, .65, .75, rep(1, 6), .45, .40),
      beddays = c(.07, rep(0, 10), .90, 1)
    )
  }

  make_data <- function(year, rows, width, episode) {
    hscps <- sprintf("S370%05d", seq_len(32L))
    draw_hscp <- function(n, one, three) {
      sample(
        hscps,
        n,
        TRUE,
        prob = c(one, rep((three - one) / 2, 2), rep((1 - three) / 29, 29))
      )
    }
    if (episode) {
      profile <- episode_profile(year)
      chunk <- ceiling(rows / 13L)
      groups <- lapply(seq_len(13L), function(g) {
        size <- min(chunk, rows - (g - 1L) * chunk)
        n_one <- round(size * profile$one[g])
        n_five <- round(size * profile$five[g])
        # A pure non-selected record type in the non-matching groups.
        other <- c("DD", "HC")[(g %% 2L) + 1L]
        selected <- c("00B", "GLS", "04B", "AE2")[(g %% 4L) + 1L]
        recid <- sample(c(
          rep("01B", n_one),
          rep(selected, n_five - n_one),
          rep(other, size - n_five)
        ))
        # Partnership and record type are not independent on real SLFs.
        hscp <- draw_hscp(size, .045, .11)
        five <- recid %in% c("01B", "GLS", "04B", "00B", "AE2")
        hscp[five] <- draw_hscp(sum(five), .03, .075)
        hscp[recid == "01B"] <- draw_hscp(sum(recid == "01B"), .025, .08)
        distinct <- max(1L, round(size * profile$distinct[g]))
        ids <- sprintf("S%015d", sample(rep_len(seq_len(distinct), size)))
        age <- as.double(sample(0:100, size, TRUE))
        beddays <- rep(NA_real_, size)
        present <- sample.int(size, round(size * profile$beddays[g]))
        beddays[present] <- as.double(sample(0:30, length(present), TRUE))
        if (g == 1L) {
          ids[sample.int(size, round(.05 * size))] <- NA_character_
          hscp[sample.int(size, round(.02 * size))] <- NA_character_
          age[sample.int(size, round(.04 * size))] <- NA_real_
        }
        tibble::tibble(
          year = rep(year, size),
          anon_chi = ids,
          hscp2018 = hscp,
          age = age,
          recid = recid,
          yearstay = beddays
        )
      })
      data <- dplyr::bind_rows(groups)
    } else {
      data <- tibble::tibble(
        year = rep(year, rows),
        anon_chi = sprintf("S%015d", seq_len(rows)),
        hscp2018 = draw_hscp(rows, .04, .11),
        age = sample(0:100, rows, TRUE)
      )
    }
    for (name in ltc_columns) {
      data[[name]] <- sample(c(0L, 1L), rows, TRUE, prob = c(.90, .10))
    }
    data$dob <- as.Date("1900-01-01") + sample.int(40000L, rows, TRUE)
    data$cost_total_net <- round(rexp(rows, 1 / 500), 2)
    # Mixed types and structural missingness in episode-specific fields.
    # This is a plausible synthetic approximation, not a fitted distribution.
    for (i in seq_len(width - ncol(data))) {
      column <- switch(
        as.character(i %% 4L),
        "0" = sample(c(NA_integer_, 0:10), rows, TRUE),
        "1" = sample(c(NA_character_, LETTERS), rows, TRUE),
        "2" = sample(c(NA_real_, 0, 5.5, 100.25), rows, TRUE),
        "3" = sample(c(NA_integer_, 0L, 1L), rows, TRUE)
      )
      if (episode && i %% 3L == 0L) {
        column[
          data$recid !=
            c("01B", "GLS", "04B", "00B", "AE2", "DD", "HC")[(i %% 7L) + 1L]
        ] <- NA
      }
      data[[sprintf("variable_%03d", i)]] <- column
    }
    data
  }

  for (year in fixture_years()) {
    # Scaled row groups with mixed record types and realistic selectivity.
    extra <- as.integer(year == "2324")
    episode_path <- file.path(
      dir,
      paste0("source-episode-file-", year, ".parquet")
    )
    data <- make_data(year, n, episode_width, TRUE)
    arrow::write_parquet(
      data,
      episode_path,
      chunk_size = ceiling(n / 13L),
      compression = "zstd"
    )
    rm(data)
    gc()

    # Separate individual files: approximately half the rows, 206 columns,
    # six row groups with HSCPs mixed throughout.
    rows <- n %/% 2L
    individual_path <- file.path(
      dir,
      paste0("source-individual-file-", year, ".parquet")
    )
    data <- make_data(year, rows, individual_width, FALSE)
    arrow::write_parquet(
      data,
      individual_path,
      chunk_size = ceiling(rows / 6L),
      compression = "zstd"
    )
    rm(data)
    gc()

    # Check the physical files, not merely the intended generation recipe.
    ep <- arrow::ParquetFileReader$create(episode_path)
    ind <- arrow::ParquetFileReader$create(individual_path)
    stopifnot(
      ep$num_row_groups == 13L,
      ep$num_columns == episode_width,
      ind$num_row_groups == 6L,
      ind$num_columns == individual_width
    )
    ep_indices <- match(c("recid", "hscp2018"), names(ep$GetSchema())) - 1L
    ind_index <- match("hscp2018", names(ind$GetSchema())) - 1L
    recids <- c("01B", "GLS", "04B", "00B", "AE2")
    hits <- vapply(
      seq_len(ep$num_row_groups) - 1L,
      function(i) {
        d <- as.data.frame(ep$ReadRowGroup(i, column_indices = ep_indices))
        c(
          sum(d$recid == "01B"),
          sum(d$recid %in% recids),
          sum(d$recid == "01B" & d$hscp2018 %in% "S37000001"),
          sum(d$recid %in% recids & d$hscp2018 %in% sprintf("S370%05d", 1:3))
        )
      },
      numeric(4L)
    )
    ind_hits <- vapply(
      seq_len(ind$num_row_groups) - 1L,
      function(i) {
        d <- as.data.frame(ind$ReadRowGroup(i, column_indices = ind_index))
        sum(d$hscp2018 %in% "S37000001")
      },
      numeric(1L)
    )
    rates <- rowSums(hits) / n
    # Validate both row-group presence and overall selectivity. The sparse
    # group need not contain the chosen HSCP at small fixture sizes.
    stopifnot(
      sum(hits[1L, ] > 0) == 3L,
      sum(hits[2L, ] > 0) == 7L + extra,
      all(ind_hits > 0),
      abs(rates[1L] - .132) < .01,
      abs(rates[2L] - .375) < .02,
      abs(rates[3L] - .0033) < .002,
      abs(rates[4L] - .028) < .006,
      abs(sum(ind_hits) / rows - .04) < .01
    )
    message(
      year,
      ": episode match percentages: ",
      paste(round(100 * rates, 2), collapse = ", "),
      "; individual HSCP: ",
      round(100 * sum(ind_hits) / rows, 2),
      "%; compressed bytes/row (episode, individual): ",
      round(file.info(episode_path)$size / n, 1),
      ", ",
      round(file.info(individual_path)$size / rows, 1)
    )
  }
  invisible(dir)
}

use_fixtures <- function(dir) {
  # Works on the baseline too, before configurable paths are introduced.
  ns <- asNamespace("slfhelper")
  unlockBinding("gen_file_path", ns)
  assign(
    "gen_file_path",
    function(year, file_version, ...) {
      file.path(
        dir,
        paste0("source-", file_version, "-file-", year, ".parquet")
      )
    },
    envir = ns
  )
  lockBinding("gen_file_path", ns)
}
