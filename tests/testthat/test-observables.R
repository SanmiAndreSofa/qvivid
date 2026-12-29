test_that("Pauli words agree with independent tensor products on a complex state", {
  pauli <- list(
    I = diag(2),
    X = matrix(c(0, 1, 1, 0), 2L),
    Y = matrix(c(0, 1i, -1i, 0), 2L),
    Z = diag(c(1, -1))
  )
  state <- complex(real = sin(1:16), imaginary = cos((1:16)^2))
  state <- state / sqrt(sum(Mod(state)^2))
  result <- simulate_quantum(quantum_circuit(4), initial_state = state)

  # Exercise all Y phase quadrants, a non-monotonic order and repeated input.
  wires <- c(2L, 4L, 1L, 3L)
  words <- c("IXYZ", "YYYY", "YYIY", "XYZZ", "YYXI", "XIXI", "IXYZ", "IIII")
  expected <- vapply(strsplit(words, "", fixed = TRUE), function(symbols) {
    ordered <- symbols[match(4:1, wires)]
    operator <- Reduce(kronecker, pauli[ordered])
    sum(Conj(state) * (operator %*% state))
  }, complex(1L))
  expect_lt(max(abs(Im(expected))), 1e-12)
  out <- pauli_stats(result, words, wires)
  expect_identical(out$pauli, words)
  expect_equal(out$expectation, Re(expected), tolerance = 1e-12)
  expect_equal(out$variance, 1 - Re(expected)^2, tolerance = 1e-12)
  expect_equal(out, pauli_stats(state, words, wires), tolerance = 1e-12)
  expect_equal(pauli_stats(state, "YZ", c(2, 4))$expectation,
               pauli_stats(state, "ZIYI")$expectation, tolerance = 1e-12)
  expect_equal(pauli_stats(state, "IXYZ", wires)$expectation,
               pauli_stats(state, "XZIY")$expectation, tolerance = 1e-12)
})

test_that("Pauli expectations resolve phase-sensitive correlations", {
  plus_i <- c(1, 1i) / sqrt(2)
  expect_equal(pauli_stats(plus_i, "Y")$expectation, 1, tolerance = 1e-12)
  expect_equal(pauli_stats(Conj(plus_i), "Y")$expectation, -1, tolerance = 1e-12)
  bell <- quantum_circuit(2) |> gate_h(1) |> gate_cx(1, 2) |> simulate_quantum()
  out <- pauli_stats(bell, c("XX", "YY", "ZZ", "ZI", "IZ"))
  expect_equal(out$expectation, c(1, -1, 1, 0, 0), tolerance = 1e-12)
  expect_equal(out$variance, c(0, 0, 0, 1, 1), tolerance = 1e-12)
})

test_that("Pauli reference blocks can flip bits across the block boundary", {
  state <- complex(2^17)
  state[c(1L, 65537L)] <- c(1, 1i) / sqrt(2)
  # Y on the highest bit, Z on the lowest.
  reference <- .qv_pauli_reference(state, 65536L, 65537L, 1L)
  expect_equal(reference, 1, tolerance = 1e-12)
  expect_equal(pauli_stats(state, "YZ", c(17, 1))$expectation, reference,
               tolerance = 1e-12)
})

test_that("marginals preserve requested order, zeros and unobserved wires", {
  state <- sqrt((1:8) / 36)
  result <- simulate_quantum(quantum_circuit(3), initial_state = state)
  out <- marginal_probabilities(result, c(1, 3))
  expect_identical(out$basis, c("00", "01", "10", "11"))
  expect_equal(out$probability, c(4, 12, 6, 14) / 36)
  expect_equal(marginal_probabilities(state, c(3, 1))$probability, c(4, 6, 12, 14) / 36)
  expect_equal(marginal_probabilities(state, 2)$probability, c(14, 22) / 36)
  expect_equal(marginal_probabilities(result, 3:1)$probability, (1:8) / 36)
  expect_equal(marginal_probabilities(state, c(2, 1, 3))$probability,
               c(1, 5, 2, 6, 3, 7, 4, 8) / 36)
  expect_identical(marginal_probabilities(c(1, 0, 0, 0), 1)$probability, c(1, 0))
})

