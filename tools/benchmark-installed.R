#!/usr/bin/env Rscript
# Rscript tools/benchmark-installed.R library [write-baseline|compare] [file.rds]
args <- commandArgs(TRUE)
stopifnot(length(args) %in% c(1L, 3L))
library(qvivid, lib.loc = normalizePath(args[1L], mustWork = TRUE))
version <- as.character(getNamespaceVersion("qvivid"))
cat("qvivid", version, R.version.string, R.version$platform, "\n")
cat("Median and quartiles, wall seconds per call, 7 samples after warm-up.\n")
mixed <- function(n) {
  qc <- quantum_circuit(n)
  for (layer in 1:3) {
    for (i in seq_len(n)) qc <- gate_ry(qc, i, 0.013 * (layer + i))
    for (i in seq.int(1, n - 1, 2)) qc <- gate_cx(qc, i, i + 1)
  }
  qc
}
pairs <- quantum_circuit(16) |> gate_h(3)
for (i in 1:16) {
  j <- i %% 16 + 1L
  pairs <- pairs |> gate_cx(i, j) |> gate_cz(j, i) |> gate_swap(i, j)
}
sampled <- mixed(8) |> measure(c(8, 3, 1, 2), c(1, 4, 7, 2))
cases <- list(mixed16 = mixed(16), mixed18 = mixed(18), pairs16 = pairs,
              recorded12 = mixed(12), shots100k = sampled)
batch <- c(8L, 2L, 10L, 40L, if (version == "0.1.3") 1L else 10L)
reference <- if (identical(args[2], "compare")) readRDS(args[3])
outputs <- list()
for (i in seq_along(cases)) {
  name <- names(cases)[i]
  circuit <- cases[[i]]
  shots <- if (name == "shots100k") 100000L
  run <- function() simulate_quantum(circuit, backend = "native",
    shots = shots, seed = 123, record = name == "recorded12")
  result <- run()
  outputs[[name]] <- result[c("state", "counts", "trajectory")]
  stopifnot(abs(sum(result$probabilities) - 1) < 1e-12)
  if (!is.null(reference)) {
    stopifnot(isTRUE(all.equal(outputs[[name]], reference[[name]], tolerance = 1e-12)),
              identical(result$counts, reference[[name]]$counts))
  }
  times <- replicate(7L, {
    gc()
    start <- proc.time()[["elapsed"]]
    for (j in seq_len(batch[i])) run()
    (proc.time()[["elapsed"]] - start) / batch[i]
  })
  mib <- NA_real_
  if (capabilities("profmem")) {
    trace <- tempfile()
    utils::Rprofmem(trace)
    invisible(run())
    utils::Rprofmem(NULL)
    bytes <- suppressWarnings(as.numeric(sub(" .*", "", readLines(trace))))
    mib <- sum(bytes, na.rm = TRUE) / 1024^2
    unlink(trace)
  }
  cat(sprintf("%s median %.5f Q1 %.5f Q3 %.5f allocated MiB %.2f\n",
              name, median(times), quantile(times, 0.25), quantile(times, 0.75), mib))
}
if (identical(args[2], "write-baseline")) saveRDS(outputs, args[3])
if (!is.null(reference)) cat("All state, count and trajectory comparisons passed.\n")
