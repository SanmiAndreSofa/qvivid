# qvivid course solutions --------------------------------------------------
#
# This file is a complete, deterministic reference run for lessons 1-8. It is
# intentionally non-interactive: no browser, animation encoder, network call,
# or user-file write is performed.

if (!requireNamespace("qvivid", quietly = TRUE)) {
  stop("Install the current qvivid package before running the solutions.", call. = FALSE)
}

.qv_solution_equal <- function(x, y, tolerance = 1e-12) {
  isTRUE(all.equal(x, y, tolerance = tolerance, check.attributes = FALSE))
}

solution_course <- qvivid::quantum_lessons()
stopifnot(
  nrow(solution_course) == 9L,
  identical(solution_course$order, 0:8),
  identical(solution_course$id[[1L]], "quantum-course")
)

# Lesson 1: basis states and superposition ---------------------------------

solution_01_labels <- c("0", "1", "00", "01", "10", "11", "101")
solution_01_states <- lapply(solution_01_labels, qvivid::basis_state)

stopifnot(
  all(vapply(solution_01_states, function(state) {
    .qv_solution_equal(sum(Mod(state)^2), 1)
  }, logical(1))),
  which(Mod(solution_01_states[[7L]]) > 0) == 6L
)

solution_01_hadamard <- qvivid::example_circuit("hadamard") |>
  qvivid::simulate_quantum(backend = "reference")
solution_01_summary <- qvivid::state_summary(
  solution_01_hadamard,
  qubits = 1
)

stopifnot(
  solution_01_summary$n_qubits == 1L,
  solution_01_summary$support_size == 2L,
  .qv_solution_equal(solution_01_hadamard$state, c(1, 1) / sqrt(2) + 0i),
  .qv_solution_equal(
    Mod(solution_01_hadamard$state)^2,
    solution_01_hadamard$probabilities
  )
)


# Lesson 2: unitary gates and reversible circuits --------------------------

solution_02_fixed_names <- c("H", "X", "Y", "Z", "S", "T", "CX", "CZ", "SWAP")
solution_02_fixed <- lapply(solution_02_fixed_names, qvivid::gate_matrix)
solution_02_rotations <- lapply(c("RX", "RY", "RZ"), function(name) {
  qvivid::gate_matrix(name, theta = pi / 3)
})
solution_02_matrices <- c(solution_02_fixed, solution_02_rotations)

stopifnot(all(vapply(solution_02_matrices, function(unitary) {
  dimension <- nrow(unitary)
  .qv_solution_equal(Conj(t(unitary)) %*% unitary, diag(dimension))
}, logical(1))))

solution_02_double_h <- qvivid::quantum_circuit(1, name = "H squared") |>
  qvivid::gate_h(1) |>
  qvivid::gate_h(1) |>
  qvivid::simulate_quantum(backend = "reference")

solution_02_matrix_h <- qvivid::quantum_circuit(1, name = "Matrix H") |>
  qvivid::gate_unitary(qvivid::gate_matrix("H"), qubits = 1, label = "H") |>
  qvivid::simulate_quantum(backend = "reference")

stopifnot(
  .qv_solution_equal(solution_02_double_h$state, qvivid::basis_state("0")),
  .qv_solution_equal(solution_02_matrix_h$state, solution_01_hadamard$state),
  qvivid::circuit_depth(solution_02_double_h$circuit) == 2L
)


# Lesson 3: phase and Bloch geometry ---------------------------------------

solution_03_angles <- c(0, pi / 2, pi, 3 * pi / 2)
solution_03_results <- lapply(solution_03_angles, function(angle) {
  qvivid::quantum_circuit(1, name = "RZ orbit") |>
    qvivid::gate_h(1) |>
    qvivid::gate_rz(1, angle) |>
    qvivid::simulate_quantum(backend = "reference", record = TRUE)
})
solution_03_bloch <- do.call(rbind, lapply(solution_03_results, function(result) {
  vector <- qvivid::bloch_vector(result)
  c(x = vector$x, y = vector$y, z = vector$z)
}))

