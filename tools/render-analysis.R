#!/usr/bin/env Rscript
# Recreate the analysis figures from the package root.
if (isTRUE(capabilities("cairo"))) options(bitmapType = "cairo")
for (file in list.files("R", pattern = "[.]R$", full.names = TRUE)) source(file)
gallery <- file.path("docs", "gallery")
example <- quantum_circuit(3) |>
  gate_ry(1, 1.4) |> gate_ry(2, 1.9) |> gate_ry(3, 0.77) |>
  gate_cx(1, 2) |> gate_cx(2, 3) |> measure_all() |>
  simulate_quantum(shots = 256, seed = 706, backend = "reference")
save_quantum_plot(example, file.path(gallery, "measurement.png"), view = "counts",
                  width = 7.2, height = 4.3, units = "in", dpi = 160, theme = "npj",
                  main = "Three-qubit readout", overwrite = TRUE)
phase <- quantum_circuit(2) |> gate_h(1) |> gate_cx(1, 2)
for (i in 1:8) phase <- gate_rx(phase, 2, pi / 4)
trajectory <- simulate_quantum(phase, record = TRUE, backend = "reference")
save_quantum_plot(trajectory, file.path(gallery, "pauli.png"), view = "pauli",
                  strings = c("XX", "YY", "ZZ", "YZ", "ZY"), theme = "npj",
                  width = 6, height = 3.3, units = "in", dpi = 200,
                  main = "Bell correlations during a full rotation",
                  subtitle = "Bell pair at step 2, followed by eight 45-degree X rotations on qubit 2",
                  overwrite = TRUE)
