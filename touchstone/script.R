touchstone::branch_install(install_dependencies = FALSE)
touchstone::pin_assets("touchstone/fixtures.R", "touchstone/workloads.R")
fixtures <- touchstone::path_pinned_asset("touchstone", "fixtures.R")
workloads <- touchstone::path_pinned_asset("touchstone", "workloads.R")
source(fixtures)
dir <- tempfile("slf-benchmark-")
make_fixtures(dir, as.integer(Sys.getenv("SLF_BENCH_ROWS", "100000")))
for (name in c("national", "local", "wide", "lazy", "individual")) {
  touchstone::benchmark_run(
    expr_before_benchmark = {
      source(!!fixtures)
      source(!!workloads)
      use_fixtures(!!dir)
    },
    !!name := run_workload(!!name),
    n = 5
  )
}
touchstone::benchmark_analyze()