stopifnot(
  max(abs(solution_03_bloch[, "x"] - cos(solution_03_angles))) < 1e-12,
  max(abs(solution_03_bloch[, "y"] - sin(solution_03_angles))) < 1e-12,
  max(abs(solution_03_bloch[, "z"])) < 1e-12,
  all(vapply(solution_03_results, function(result) {
    .qv_solution_equal(result$probabilities, c(0.5, 0.5))
  }, logical(1)))
)

solution_03_path <- qvivid::trajectory_bloch(solution_03_results[[2L]])
stopifnot(
  identical(solution_03_path$step, 0:2),
  .qv_solution_equal(utils::tail(solution_03_path$y, 1L), 1)
)


# Lesson 4: entanglement and partial traces --------------------------------

solution_04_bell <- qvivid::example_circuit("bell") |>
  qvivid::simulate_quantum(backend = "reference")
solution_04_product <- qvivid::basis_state("00")
solution_04_ghz <- qvivid::example_circuit("ghz") |>
  qvivid::simulate_quantum(backend = "reference")

solution_04_bell_q1 <- qvivid::reduced_density_matrix(
  solution_04_bell,
  qubits = 1
)
solution_04_product_q1 <- qvivid::reduced_density_matrix(
  solution_04_product,
  qubits = 1
)
solution_04_ghz_q12 <- qvivid::reduced_density_matrix(
  solution_04_ghz,
  qubits = 1:2
)

stopifnot(
  .qv_solution_equal(solution_04_bell_q1, diag(as.complex(c(0.5, 0.5)))),
  .qv_solution_equal(solution_04_product_q1, diag(as.complex(c(1, 0)))),
  .qv_solution_equal(sum(diag(solution_04_ghz_q12)), 1 + 0i),
  .qv_solution_equal(
    qvivid::entanglement_entropy(solution_04_product, qubits = 1),
    0
  ),
  .qv_solution_equal(
    qvivid::entanglement_entropy(solution_04_bell, qubits = 1),
    1
  ),
  .qv_solution_equal(
    qvivid::entanglement_entropy(solution_04_ghz, qubits = 1:2),
    1
  )
)

solution_04_bloch <- qvivid::bloch_vector(solution_04_bell, qubit = 1)
stopifnot(
  .qv_solution_equal(solution_04_bloch$radius, 0),
  .qv_solution_equal(solution_04_bloch$purity, 0.5)
)


# Lesson 5: terminal measurement and shot uncertainty ----------------------

solution_05_shots <- c(32L, 128L, 2048L)
solution_05_runs <- lapply(solution_05_shots, function(shots) {
  qvivid::example_circuit("hadamard") |>
    qvivid::measure_all() |>
    qvivid::simulate_quantum(
      shots = shots,
      seed = 2026,
      backend = "reference"
    )
})
solution_05_p1 <- vapply(solution_05_runs, function(result) {
  selected <- result$counts$count[result$counts$basis == "1"]
  if (!length(selected)) 0 else selected[[1L]] / result$shots
}, numeric(1))

stopifnot(
  all(vapply(seq_along(solution_05_runs), function(index) {
    sum(solution_05_runs[[index]]$counts$count) == solution_05_shots[[index]]
  }, logical(1))),
  all(abs(solution_05_p1 - 0.5) < 0.25),
  all(vapply(solution_05_runs, function(result) {
    .qv_solution_equal(result$probabilities, c(0.5, 0.5))
  }, logical(1)))
)

solution_05_mapping <- qvivid::quantum_circuit(2, n_clbits = 2, name = "Mapping") |>
  qvivid::gate_x(1) |>
  qvivid::measure(qubits = c(1, 2), clbits = c(2, 1)) |>
  qvivid::simulate_quantum(shots = 64, seed = 7, backend = "reference")

stopifnot(
  identical(solution_05_mapping$counts$basis, "10"),
  identical(solution_05_mapping$counts$count, 64L)
)


# Lesson 6: phase kickback and Grover search -------------------------------

solution_06_kickback <- qvivid::example_circuit("phase-kickback") |>
  qvivid::simulate_quantum(backend = "reference", record = TRUE)
solution_06_expected_kickback <- c(0.5, -0.5, -0.5, 0.5) + 0i

