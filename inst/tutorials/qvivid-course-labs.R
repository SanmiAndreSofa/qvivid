# qvivid course labs -------------------------------------------------------
#
# This is the runnable practice scaffold for lessons 1-8. Every TODO begins
# with a valid value. Run the whole file once, then change one value or circuit
# at a time and explain the result before consulting the solutions.
#
# Scope: qvivid currently provides exact pure-state simulation and terminal
# measurement. It does not model noise, hardware execution, mid-circuit
# collapse, reset, or classical feed-forward.

if (!requireNamespace("qvivid", quietly = TRUE)) {
  stop("Install qvivid before running the course labs.", call. = FALSE)
}

.qv_lab_equal <- function(x, y, tolerance = 1e-12) {
  isTRUE(all.equal(x, y, tolerance = tolerance, check.attributes = FALSE))
}

lab_course <- qvivid::quantum_lessons()
stopifnot(
  nrow(lab_course) == 9L,
  identical(lab_course$order, 0:8)
)

# Lesson 1: Your first qubit -----------------------------------------------

lab_01_zero <- qvivid::basis_state("0")
lab_01_one <- qvivid::basis_state("1")
lab_01_superposition <- qvivid::simulate_quantum(
  qvivid::example_circuit("hadamard"),
  backend = "reference"
)
lab_01_summary <- qvivid::state_summary(lab_01_superposition, qubits = 1)

stopifnot(
  .qv_lab_equal(sum(Mod(lab_01_zero)^2), 1),
  .qv_lab_equal(sum(Mod(lab_01_one)^2), 1),
  .qv_lab_equal(lab_01_superposition$probabilities, c(0.5, 0.5))
)

# TODO 1A: Predict which entry is non-zero before changing this label.
lab_01_basis_label <- "0"
lab_01_challenge_state <- qvivid::basis_state(lab_01_basis_label)

# TODO 1B: Explain why amplitudes 1/sqrt(2) lead to probabilities 1/2.
lab_01_amplitudes <- lab_01_superposition$state
lab_01_probabilities <- Mod(lab_01_amplitudes)^2


# Lesson 2: Gates and circuits ---------------------------------------------

lab_02_h <- qvivid::gate_matrix("H")
lab_02_identity_check <- Conj(t(lab_02_h)) %*% lab_02_h

lab_02_round_trip <- qvivid::quantum_circuit(1, name = "H followed by H") |>
  qvivid::gate_h(1) |>
  qvivid::gate_h(1) |>
  qvivid::simulate_quantum(backend = "reference")

stopifnot(
  .qv_lab_equal(lab_02_identity_check, diag(2)),
  .qv_lab_equal(lab_02_round_trip$state, qvivid::basis_state("0"))
)

# TODO 2A: Change the gate name to Y or Z. Verify U* U = I each time.
lab_02_gate_name <- "X"
lab_02_gate <- qvivid::gate_matrix(lab_02_gate_name)
lab_02_unitarity <- Conj(t(lab_02_gate)) %*% lab_02_gate

# TODO 2B: Build the same one-qubit operation through gate_unitary().
lab_02_custom <- qvivid::quantum_circuit(1, name = "Matrix-defined H") |>
  qvivid::gate_unitary(lab_02_h, qubits = 1, label = "H")
lab_02_custom_result <- qvivid::simulate_quantum(
  lab_02_custom,
  backend = "reference"
)


# Lesson 3: Phase and the Bloch sphere -------------------------------------

lab_03_angle <- pi / 2
lab_03_circuit <- qvivid::quantum_circuit(1, name = "Relative phase") |>
  qvivid::gate_h(1) |>
  qvivid::gate_rz(1, lab_03_angle)
lab_03_result <- qvivid::simulate_quantum(
  lab_03_circuit,
  backend = "reference",
  record = TRUE
)
lab_03_bloch <- qvivid::bloch_vector(lab_03_result)
lab_03_path <- qvivid::trajectory_bloch(lab_03_result)

stopifnot(
  .qv_lab_equal(lab_03_result$probabilities, c(0.5, 0.5)),
  .qv_lab_equal(c(lab_03_bloch$x, lab_03_bloch$y, lab_03_bloch$z), c(0, 1, 0))
)

# TODO 3A: Try 0, pi/2, pi, and 3*pi/2. What moves, and what stays fixed?
lab_03_challenge_angle <- pi / 2
lab_03_challenge <- qvivid::quantum_circuit(1, name = "Angle challenge") |>
  qvivid::gate_h(1) |>
  qvivid::gate_rz(1, lab_03_challenge_angle) |>
  qvivid::simulate_quantum(backend = "reference")

# TODO 3B: When working interactively, visualize the recorded path with:
# qvivid::plot_bloch(lab_03_result, trajectory = TRUE, theme = "npj")


# Lesson 4: Entanglement and reduced states --------------------------------

lab_04_bell <- qvivid::simulate_quantum(
  qvivid::example_circuit("bell"),
  backend = "reference"
)
lab_04_q1 <- qvivid::reduced_density_matrix(lab_04_bell, qubits = 1)
lab_04_entropy <- qvivid::entanglement_entropy(lab_04_bell, qubits = 1)
lab_04_bloch <- qvivid::bloch_vector(lab_04_bell, qubit = 1)

stopifnot(
  .qv_lab_equal(lab_04_q1, diag(as.complex(c(0.5, 0.5)))),
  .qv_lab_equal(lab_04_entropy, 1),
  .qv_lab_equal(lab_04_bloch$purity, 0.5)
)

