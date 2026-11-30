# SLF benchmarks

All fixtures contain generated data only. Run from the repository root. Install the package being tested into an isolated R library, then run:

```sh
Rscript touchstone/measure.R generate /tmp/slf-bench
for workload in national local wide lazy individual; do
  /usr/bin/time -v Rscript touchstone/measure.R "$workload" /tmp/slf-bench
done
```

Set SLF_BENCH_ROWS to increase the number of rows per year. To measure real files in PHS, replace the directory argument with production (no fixture generation required). Run only within the approved environment, and do not publish patient-level outputs. Peak RSS (VmHWM and GNU time) includes native memory, unlike R heap allocations. Compare fresh processes with the same dependency versions and repeat runs; network and page cache effects differ from GitHub CI.

The PR workflow runs Touchstone against the immediate base and head commits on R 4.6.1 and publishes timing confidence intervals and plots alongside the independent peak-RSS results. The comment is updated in place for same-repository PRs; fork PRs retain read-only permissions and can inspect the artifacts and job summary. Manual workflow dispatch runs the RSS benchmark only. CI local-disk performance is not representative of PHS network storage.
