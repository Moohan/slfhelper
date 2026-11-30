# Run in a fresh R process per workload, outside fixture generation.
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) == 2L)
source("touchstone/fixtures.R")
source("touchstone/workloads.R")
if (args[1] == "generate") {
  make_fixtures(args[2], as.integer(Sys.getenv("SLF_BENCH_ROWS", "100000")))
} else {
  if (args[2] != "production") {
    use_fixtures(args[2])
  }
  elapsed <- system.time(result <- run_workload(args[1]))[["elapsed"]]
  cat(
    "workload:",
    args[1],
    "elapsed_seconds:",
    elapsed,
    "rows:",
    nrow(result),
    "\n"
  )
  if (file.exists("/proc/self/status")) {
    cat(grep("^VmHWM:", readLines("/proc/self/status"), value = TRUE), "\n")
  }
}
