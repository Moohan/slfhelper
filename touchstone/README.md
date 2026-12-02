# SLF benchmarks

These are synthetic data only. Automatic PR comparisons use 500,000 rows per annual episode file (three years, 215 columns, mixed record types and data types). This is a compromise: a full 11-million-row annual file can exceed a hosted runner's memory when the old implementation materialises several years. CI measures local storage, not PHS network throughput. The synthetic row groups deliberately contain mixed records, so they do not assume that the published files are clustered.

The workflow compares each PR against its immediate parent. Manually dispatch it from the final branch to compare against production with 500,000, 1 million or 2 million rows per annual file. Manual dispatch runs RSS and elapsed-time measurements (not Touchstone confidence intervals). Large runs can exhaust memory, especially for the original reader.

For a local comparison, install each package version in its own R library. Run from the repository root:

```sh
SLF_BENCH_ROWS=500000 Rscript touchstone/measure.R generate /tmp/slf-bench
for workload in $(Rscript touchstone/measure.R list); do
  /usr/bin/time -v Rscript touchstone/measure.R "$workload" /tmp/slf-bench
done
```

Within PHS, use `production` instead of the fixture directory to run against actual SLFs. Start with narrower workloads in a small session; a full-file or old multi-year eager read may run out of memory. Run each version in a fresh R process, using the same dependencies. Repeat measurements, and distinguish first reads from warm-cache reads. Never publish patient-level outputs.

CI uses one Arrow CPU thread to represent a small Workbench session (override SLF_BENCH_THREADS locally), 15 Touchstone repetitions per branch and three fresh-process RSS repetitions per branch with alternating order. Peak RSS includes R and native Arrow memory. The PR comment shows base-to-head RSS with a ±5% practical noise band (not a statistical confidence interval), plus the Touchstone timing confidence intervals. Detailed measurements remain in the artifacts. For meaningful network and real-size results, run within PHS.