# TODO 4A: Compare Bell and product states. Mixed reduced states do not imply
# that the complete two-qubit state is mixed.
lab_04_product <- qvivid::basis_state("00")
lab_04_product_entropy <- qvivid::entanglement_entropy(
  lab_04_product,
  qubits = 1
)

# TODO 4B: Retain qubits 1:2 from a three-qubit GHZ state and predict entropy.
lab_04_ghz <- qvivid::simulate_quantum(
  qvivid::example_circuit("ghz"),
  backend = "reference"
)
lab_04_ghz_entropy <- qvivid::entanglement_entropy(
  lab_04_ghz,
  qubits = 1:2
)


# Lesson 5: Measurement and uncertainty -----------------------------------

lab_05_shots <- 512L
lab_05_measured <- qvivid::example_circuit("hadamard") |>
  qvivid::measure_all() |>
  qvivid::simulate_quantum(
    shots = lab_05_shots,
    seed = 2026,
    backend = "reference"
  )
lab_05_count_total <- sum(lab_05_measured$counts$count)

stopifnot(
  identical(lab_05_count_total, lab_05_shots),
  .qv_lab_equal(lab_05_measured$probabilities, c(0.5, 0.5))
)

# TODO 5A: Try 32, 128, and 2048 shots with the same seed. Compare the sampled
# frequency with the exact probability, and explain why they need not match.
lab_05_challenge_shots <- 128L
lab_05_challenge <- qvivid::example_circuit("hadamard") |>
  qvivid::measure_all() |>
  qvivid::simulate_quantum(
    shots = lab_05_challenge_shots,
    seed = 2026,
    backend = "reference"
  )

# TODO 5B: Trace this one-based qubit-to-classical-bit mapping. The answer is
# deterministic because the input is a basis state.
lab_05_mapping <- qvivid::quantum_circuit(2, n_clbits = 2, name = "Bit map") |>
  qvivid::gate_x(1) |>
  qvivid::measure(qubits = c(1, 2), clbits = c(2, 1)) |>
  qvivid::simulate_quantum(shots = 32, seed = 7, backend = "reference")


# Lesson 6: Quantum algorithms ---------------------------------------------

lab_06_kickback <- qvivid::simulate_quantum(
  qvivid::example_circuit("phase-kickback"),
  backend = "reference"
)
lab_06_grover <- qvivid::simulate_quantum(
  qvivid::example_circuit("grover-two"),
  backend = "reference",
  record = TRUE
)
lab_06_answer <- qvivid::state_data(
  lab_06_grover,
  include_zero = FALSE
)

stopifnot(
  identical(lab_06_answer$basis, "11"),
  .qv_lab_equal(lab_06_answer$probability, 1)
)

# TODO 6A: Locate the oracle operation in the circuit and identify where the
# sign of |11> changes. State probabilities alone cannot reveal that sign.
lab_06_trajectory <- qvivid::trajectory_data(
  lab_06_grover,
  include_zero = TRUE
)

# TODO 6B: Explain how the diffusion steps convert a phase mark into a
# probability advantage. Use state_summary() at selected trajectory steps.
lab_06_summary <- qvivid::state_summary(lab_06_grover)


# Lesson 7: Inside the simulator -------------------------------------------

lab_07_circuit <- qvivid::example_circuit("ghz")
lab_07_reference <- qvivid::simulate_quantum(
  lab_07_circuit,
  backend = "reference",
  record = TRUE
)
lab_07_auto <- qvivid::simulate_quantum(
  lab_07_circuit,
  backend = "auto",
  record = FALSE
)
lab_07_frames <- qvivid::trajectory_data(
  lab_07_reference,
  include_zero = FALSE
)

stopifnot(
  .qv_lab_equal(lab_07_reference$state, lab_07_auto$state),
  .qv_lab_equal(sum(lab_07_reference$probabilities), 1),
  max(lab_07_frames$step) == length(lab_07_circuit$operations)
)

# TODO 7A: Inspect the basis column. Qubit 1 is the least-significant state
# bit, while labels are displayed from the highest qubit down to qubit 1.
lab_07_state_table <- qvivid::state_data(
  lab_07_reference,
  include_zero = TRUE
)

# TODO 7B: Set record = FALSE above and compare object.size(). Do not infer
# process peak memory from object.size(); it only describes retained R objects.
lab_07_retained_bytes <- as.numeric(utils::object.size(lab_07_reference))


# Lesson 8: Expert capstones ------------------------------------------------

lab_08_angles <- seq(0, 2 * pi, length.out = 13L)
lab_08_probability_one <- vapply(lab_08_angles, function(angle) {
  result <- qvivid::quantum_circuit(1, name = "RY sweep") |>
    qvivid::gate_ry(1, angle) |>
    qvivid::simulate_quantum(backend = "reference")
  result$probabilities[[2L]]
}, numeric(1))
lab_08_sweep <- data.frame(
  angle = lab_08_angles,
  probability_one = lab_08_probability_one,
  analytic = sin(lab_08_angles / 2)^2
)

stopifnot(
  max(abs(lab_08_sweep$probability_one - lab_08_sweep$analytic)) < 1e-12
)

# TODO 8A: Increase the grid density, then plot probability_one against angle
# with base R or ggplot2. Label angles in radians and state the exact formula.
lab_08_grid_size <- length(lab_08_angles)

# TODO 8B: Design a three-qubit capstone with a prediction, an exact-state
# check, a seeded measurement experiment, and one publication-ready figure.
# Keep larger registers as unexecuted planning work until memory is estimated.
lab_08_capstone <- qvivid::example_circuit("ghz") |>
  qvivid::measure_all() |>
  qvivid::simulate_quantum(
    shots = 256,
    seed = 808,
    backend = "reference"
  )

invisible(TRUE)
