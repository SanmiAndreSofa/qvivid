test_that("counts plot preserves both totals and ranks an exact marginal", {
  result <- quantum_circuit(4, 30) |>
    gate_h(1) |> gate_h(2) |> gate_h(3) |>
    measure(c(1, 2, 3), c(30, 2, 1)) |>
    simulate_quantum(shots = 9, seed = 1)
  device_file <- tempfile(fileext = ".pdf")
  grDevices::pdf(device_file, width = 5, height = 3)
  device <- grDevices::dev.cur()
  on.exit(close_qvivid_test_device(device), add = TRUE)
  before <- graphics::par(c("mar", "bg", "family"))
  displayed <- withVisible(plot_counts(result, top = 3, theme = "dark"))
  expect_false(displayed$visible)
  expected <- measurement_data(result)
  data <- displayed$value
  expect_equal(data[1:3, ], expected[1:3, ])
  expect_equal(data$basis[4], "Other")
  expect_equal(data$exact[4], 5 / 8)
  expect_equal(sum(data$count), 9)
  expect_equal(sum(data$sampled), 1)
  expect_identical(graphics::par(c("mar", "bg", "family")), before)
  expect_error(plot_counts(result, top = 0), "top")
  expect_error(plot_counts(simulate_quantum(quantum_circuit(2))), "shots")
  close_qvivid_test_device(device)
  expect_gt(file.info(device_file)$size, 0)
})

test_that("counts export handles all eight outcomes at single-column width", {
  result <- quantum_circuit(3) |> gate_h(1) |> gate_h(2) |> gate_h(3) |>
    simulate_quantum(shots = 128, seed = 1)
  file <- tempfile(fileext = ".pdf")
  output <- save_quantum_plot(result, file, view = "counts", size = "single")
  expect_equal(output$view, "counts")
  expect_gt(file.info(file)$size, 0)
})
test_that("the former circuit abbreviation still works after adding counts", {
  path <- tempfile(fileext = ".pdf")
  on.exit(unlink(path), add = TRUE)
  circuit <- quantum_circuit(1) |> gate_h(1)
  expect_identical(save_quantum_plot(circuit, path, view = "c")$view, "circuit")
})
