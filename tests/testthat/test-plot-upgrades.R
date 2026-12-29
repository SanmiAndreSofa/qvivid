test_that("limited basis views show coverage and scale to the actual probabilities", {
  state <- rep(1 / 64, 4096L)
  data <- .qv_plot_data(state, NULL)
  expect_identical(data$index, 0:31)
  expect_equal(sum(data$probability), 32 / 4096)
  expect_match(.qv_basis_caption(data), "32/4096", fixed = TRUE)
  expect_match(.qv_basis_caption(data), "0.781% shown", fixed = TRUE)
  upper <- .qv_state_upper(data$probability)
  expect_gt(upper, 1 / 4096)
  expect_lt(upper, 2 / 4096)
  axis <- .qv_probability_axis(upper)
  expect_true(is.expression(axis$title))
  numeric_labels <- sub(getOption("OutDec"), ".", axis$labels, fixed = TRUE)
  expect_equal(axis$at, as.numeric(numeric_labels) * 1e-4)
  expect_true(all(nzchar(.qv_probability_labels(data$probability))))
  expect_identical(.qv_basis_caption(.qv_plot_data(c(1, 0), NULL)), "Basis state")
  expect_error(.qv_plot_data(c(2, 0), NULL), "unit norm")
  expect_error(.qv_plot_data(c(NA_real_, 0), NULL), "unit norm")
})

test_that("fixed animation support reports changing probability coverage", {
  result <- quantum_circuit(1) |>
    gate_x(1) |>
    simulate_quantum(backend = "reference", record = TRUE)
  contract <- .qv_animation_state_contract(result, top = 1L)
  expect_identical(contract$indices, 0L)
  labels <- vapply(result$trajectory, function(frame) {
    .qv_basis_caption(.qv_plot_data(frame$state, NULL, indices = contract$indices))
  }, character(1))
  expect_match(labels[[1L]], "100% shown", fixed = TRUE)
  expect_match(labels[[2L]], "0% shown", fixed = TRUE)
})

test_that("monochrome distinguishes signed phases and leaves undefined phase alone", {
  data <- .qv_plot_data(c(1i, -1i, 0, 1) / sqrt(3), NULL)
  ticks <- .qv_basis_ticks(data, qv_palette("mono"))(data$basis)
  expect_identical(ticks[[1L]][[3L]], "+")
  expect_identical(ticks[[2L]][[3L]], "-")
  expect_identical(ticks[3:4], .qv_ket_expression(data$basis[3:4]))
  expect_identical(.qv_basis_ticks(data, qv_palette("nature"))(data$basis),
                   .qv_ket_expression(data$basis))
})

test_that("compact final execution shows controlled gates and remapped measurements", {
  circuit <- quantum_circuit(2, n_clbits = 3) |>
    gate_h(2) |>
    gate_controlled(diag(c(1, 1i)), control = 2, target = 1, label = "S") |>
    measure(c(2, 1), c(1, 3))
  result <- simulate_quantum(circuit, backend = "reference")
  grDevices::pdf(NULL, width = 3.5, height = 3.5, pointsize = 7)
  device <- grDevices::dev.cur()
  on.exit(close_qvivid_test_device(device), add = TRUE)
  expect_invisible(plot_execution(result, step = 3, top = 2L, theme = "mono"))
  expect_error(plot_execution(result, step = 2), "record = TRUE")
  expect_invisible(plot_state(rep(1 / 256, 65536L), theme = "mono"))
})

test_that("ggplot also reports coverage and signed phases", {
  skip_if_not_installed("ggplot2")
  figure <- plot_state(c(1i, -1i, 1, 1) / 2,
                       top = 2L, engine = "ggplot2", theme = "mono")
  expect_match(figure$labels$x, "50% shown", fixed = TRUE)
  ticks <- figure$scales$get_scales("x")$labels(c("01", "00"))
  expect_identical(ticks[[1L]][[3L]], "-")
  expect_identical(ticks[[2L]][[3L]], "+")
})
