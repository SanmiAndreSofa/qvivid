#!/usr/bin/env Rscript
# From the package root, with both packages installed:
# Rscript --vanilla tools/compare-peers.R [qvivid-library] [qsimulatR-library]
# Uses the ordinary R library search path when paths are omitted.
# Times the public workflow from initialization to amplitudes. qsimulatR
# applies each gate immediately and constructs basis labels by default.
# qvivid builds a circuit first and computes probabilities in its result.
# This is neither a kernel-only comparison nor a benchmark for every package.

paths <- commandArgs(trailingOnly = TRUE)
if (length(paths) > 2L) stop("Expected up to two R library directories.")
if (length(paths)) {
  paths <- normalizePath(paths, mustWork = TRUE)
  for (i in seq_along(paths)) {
    pkg <- c("qvivid", "qsimulatR")[i]
    if (!file.exists(file.path(paths[i], pkg, "DESCRIPTION"))) {
      stop("Missing installed ", pkg, " in ", paths[i])
    }
    loadNamespace(pkg, lib.loc = paths[i])
  }
}
for (pkg in c("qvivid", "qsimulatR")) {
  ns <- loadNamespace(pkg)
  cat(pkg, getNamespaceVersion(ns), getNamespaceInfo(ns, "path"), "\n")
}
cat(R.version.string, R.version$platform, Sys.info()[["release"]], "\n")
cat("CPU:", Sys.getenv("PROCESSOR_IDENTIFIER", unset = "see host details"), "\n")

# A sparse GHZ circuit, then optionally a dense, complex-valued state with
# different angles on every qubit and CNOTs in the opposite direction.
run_qvivid <- function(n, dense, backend = "native") {
  circuit <- qvivid::gate_h(qvivid::quantum_circuit(n), 1L)
  for (i in 2:n) circuit <- qvivid::gate_cx(circuit, i - 1L, i)
  if (dense) {
    for (i in seq_len(n)) {
      circuit <- qvivid::gate_ry(circuit, i, 0.17 * i)
      circuit <- qvivid::gate_rz(circuit, i, -0.23 * i)
    }
    for (i in n:2) circuit <- qvivid::gate_cx(circuit, i, i - 1L)
  }
  qvivid::simulate_quantum(circuit, backend = backend)$state
}

run_qsimulatR <- function(n, dense) {
  state <- qsimulatR::H(1L) * qsimulatR::qstate(nbits = n)
  for (i in 2:n) state <- qsimulatR::CNOT(c(i - 1L, i)) * state
  if (dense) {
    for (i in seq_len(n)) {
      state <- qsimulatR::Ry(i, 0.17 * i) * state
      state <- qsimulatR::Rz(i, -0.23 * i) * state
    }
    for (i in n:2) state <- qsimulatR::CNOT(c(i, i - 1L)) * state
  }
  state@coefs
}

# GHZ alone cannot detect reversed bit order. This independent oracle
# requires support on |000> and |011> (qubit 1 is least significant).
probe <- qvivid::quantum_circuit(3L) |>
  qvivid::gate_h(1L) |>
  qvivid::gate_cx(1L, 2L)
probe_peer <- qsimulatR::CNOT(c(1L, 2L)) *
  (qsimulatR::H(1L) * qsimulatR::qstate(nbits = 3L))
target <- complex(8L)
target[c(1L, 4L)] <- 1 / sqrt(2)
stopifnot(
  max(Mod(qvivid::simulate_quantum(probe, backend = "native")$state - target)) < 1e-12,
  max(Mod(probe_peer@coefs - target)) < 1e-12
)

elapsed <- function(run, n, dense, count) {
  gc()
  start <- proc.time()[["elapsed"]]
  for (i in seq_len(count)) run(n, dense)
  proc.time()[["elapsed"]] - start
}

# Calibrate batches independently to avoid dividing by a single timer tick.
batch_size <- function(run, n, dense) {
  count <- 1L
  repeat {
    seconds <- elapsed(run, n, dense, count)
    if (seconds >= 0.1) return(count)
    if (count >= 10000L) stop("Insufficient timer resolution.")
    count <- min(10000L, ceiling(count * min(10, 0.15 / max(seconds, 0.001))))
  }
}

compare <- function(n, dense) {
  runs <- list(qvivid = run_qvivid, qsimulatR = run_qsimulatR)
  reference <- run_qvivid(n, dense, backend = "reference")
  states <- lapply(runs, function(run) run(n, dense))
  for (state in states) {
    stopifnot(length(state) == 2^n, abs(sum(Mod(state)^2) - 1) < 1e-12,
              max(Mod(state - reference)) < 1e-12)
  }
  error <- max(Mod(states$qvivid - states$qsimulatR))
  stopifnot(error < 1e-12)

  batches <- vapply(runs, batch_size, numeric(1L), n = n, dense = dense)
  times <- matrix(NA_real_, nrow = 6L, ncol = 2L)
  for (round in seq_len(nrow(times))) {
    order <- if (round %% 2L) 1:2 else 2:1
    for (i in order) {
      times[round, i] <- 1000 * elapsed(runs[[i]], n, dense, batches[i]) / batches[i]
    }
  }
  stopifnot(all(times > 0))
  medians <- apply(times, 2L, median)
  data.frame(
    workload = if (dense) "rotations" else "GHZ",
    qubits = n, gates = if (dense) 4L * n - 1L else n,
    max_amplitude_error = error,
    qvivid_batch = batches[[1]], peer_batch = batches[[2]],
    qvivid_ms = medians[1L], qvivid_iqr_ms = IQR(times[, 1L]),
    peer_ms = medians[2L], peer_iqr_ms = IQR(times[, 2L]),
    peer_over_qvivid = medians[2L] / medians[1L]
  )
}

cat("Six alternating batches per package. Median and IQR in ms per workflow.\n")
cases <- expand.grid(n = c(8L, 12L), dense = c(FALSE, TRUE))
results <- Map(compare, cases$n, cases$dense)
print(do.call(rbind, results), row.names = FALSE, digits = 5L)
