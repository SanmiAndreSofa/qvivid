test_that("composition appends ordered mapped gates without changing either circuit", {
  block <- quantum_circuit(2) |> gate_ry(1, 0.4) |> gate_cx(1, 2)
  outer <- quantum_circuit(4, 1, "outer") |> gate_x(2)
  mapped <- compose_circuit(outer, block, c(4, 1))
  expected <- outer |> gate_ry(4, 0.4) |> gate_cx(4, 1)
  expect_identical(mapped, expected)
  expect_identical(compose_circuit(outer, block), outer |> gate_ry(1, 0.4) |> gate_cx(1, 2))
  expect_length(outer$operations, 1L)
  expect_identical(block$operations[[2]]$qubits, 1:2)
  empty <- quantum_circuit(2)
  expect_identical(compose_circuit(empty, empty), empty)
  expect_identical(inverse_circuit(empty), empty)
  expect_identical(compose_circuit(outer, empty), outer)
})

test_that("inverse circuit conjugates phases and preserves reversible metadata", {
  u <- matrix(c(1, 1i, 1i, 1), 2L) / sqrt(2)
  block <- quantum_circuit(3, name = "prepare") |>
    gate_h(1) |> gate_y(2) |> gate_s(2) |> gate_t(1) |>
    gate_unitary(u, 3, label = "U^-1") |> gate_controlled(u, 3, 1) |>
    gate_swap(2, 1) |> gate_cz(2, 3) |> gate_cx(3, 2) |>
    gate_rx(3, 0.2) |> gate_ry(1, -0.3) |> gate_rz(2, pi / 4)
  inverse <- inverse_circuit(block)
  expect_identical(inverse_circuit(inverse), block)
  expected <- quantum_circuit(3) |>
    gate_rz(2, -pi / 4) |> gate_ry(1, 0.3) |> gate_rx(3, -0.2)
  expect_equal(inverse$operations[1:3], expected$operations)
  expect_equal(inverse$operations[[7]]$name, "CU")
  expect_equal(inverse$operations[[9]]$name, "U")
  expect_false(identical(inverse$operations[[9]]$label, "T"))
  initial <- complex(real = 1:8, imaginary = (8:1)^2)
  initial <- initial / sqrt(sum(Mod(initial)^2))
  restored <- simulate_quantum(compose_circuit(block, inverse), initial_state = initial)
  expect_equal(restored$state, initial, tolerance = 1e-12)
})

test_that("controlled gates preserve the complete phase and order the wires", {
  # iX is distinguishable from X once it is controlled.
  ix <- matrix(c(0, 1i, 1i, 0), 2L)
  for (control in 1:2) {
    target <- 3L - control
    circuit <- quantum_circuit(2) |>
      gate_h(control) |> gate_controlled(ix, control, target, label = "CiX")
    expect_equal(circuit$operations[[2]]$label, "CiX")
    expect_identical(circuit$operations[[2]]$qubits, c(control, target))
    expect_equal(simulate_quantum(circuit)$state, c(1, 0, 0, 1i) / sqrt(2),
                 tolerance = 1e-12)
  }
})

test_that("Toffoli has the exact truth table without relative phases or extra wires", {
  circuit <- quantum_circuit(3) |> gate_ccx(3, 1, 2)
  expect_length(circuit$operations, 5L)
  expect_identical(circuit$n_qubits, 3L)
  basis <- diag(1 + 0i, 8L)
  # Controls 3 and 1 select |101> and |111>.
  permutation <- c(1:5, 8L, 7L, 6L)
  for (i in seq_len(8L)) {
    state <- simulate_quantum(circuit, initial_state = basis[, i])$state
    expect_equal(state, basis[, permutation[i]], tolerance = 1e-12)
  }
  input <- complex(real = 1:8, imaginary = 8:1)
  input <- input / sqrt(sum(Mod(input)^2))
  for (backend in c("reference", "auto")) {
    result <- simulate_quantum(circuit, initial_state = input, backend = backend)
    expect_equal(result$state, input[permutation], tolerance = 1e-12)
  }
})

test_that("composition and controlled operations reject invalid inputs", {
  base <- quantum_circuit(3)
  block <- quantum_circuit(2)
  measured <- measure_all(block)
  expect_error(compose_circuit(base, list()), "qv_circuit")
  expect_error(compose_circuit(base, measured), "measurement")
  expect_error(compose_circuit(measured, block), "measurement")
  expect_error(inverse_circuit(measured), "measurement")
  expect_error(compose_circuit(base, block, c(1, 1)), "duplicate")
  expect_error(compose_circuit(base, block, 1L), "one destination")
  expect_error(compose_circuit(block, base), "one-based")
  expect_error(compose_circuit(base, block, c(1, 1.5)), "whole-number")
  expect_error(gate_controlled(base, diag(4), 1, 2), "2 x 2")
  expect_error(gate_controlled(base, diag(c(1, 2)), 1, 2), "not unitary")
  expect_error(gate_controlled(base, diag(2), 1, 1), "duplicate")
  expect_error(gate_controlled(base, diag(2), 1:2, NULL), "single")
  expect_error(gate_controlled(base, diag(2), 1, 2, ""), "label")
  expect_error(gate_controlled(measured, diag(2), 1, 2), "measurement")
  expect_error(gate_ccx(base, 1, 2, 2), "duplicate")
  expect_error(gate_ccx(base, 1, 2, 4), "one-based")
  expect_error(gate_ccx(base, 1:2, 2, 3), "single")
  expect_error(gate_ccx(measure_all(base), 1, 2, 3), "measurement")
})
