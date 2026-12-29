# Performance engineering

This document records qvivid's computational complexity, memory guard, and
benchmark conventions. Performance changes should be compared with the
readable reference backend and measured on representative circuits.

## 0.2.0 development measurements

Windows x86-64, Intel Core i5-8500T (2.10 GHz), R 4.2.0 UCRT, standard
R BLAS, MSYS2 UCRT64 GCC 16.1.0 with `-O2`. The native simulator is
single-threaded. Both qvivid versions were installed from source with the
same toolchain. The baseline is the 0.1.3 archive built from 92d8aa2. The
local 0.2.0 source archive used for these measurements has SHA-256
`c8801e0c103d6223fafa91aed0f128a2490e3c8db31ffc7f82697eb391bdda82`.

### Native simulator against 0.1.3

Each entry is the median wall time in milliseconds per `simulate_quantum()`
call across seven warmed batches with prebuilt circuits. The two candidate
runs bracket the 0.1.3 run. The speed range divides the baseline median by
each candidate median. Allocations are cumulative MiB per call measured
separately with `Rprofmem()`, **not** peak process memory.

| Case | 0.1.3 ms | 0.2.0 ms, runs A / B | Speed ratio | Allocated MiB, old / new |
|---|---:|---:|---:|---:|
| 16 qubits, 72 Ry/CX gates | 73.75 | 20.00 / 13.75 | 3.69–5.36x | 75.00 / 2.50 |
| 18 qubits, 81 Ry/CX gates | 375.00 | 85.00 / 50.00 | 4.41–7.50x | 336.00 / 10.00 |
| 16 qubits, H and 48 CX/CZ/SWAP gates | 69.00 | 6.00 / 5.00 | 11.5–13.8x | 52.00 / 2.50 |
| 12 qubits, 54 Ry/CX gates, recorded | 12.50 | 5.50 / 4.75 | 2.27–2.63x | 3.57 / 3.47 |
| 8 qubits, 36 gates, 100,000 mapped shots | 760.00 | 12.00 / 11.00 | 63.3–69.1x | 22.53 / 9.03 |

Both runs compared states, recorded frames and counts to the 0.1.3 outputs
with `all.equal(tolerance = 1e-12)`, and required identical seeded count
tables. The shot seed is 123. Equivalent basis draws are grouped as integers
before labels are formatted. The large sampling ratio applies to that
workload, not general gate execution. Recording retains per-gate states,
which is why its allocation reduction is much smaller.

Load and clock frequency were not controlled. These ranges describe two
observations, not confidence intervals. Earlier development runs on this
host gave smaller speed ratios, including 1.28x for the 16-qubit mixed
circuit and 56x for mapped shots. Repeat on the target hardware.

### Independent workflow comparison

The same installation ran against [qsimulatR 1.1.1](https://cran.r-project.org/web/packages/qsimulatR/refman/qsimulatR.html).
Each measurement covers public initialization, gate construction and
execution through obtaining amplitudes. Defaults include qsimulatR's basis
labels and qvivid's exact probabilities. No shots, recording, startup,
plotting or package loading are timed. Six warmed, calibrated batches
alternate package order. Values in parentheses are interquartile ranges.

| Circuit | Gates | qvivid ms (IQR) | qsimulatR ms (IQR) | Maximum amplitude difference |
|---|---:|---:|---:|---:|
| 8-qubit GHZ | 8 | 1.20 (0.28) | 9.50 (1.00) | 1.11e-16 |
| 12-qubit GHZ | 12 | 2.22 (0.52) | 160.00 (90.00) | 1.11e-16 |
| 8-qubit rotations | 31 | 3.40 (0.70) | 20.63 (3.13) | 1.24e-16 |
| 12-qubit rotations | 47 | 4.51 (0.44) | 155.00 (17.50) | 6.97e-17 |

The rotations add distinct Ry and Rz angles and reversed CNOTs to the GHZ
chain. The script also checks the R reference implementation and a separate
asymmetric bit-order example. These results compare four workflows with one
other library. They do not rank all simulators, isolate kernel speed or
predict larger-scale, noisy or hardware-backed performance.

### Reproduce

Use separate installed library directories, replacing the sample paths.
The peer package is needed only for the third command.

```sh
Rscript --vanilla tools/benchmark-installed.R path/to/lib013 write-baseline parity.rds
Rscript --vanilla tools/benchmark-installed.R path/to/lib020 compare parity.rds
Rscript --vanilla tools/compare-peers.R path/to/lib020 path/to/peer-library
```

## Current complexity

A statevector stores `2^n` complex doubles, or approximately `16 * 2^n` bytes
before R object overhead and temporary allocations.

| Qubits | Amplitudes | Raw state memory |
|---:|---:|---:|
| 20 | 1,048,576 | 16 MiB |
| 24 | 16,777,216 | 256 MiB |
| 28 | 268,435,456 | 4 GiB |
| 30 | 1,073,741,824 | 16 GiB |

One- and two-qubit gates are `O(2^n)` and do not allocate a full-system operator.
Recorded trajectories deliberately trade memory for inspectability and should
remain opt-in.

`simulate_quantum()` performs a conservative peak-memory estimate before it
allocates the statevector. The default `memory_limit_gib = 2` guard includes
initialization/backend workspace, probability temporaries, shot sampling, and
unique recorded states. A request above the limit fails with a component-level
breakdown and a calculated minimum override; `Inf` disables the guard only when
the caller does so explicitly.

## Benchmark policy

- Keep the reference and native backend outputs within `1e-12` for ordinary
  small circuits unless a numerically justified tolerance is documented.
- Benchmark wall time, peak memory, allocation count, and throughput by gate
  family.
- Separate cold startup, circuit validation, execution, sampling, and visual
  rendering costs.
- Report CPU, compiler, BLAS, R version, backend, thread count, and seed.
- Track representative circuit families rather than one favorable microtest.
- Investigate statistically meaningful regressions and document any accepted
  correctness or maintainability tradeoff in the release notes.

Run the initial source benchmark from the package root with:

```sh
Rscript tools/benchmark.R
```

### Initial reference baseline

Measured on 2026-07-21 with R 4.2.0 on 64-bit Windows. These historical figures
exercise only the readable R reference backend. They do not measure or imply a
speedup from the current native backend.

| Qubits | Amplitudes | Gates | Raw state | Elapsed |
|---:|---:|---:|---:|---:|
| 8 | 256 | 60 | 0.004 MiB | 0.11 s |
| 12 | 4,096 | 90 | 0.063 MiB | 0.05 s |
| 16 | 65,536 | 120 | 1 MiB | 0.79 s |
| 20 | 1,048,576 | 150 | 16 MiB | 21.23 s |

Startup and timer resolution make the smallest values unsuitable for close
comparison. The table is retained as provenance for the reference benchmark,
not as a comparison between backends. The current `tools/benchmark.R` script
also selects the reference backend explicitly. Native/reference performance
should be reported only from a repeated benchmark that records the processor,
compiler, R version, operating system, and package revision.
