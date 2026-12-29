test_that("native batches match every recorded prefix and preserve inputs", {
  skip_if_not(.qv_native_available(), "Native DLL is unavailable.")
  initial <- complex(real = 1:32, imaginary = (1:32)^2)
  initial <- initial / sqrt(sum(Mod(initial)^2))
  original <- initial[]
  dense <- outer(0:3, 0:3, function(i, j) exp(1i * pi * i * j / 2)) / 2
  circuit <- quantum_circuit(5) |>
    gate_h(4) |>
    gate_x(1) |>
    gate_rz(2, 0.7) |>
    gate_cx(5, 1) |>
    gate_cx(2, 4) |>
    gate_cz(2, 3) |>
    gate_swap(5, 3) |>
    gate_unitary(dense, c(1, 5), label = "SWAP") |>
    gate_unitary(dense, c(4, 2), label = "CZ") |>
    measure(c(4, 1), c(2, 5))
  run <- function(backend, record) {
    simulate_quantum(circuit, initial_state = initial, shots = 127L,
                     seed = 91L, backend = backend, record = record)
  }
  reference <- run("reference", TRUE)
  recorded <- run("native", TRUE)
  batch <- run("native", FALSE)
  expect_identical(initial, original)
  expect_null(batch$trajectory)
  expect_identical(batch$state, recorded$state)
  expect_identical(batch$counts, recorded$counts)
  expect_equal(batch$state, reference$state, tolerance = 1e-12)
  expect_length(recorded$trajectory, length(reference$trajectory))
  for (i in seq_along(reference$trajectory)) {
    expect_equal(recorded$trajectory[[i]]$state, reference$trajectory[[i]]$state,
                 tolerance = 1e-12, info = paste("Frame", i))
  }
})

test_that("a tiny controlled phase is retained by native specialization", {
  skip_if_not(.qv_native_available(), "Native DLL is unavailable.")
  phase <- exp(1i * 1e-13)
  gate <- diag(c(1, 1, 1, -phase))
  result <- quantum_circuit(2) |>
    gate_x(1) |>
    gate_x(2) |>
    gate_unitary(gate, c(2, 1), label = "CZ") |>
    simulate_quantum(backend = "native")
  expect_lt(Mod(result$state[4L] + phase), 1e-15)
})

test_that("a controlled sign change reports positive pi on the real axis", {
  skip_if_not(.qv_native_available(), "Native DLL is unavailable.")
  result <- quantum_circuit(2) |>
    gate_x(1) |>
    gate_x(2) |>
    gate_cz(2, 1) |>
    simulate_quantum(backend = "native")
  expect_equal(Arg(result$state[4L]), pi)
})

test_that("native batches check dimensions and indices before indexing", {
  skip_if_not(.qv_native_available(), "Native DLL is unavailable.")
  state <- c(1 + 0i, 0, 0, 0)
  x <- matrix(c(0 + 0i, 1, 1, 0), 2L)
  identity <- diag(1 + 0i, 4L)
  batch <- function(state, matrices, qubits) {
    .Call("qv_apply_batch", state, matrices, qubits, PACKAGE = "qvivid")
  }
  expect_identical(batch(state, list(), list()), state)
  expect_error(batch(state[1:3], list(), list()), "power of two")
  expect_error(batch(state, list(x), list()), "same length")
  expect_error(batch(state, list(x), list(1)), "integer qubit")
  expect_error(batch(state, list(x), list(integer())), "integer qubit")
  expect_error(batch(state, list(x), list(1:3)), "integer qubit")
  expect_error(batch(state, list(x), list(3L)), "dimension")
  expect_error(batch(state, list(x), list(NA_integer_)), "between")
  expect_error(batch(state, list(x), list(.Machine$integer.max)), "between")
  expect_error(batch(state, list(identity), list(c(1L, 1L))), "distinct")
  expect_error(batch(state, list(x), list(1:2)), "4 x 4")
  expect_error(batch(state, list(as.vector(x)), list(1L)), "2 x 2")
  expect_error(batch(state, list(x, identity), list(1L, 2L)), "2 x 2")
  expect_identical(state, c(1 + 0i, 0, 0, 0))
})
