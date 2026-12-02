# Install both exact refs with the same dependencies already provisioned by
# setup-r-dependencies. Touchstone v1's branch_install() unconditionally calls
# remotes::install_deps(), even when install_dependencies = FALSE.
install_benchmark_branch <- function(branch) {
  library_dir <- file.path(touchstone::dir_touchstone(), "lib", branch)
  dir.create(library_dir, recursive = TRUE, showWarnings = FALSE)
  library_dir <- normalizePath(library_dir)
  worktree <- tempfile("slf-touchstone-")
  if (
    system2(
      "git",
      c("worktree", "add", "--detach", shQuote(worktree), shQuote(branch))
    ) !=
      0L
  ) {
    stop("Could not check out benchmark branch: ", branch)
  }
  on.exit(
    system2("git", c("worktree", "remove", "--force", shQuote(worktree))),
    add = TRUE
  )
  status <- system2(
    file.path(R.home("bin"), "R"),
    c(
      "CMD",
      "INSTALL",
      shQuote(paste0("--library=", library_dir)),
      shQuote(worktree)
    )
  )
  if (status != 0L) {
    stop("Could not install benchmark branch: ", branch)
  }
}

if (identical(Sys.getenv("GITHUB_ACTIONS"), "true")) {
  for (branch in c(
    Sys.getenv("GITHUB_BASE_REF"),
    Sys.getenv("GITHUB_HEAD_REF")
  )) {
    install_benchmark_branch(branch)
  }
} else {
  touchstone::branch_install()
}

touchstone::pin_assets("touchstone/fixtures.R", "touchstone/workloads.R")
fixtures <- touchstone::path_pinned_asset("touchstone", "fixtures.R")
workloads <- touchstone::path_pinned_asset("touchstone", "workloads.R")
source(fixtures)
dir <- tempfile("slf-benchmark-")
make_fixtures(dir, as.integer(Sys.getenv("SLF_BENCH_ROWS", "500000")))
source(workloads)
for (name in benchmark_names) {
  touchstone::benchmark_run(
    expr_before_benchmark = {
      source(!!fixtures)
      source(!!workloads)
      use_fixtures(!!dir)
      arrow::set_cpu_count(as.integer(Sys.getenv("SLF_BENCH_THREADS", "1")))
    },
    !!name := run_workload(!!name),
    n = 15
  )
}
# Touchstone v1 discovers records only one directory deep. Explicit names
# also work when the stacked branch refs contain slashes.
touchstone::benchmark_analyze(names = tibble::tibble(name = benchmark_names))
