# Run in a fresh R process per workload, outside fixture generation.
args <- commandArgs(trailingOnly = TRUE)
source("touchstone/fixtures.R")
source("touchstone/workloads.R")
if (identical(args, "list")) {
  cat(benchmark_names, sep = "\n")
  quit(save = "no")
}
stopifnot(length(args) == 2L)
if (args[1] == "generate") {
  make_fixtures(args[2], as.integer(Sys.getenv("SLF_BENCH_ROWS", "500000")))
} else {
  if (args[2] != "production") {
    use_fixtures(args[2])
  }
  arrow::set_cpu_count(as.integer(Sys.getenv("SLF_BENCH_THREADS", "1")))
  gc()
  if (file.exists("/proc/self/status")) {
    cat(grep("^VmRSS:", readLines("/proc/self/status"), value = TRUE), "\n")
  }
  delta <- system.time(result <- run_workload(args[1]))
  elapsed <- delta[["elapsed"]]
  cat(
    "workload:",
    args[1],
    "elapsed_seconds:",
    elapsed,
    "cpu_seconds:",
    sum(delta[c("user.self", "sys.self")]),
    "rows:",
    nrow(result),
    "\n"
  )
  if (file.exists("/proc/self/status")) {
    cat(grep("^VmHWM:", readLines("/proc/self/status"), value = TRUE), "\n")
  }
}
