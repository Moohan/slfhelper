# SLF benchmarks

Automatic pull-request reports are advisory **local synthetic signals**, not predictions of PHS performance or merge gates. Real-file testing is the authority for production performance. Calibration in December 2026 compared the original reader and the complete refactor with real SLFs: about 12.6 million episode rows/year, about 6.3 million individual rows/year, one CPU thread, and the same R/Arrow versions as CI.

## Review profile (default)

500,000 annual episode rows; 266 columns and 13 recid-clustered row groups. Separate 206-column individual files have half as many rows and six unclustered row groups. The revised fixtures approximate measured record-type and partnership selectivity using mixed recid row groups, including a sparse third matching group. They also model double episode age and beddays, structural bedday missingness, 16-byte synthetic identifiers with variable within-group cardinality, and nonmissing integer individual LTC flags. The remaining wide columns and code frequencies are synthetic approximations. Generation checks selectivity and logs compressed bytes per row; this does not establish matching Parquet min/max statistics, compression or network behaviour. The automatic report now retains the wide HSCP extract (timing and RSS), two multi-year filtered extracts (national and partnership) and projected lazy aggregation (RSS only), plus the unprojected lazy stress test. On the complete refactor, v3 matched the direction of the PHS RSS changes, but the narrow workload magnitudes were greatly underestimated. Only the wide workload has better/worse indicators; the narrow measurements are exploratory and do not classify production performance. Redundant single-year narrow and hidden-filter workloads are diagnostic-only; their correctness is covered by regression tests. Touchstone timing is limited to the wide single-HSCP episode extract, for which both settings showed substantial improvement. The unprojected lazy workload is an explicit synthetic materialisation stress test, not a real-file relative comparison (production failed in the real test). No automatic PR verdict is issued for other timing comparisons, individual-file RSS or projected eager RSS: those signals did not reproduce the real-file results. Even the retained signals need real-file validation for material reader changes. A synthetic failure to execute is still a test failure; numerical changes do not fail CI.

## Calibration profiles

Manually dispatch the benchmark workflow to compare against production, or run from the repository root against isolated installations. The workflow must be present on the default branch for manual dispatch to be available.

- `SLF_BENCH_MODE=diagnostic`: full-width fixtures, all original workloads, up to two million annual rows. Results are diagnostics only.
- `SLF_BENCH_MODE=scale`: 27 episode / 25 individual columns, keeping the projected columns and filters but omitting unused wide columns. Run at 500k, 2m, 4m, 8m or 12m rows to test whether the direction changes with scale. Excludes full-file, wide and unprojected lazy workloads. This is a deliberate reduced-width approximation, not a replacement for full-width measurements.
- `SLF_BENCH_EXTENDED=1`: five-year workloads, opt-in only.

Use the same fixture for both versions, same Arrow version and one CPU thread. Large runs may exceed hosted runner memory; start small and increase gradually. The manual workflow runs three fresh-process RSS and elapsed-time measurements per version, alternating order; Touchstone is run only for the review timing workload on PRs.

Example paired local measurement (set BASE_LIB and HEAD_LIB to the absolute paths of the separately installed package libraries, each containing slfhelper):
```sh
export SLF_BENCH_MODE=scale SLF_BENCH_ROWS=2000000 SLF_BENCH_THREADS=1
Rscript touchstone/measure.R generate /tmp/slf-bench
set -e
: "${BASE_LIB:?Set the production library directory}"
: "${HEAD_LIB:?Set the refactor library directory}"
workloads=$(Rscript touchstone/measure.R list)
for workload in $workloads; do
  for repeat in 1 2 3; do
    versions="base head"
    if [ "$repeat" -eq 2 ]; then versions="head base"; fi
    for version in $versions; do
      if [ "$version" = base ]; then lib=$BASE_LIB; else lib=$HEAD_LIB; fi
      echo "$version / $workload / $repeat"
      R_LIBS="$lib:${R_LIBS:-}" /usr/bin/time -f 'peak_rss_kib=%M elapsed_seconds=%e' Rscript touchstone/measure.R "$workload" /tmp/slf-bench
    done
  done
done
```

Compare the median RSS and the reported workload elapsed seconds across each pair of libraries, not the total process startup time. Use `production` instead of the fixture directory within PHS to run against actual files; prefer the pinned real-file benchmark script for reproducible paired comparisons. Do not publish patient-level outputs. CI RSS includes process startup and native allocations; 5% is a practical noise band, not a confidence interval. Timing is local, and warm-cache Touchstone measurements and fresh-process elapsed time are not interchangeable.
