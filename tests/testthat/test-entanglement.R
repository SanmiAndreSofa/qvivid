test_that("pure-state fidelity is squared, conjugated and phase invariant", {
  plus_i <- c(1, 1i) / sqrt(2)
  expect_equal(state_fidelity(plus_i, plus_i * exp(0.37i)), 1)
  expect_equal(state_fidelity(plus_i, Conj(plus_i)), 0)
  expect_equal(state_fidelity(c(1, 0), plus_i), 0.5)
  result <- quantum_circuit(1) |> gate_h(1) |> gate_s(1) |> simulate_quantum()
  expect_equal(state_fidelity(result, plus_i), 1)
  expect_equal(state_fidelity(plus_i, result), 1)
  expect_equal(state_fidelity(result, result), 1)
})

test_that("complex reductions preserve coherence and order requested qubits", {
  # Qubit 3 is |1>, qubit 2 is |+>, qubit 1 is (|0> + i|1>)/sqrt(2).
  state <- c(0, 0, 0, 0, 1, 1i, 1, 1i) / 2
  original <- state[]
  expected <- matrix(c(1, 1i, -1i, 1), 2L) / 2
  expect_equal(reduced_density(state, 1), expected)
  rho31 <- rho13 <- matrix(0 + 0i, 4L, 4L)
  rho31[3:4, 3:4] <- expected
  rho13[c(2, 4), c(2, 4)] <- expected
  expect_equal(reduced_density(state, c(3, 1)), rho31)
  expect_equal(reduced_density(state, c(1, 3)), rho13)
  expect_equal(reduced_density(state, 3:1), outer(state, Conj(state)))
  expect_equal(entanglement_entropy(state, c(1, 3)), 0)
  expect_equal(entanglement_entropy(state, 1:3), 0)
  expect_identical(state, original)
})

test_that("Bell and GHZ reductions and entropies agree with analytic states", {
  bell <- quantum_circuit(2) |> gate_h(1) |> gate_cx(1, 2) |> simulate_quantum()
  expect_equal(reduced_density(bell, 1), diag(0.5 + 0i, 2L))
  expect_equal(entanglement_entropy(bell, 2), 1)
  ghz <- c(1, rep(0, 6), 1) / sqrt(2)
  expect_equal(reduced_density(ghz, c(3, 1)), diag(c(0.5, 0, 0, 0.5) + 0i))
  expect_equal(entanglement_entropy(ghz, c(3, 1)), 1)
  expect_equal(entanglement_entropy(ghz, 2), 1)
  pair <- c(sqrt(0.8), 0, 0, 1i * sqrt(0.2))
  expected <- -0.8 * log2(0.8) - 0.2 * log2(0.2)
  expect_equal(entanglement_entropy(pair, 1), expected)
  pairs <- as.vector(kronecker(pair, pair))
  expect_equal(entanglement_entropy(pairs, c(3, 1)), 2 * expected)
})

test_that("subsystem guard runs before allocation and entropy uses the smaller side", {
  state <- numeric(2^14)
  state[1L] <- 1
  expect_error(reduced_density(state, 1:13, 0.01), "estimated to require")
  expect_equal(entanglement_entropy(state, 1:13, 0.01), 0)
  expect_error(entanglement_entropy(state, 1, 1e-8), "estimated to require")
  expect_error(reduced_density(state, 1, NA_real_), "memory_limit_gib")
  old <- options(qvivid.memory_limit_gib = 1e-8)
  on.exit(options(old), add = TRUE)
  expect_error(reduced_density(state, 1), "estimated to require")
  expect_equal(reduced_density(state, 1, Inf), diag(c(1, 0) + 0i))
})

test_that("diagnostics accept the simulator's accumulated norm tolerance", {
  gate <- diag(c(sqrt(1 + 8e-11), 1))
  result <- quantum_circuit(2) |> gate_unitary(gate, 1) |>
    gate_unitary(gate, 1) |> simulate_quantum()
  expect_equal(reduced_density(result, 1), diag(c(1, 0) + 0i), tolerance = 1e-9)
  expect_equal(state_fidelity(result, result), 1)
  expect_equal(entanglement_entropy(result, 1), 0)
  expect_equal(pauli_stats(result, "ZZ")$expectation, 1)
})

test_that("large near-powers of two fail before allocating a state", {
  # Compact ALTREP integer sequences avoid allocating the amplitude vectors.
  expect_error(.qv_state_nqubits(seq_len(2^27 - 1)), "power of two")
  expect_error(.qv_state_nqubits(seq_len(2^27 + 1)), "power of two")
})

test_that("diagnostics reject invalid states and invalid subsystems", {
  expect_error(state_fidelity(c(1, 0), c(1, 0, 0, 0)), "equal length")
  expect_error(state_fidelity(c(1, 0), c(1, 1)), "unit norm")
  expect_error(reduced_density(diag(2), 1), "statevector")
  expect_error(reduced_density(c(1, 0, 0), 1), "power of two")
  expect_error(reduced_density(c(1, 0), c(1, 1)), "duplicate")
  expect_error(reduced_density(c(1, 0), integer()), "qubit")
  expect_error(entanglement_entropy(c(1, 0), 2), "one-based")
  expect_error(entanglement_entropy(c(0, 0), 1), "unit norm")
})