solution_06_grover <- qvivid::example_circuit("grover-two") |>
  qvivid::simulate_quantum(backend = "reference", record = TRUE)
solution_06_answer <- qvivid::state_data(
  solution_06_grover,
  include_zero = FALSE
)
solution_06_trajectory <- qvivid::trajectory_data(
  solution_06_grover,
  include_zero = TRUE
)

stopifnot(
  .qv_solution_equal(solution_06_kickback$state, solution_06_expected_kickback),
  identical(solution_06_answer$basis, "11"),
  .qv_solution_equal(solution_06_answer$probability, 1),
  max(solution_06_trajectory$step) == 12L
)


# Lesson 7: statevector backends and recorded execution --------------------

solution_07_circuit <- qvivid::example_circuit("ghz")
solution_07_reference <- qvivid::simulate_quantum(
  solution_07_circuit,
  backend = "reference",
  record = TRUE
)
solution_07_auto <- qvivid::simulate_quantum(
  solution_07_circuit,
  backend = "auto",
  record = FALSE
)
solution_07_state <- qvivid::state_data(
  solution_07_reference,
  include_zero = TRUE
)
solution_07_trajectory <- qvivid::trajectory_data(
  solution_07_reference,
  include_zero = TRUE
)

solution_07_norms <- vapply(
  split(solution_07_trajectory, solution_07_trajectory$step),
  function(frame) sum(frame$probability),
  numeric(1)
)

stopifnot(
  .qv_solution_equal(solution_07_reference$state, solution_07_auto$state),
  identical(solution_07_state$basis, c("000", "001", "010", "011", "100", "101", "110", "111")),
  max(abs(solution_07_norms - 1)) < 1e-12,
  length(unique(solution_07_trajectory$step)) == 4L,
  length(solution_07_reference$state) == 2^3
)


# Lesson 8: reproducible parameter experiments -----------------------------

solution_08_angles <- seq(0, 2 * pi, length.out = 25L)
solution_08_probability_one <- vapply(solution_08_angles, function(angle) {
  result <- qvivid::quantum_circuit(1, name = "RY sweep") |>
    qvivid::gate_ry(1, angle) |>
    qvivid::simulate_quantum(backend = "reference")
  result$probabilities[[2L]]
}, numeric(1))
solution_08_sweep <- data.frame(
  angle = solution_08_angles,
  simulated = solution_08_probability_one,
  analytic = sin(solution_08_angles / 2)^2,
  absolute_error = abs(
    solution_08_probability_one - sin(solution_08_angles / 2)^2
  )
)

stopifnot(
  max(solution_08_sweep$absolute_error) < 1e-12,
  .qv_solution_equal(solution_08_sweep$simulated[[1L]], 0),
  .qv_solution_equal(solution_08_sweep$simulated[[13L]], 1),
  .qv_solution_equal(utils::tail(solution_08_sweep$simulated, 1L), 0)
)

solution_08_capstone <- qvivid::example_circuit("ghz") |>
  qvivid::measure_all() |>
  qvivid::simulate_quantum(
    shots = 256,
    seed = 808,
    backend = "reference"
  )
solution_08_capstone_summary <- qvivid::state_summary(
  solution_08_capstone,
  qubits = 1:3
)

stopifnot(
  identical(sort(solution_08_capstone$counts$basis), c("000", "111")),
  sum(solution_08_capstone$counts$count) == 256L,
  solution_08_capstone_summary$support_size == 2L,
  all(abs(solution_08_capstone_summary$qubits$purity - 0.5) < 1e-12)
)


# Capstone A: configurable two-qubit Grover search -------------------------

solution_08_grover_template <- function(target = "11") {
  stopifnot(target %in% c("00", "01", "10", "11"))
  bits <- strsplit(target, "", fixed = TRUE)[[1L]]
  flip <- c(2L, 1L)[bits == "0"]

  circuit <- qvivid::quantum_circuit(
    2,
    name = paste("Grover target", target)
  ) |>
    qvivid::gate_h(1) |>
    qvivid::gate_h(2)

  for (qubit in flip) circuit <- qvivid::gate_x(circuit, qubit)
  circuit <- qvivid::gate_cz(circuit, 1, 2)
  for (qubit in rev(flip)) circuit <- qvivid::gate_x(circuit, qubit)
  oracle_step <- 3L + 2L * length(flip)

  circuit <- circuit |>
    qvivid::gate_h(1) |>
    qvivid::gate_h(2) |>
    qvivid::gate_x(1) |>
    qvivid::gate_x(2) |>
    qvivid::gate_cz(1, 2) |>
    qvivid::gate_x(1) |>
    qvivid::gate_x(2) |>
    qvivid::gate_h(1) |>
    qvivid::gate_h(2)

  list(circuit = circuit, preparation_step = 2L, oracle_step = oracle_step)
}