test_that("exact measurement support is distinct from observed sample support", {
  state <- sqrt((1:8) / 36)
  circuit <- quantum_circuit(3, 30) |> measure(c(1, 3), c(30, 2))
  labels <- paste0(c("0", "0", "1", "1"), strrep("0", 27), c("00", "10", "00", "10"))
  expected <- c(4, 12, 6, 14) / 36
  unsampled <- measurement_data(simulate_quantum(circuit, initial_state = state))
  expect_identical(unsampled$basis, labels)
  expect_equal(unsampled$exact, expected)
  expect_identical(unsampled$count, rep(NA_integer_, 4L))
  expect_identical(unsampled$sampled, rep(NA_real_, 4L))

  result <- simulate_quantum(circuit, initial_state = state, shots = 1L, seed = 93L)
  comparison <- measurement_data(result)
  expect_identical(comparison$basis, labels)
  expect_equal(comparison$exact, expected)
  expect_identical(comparison$count, as.integer(labels == result$counts$basis))
  expect_equal(comparison$sampled, as.numeric(labels == result$counts$basis))
  expect_identical(sum(comparison$count), 1L)

  # Unmapped quantum wires are summed over. Zero-probability rows are omitted.
  partial <- quantum_circuit(3, 2) |> gate_h(3) |> gate_x(2) |> simulate_quantum()
  expect_identical(measurement_data(partial)$basis, "10")
  expect_equal(measurement_data(partial)$exact, 1)
})

test_that("matrix-shaped wire selections cannot hide duplicate indices", {
  circuit <- quantum_circuit(2)
  repeated <- matrix(c(1L, 1L), nrow = 1L)
  expect_error(gate_unitary(circuit, diag(4), repeated), "duplicate")
  expect_error(pauli_stats(c(1, 0, 0, 0), "ZI", repeated), "duplicate")
  expect_error(measure(circuit, 1:2, repeated), "duplicate")
  valid <- gate_unitary(circuit, diag(4), matrix(2:1, nrow = 1L))
  expect_identical(valid$operations[[1L]]$qubits, 2:1)
})

test_that("invalid observables and register selections fail early", {
  state <- c(1, 0, 0, 0)
  for (bad in list(NULL, character(), "xy", NA_character_, "AB", "X", matrix("II"))) {
    expect_error(pauli_stats(state, bad), "Pauli")
  }
  expect_error(pauli_stats(state, "ZI", c(1, 1)), "duplicate")
  expect_error(pauli_stats(state, "Y", 3), "one-based")
  expect_error(pauli_stats(state * 2, "XY"), "unit norm")
  expect_error(pauli_stats(matrix(state, 2L), "XY"), "statevector")
  expect_error(marginal_probabilities(matrix(state, 2L), 1), "statevector")
  expect_error(marginal_probabilities(state, c(1, 1)), "duplicate")
  expect_error(marginal_probabilities(state, 0), "one-based")
  expect_error(marginal_probabilities(state, numeric()), "whole-number")
  expect_error(marginal_probabilities(1:3, 1), "power of two")
  expect_error(marginal_probabilities(c(NA_real_, 1), 1), "unit norm")
  expect_error(measurement_data(state), "simulation result")
})

test_that("native Pauli evaluation validates mask shapes, bounds and phases", {
  skip_if_not(is.loaded("qv_pauli", PACKAGE = "qvivid"))
  evaluate <- function(masks, state = c(1 + 0i, 0)) {
    .Call("qv_pauli", state, masks, PACKAGE = "qvivid")
  }
  mask <- matrix(0L, 3L, 1L)
  expect_error(evaluate(mask, c(1, 0)), "complex")
  expect_error(evaluate(mask, complex(3)), "length")
  expect_error(evaluate(matrix(0, 3L)), "integer")
  expect_error(evaluate(matrix(0L, 2L)), "three-row")
  for (bad in list(c(2L, 0L, 0L), c(0L, 2L, 0L), c(NA_integer_, 0L, 0L),
                   c(0L, 0L, -1L), c(0L, 0L, 4L))) {
    expect_error(evaluate(matrix(bad, 3L)), "mask")
  }
})
