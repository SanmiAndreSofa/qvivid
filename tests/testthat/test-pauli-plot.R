test_that("Pauli trajectories preserve duplicates, mappings and terminal samples", {
  result <- quantum_circuit(2) |>
    gate_h(1) |>
    gate_cx(1, 2) |>
    measure_all() |>
    simulate_quantum(record = TRUE, backend = "reference")
  strings <- c("XX", "YY", "ZZ", "XI", "XI")
  data <- trajectory_pauli(result, strings, c(1L, 2L))
  expect_identical(names(data), c("step", "label", "pauli", "expectation", "variance"))
  expect_identical(data$step, rep(0:3, each = 5L))
  expect_identical(data$pauli, rep(strings, 4L))
  expect_identical(data$label, rep(c("Initial", "H", "CX", "M"), each = 5L))
  expect_equal(data$expectation, c(0, 0, 1, 0, 0, 0, 0, 0, 1, 1,
                                   rep(c(1, -1, 1, 0, 0), 2L)), tolerance = 1e-12)
  expect_equal(data$variance, 1 - data$expectation^2)
  expect_equal(trajectory_pauli(result, "X", qubits = 1L)$expectation,
               c(0, 1, 0, 0), tolerance = 1e-12)
})

test_that("Pauli plots support a single tile and reject unrecorded input", {
  result <- simulate_quantum(quantum_circuit(1), record = TRUE, backend = "reference")
  expect_error(plot_pauli(result$state, "Z"), "qv_result")
  expect_error(trajectory_pauli(simulate_quantum(quantum_circuit(1)), "Z"), "record = TRUE")
  expect_error(plot_pauli(result, "AA"), "Pauli")
  grDevices::pdf(NULL, width = 2.5, height = 2.5, pointsize = 8)
  device <- grDevices::dev.cur()
  on.exit(close_qvivid_test_device(device), add = TRUE)
  expect_invisible(plot_pauli(result, "Z", theme = "mono"))
  expect_equal(trajectory_pauli(result, "Z")$expectation, 1)
})

test_that("Pauli figures export ordered subsets at single-column size", {
  result <- quantum_circuit(3) |> gate_h(3) |> simulate_quantum(record = TRUE)
  file <- tempfile(fileext = ".pdf")
  on.exit(unlink(file), add = TRUE)
  device <- grDevices::dev.cur()
  figure <- save_quantum_plot(result, file, view = "pauli", size = "single",
                              strings = c("XZ", "ZZ"), qubits = c(3L, 1L))
  expect_identical(figure$view, "pauli")
  expect_gt(file.info(file)$size, 0)
  expect_identical(grDevices::dev.cur(), device)
})

test_that("Pauli heatmaps preserve graphics settings and full precision", {
  circuit <- quantum_circuit(2, name = "Local rotations and correlation") |>
    gate_h(1) |>
    gate_cx(1, 2)
  for (i in seq_len(18L)) circuit <- gate_rx(circuit, 2, pi / 4)
  result <- simulate_quantum(circuit, record = TRUE, backend = "reference")
  words <- c("ZZ", "YY", "XX", "YZ")
  expected <- trajectory_pauli(result, words)
  grDevices::pdf(NULL, width = 3.5, height = 2.4, pointsize = 7)
  device <- grDevices::dev.cur()
  on.exit(close_qvivid_test_device(device), add = TRUE)
  tracked <- c("bg", "fg", "col.main", "family", "mar", "xaxs", "yaxs")
  before <- graphics::par(tracked)
  for (theme in c("nature", "npj", "colorblind", "dark", "light", "mono")) {
    plotted <- withVisible(plot_pauli(result, words, theme = theme))
    expect_false(plotted$visible)
    expect_identical(plotted$value, expected)
    expect_equal(graphics::par(tracked), before)
    expect_identical(grDevices::dev.cur(), device)
    ramp <- .qv_pauli_scale(qv_palette(theme))
    expect_length(unique(ramp[c(1L, 101L, 201L)]), 3L)
  }
  expect_identical(.qv_pauli_labels(c(-1, -0.707, -1e-12, 0.707, 1)),
                   c("-1", "-0.71", "0", "+0.71", "+1"))
})