solution_08_grover_results <- lapply(
  c("00", "01", "10", "11"),
  function(target) {
    specification <- solution_08_grover_template(target)
    result <- qvivid::simulate_quantum(
      specification$circuit,
      backend = "reference",
      record = TRUE
    )
    preparation <- result$trajectory[[specification$preparation_step + 1L]]$state
    oracle <- result$trajectory[[specification$oracle_step + 1L]]$state
    final <- qvivid::state_data(result, include_zero = FALSE)

    stopifnot(
      max(abs(Mod(preparation)^2 - 0.25)) < 1e-12,
      max(abs(Mod(oracle)^2 - 0.25)) < 1e-12,
      sum(Re(oracle) < 0) == 1L,
      identical(final$basis, target),
      abs(final$probability - 1) < 1e-12
    )
    result
  }
)
names(solution_08_grover_results) <- c("00", "01", "10", "11")


# Capstone B: entanglement parameter map -----------------------------------

solution_08_entanglement_angles <- seq(0, pi, length.out = 51L)
solution_08_entanglement_data <- do.call(rbind, lapply(
  solution_08_entanglement_angles,
  function(angle) {
    result <- qvivid::quantum_circuit(2) |>
      qvivid::gate_ry(1, angle) |>
      qvivid::gate_cx(1, 2) |>
      qvivid::simulate_quantum(backend = "reference")
    reduced <- qvivid::bloch_vector(result, qubit = 1)
    data.frame(
      theta = angle,
      entropy = qvivid::entanglement_entropy(result, qubits = 1),
      purity = reduced$purity,
      radius = reduced$radius
    )
  }
))

solution_08_middle <- which.min(abs(solution_08_entanglement_angles - pi / 2))
stopifnot(
  .qv_solution_equal(solution_08_entanglement_data$entropy[[1L]], 0),
  .qv_solution_equal(
    solution_08_entanglement_data$entropy[[solution_08_middle]],
    1
  ),
  .qv_solution_equal(
    solution_08_entanglement_data$purity[[solution_08_middle]],
    0.5
  ),
  .qv_solution_equal(utils::tail(solution_08_entanglement_data$entropy, 1L), 0)
)


# Capstone C: custom Fourier round trip ------------------------------------

solution_08_qft4 <- outer(
  0:3,
  0:3,
  function(j, k) exp(2i * pi * j * k / 4)
) / 2
solution_08_inverse_qft4 <- Conj(t(solution_08_qft4))
stopifnot(
  max(Mod(solution_08_inverse_qft4 %*% solution_08_qft4 - diag(4))) < 1e-12
)

solution_08_qft_round_trip <- qvivid::quantum_circuit(2) |>
  qvivid::gate_unitary(solution_08_qft4, c(2, 1), label = "QFT") |>
  qvivid::gate_unitary(
    solution_08_inverse_qft4,
    c(2, 1),
    label = "inverse QFT"
  )

solution_08_qft_errors <- numeric()
for (label in c("00", "01", "10", "11")) {
  expected <- qvivid::basis_state(label)
  for (backend in c("reference", "native")) {
    result <- qvivid::simulate_quantum(
      solution_08_qft_round_trip,
      initial_state = expected,
      backend = backend
    )
    overlap <- sum(Conj(expected) * result$state)
    aligned <- result$state * exp(-1i * Arg(overlap))
    key <- paste(label, backend, sep = ":")
    solution_08_qft_errors[[key]] <- max(Mod(aligned - expected))
  }
}
stopifnot(max(solution_08_qft_errors) < 1e-12)

invisible(TRUE)
