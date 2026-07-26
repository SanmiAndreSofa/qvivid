test_that("basis states follow displayed high-to-low bit order", {
  expected <- list(
    "0" = c(1, 0),
    "1" = c(0, 1),
    "01" = c(0, 1, 0, 0),
    "10" = c(0, 0, 1, 0),
    "101" = c(0, 0, 0, 0, 0, 1, 0, 0)
  )
  for (label in names(expected)) {
    state <- basis_state(label)
    expect_type(state, "complex")
    expect_equal(state, as.complex(expected[[label]]))
    expect_equal(sum(Mod(state)^2), 1)
    populated <- state_data(state, include_zero = FALSE)
    expect_identical(populated$basis, label)
  }

  expect_error(basis_state(""), "binary character")
  expect_error(basis_state("012"), "binary character")
  expect_error(basis_state(c("0", "1")), "binary character")
  expect_error(basis_state(1), "binary character")
})

test_that("basis-state construction observes the package memory option", {
  old_options <- options(qvivid.memory_limit_gib = 1e-12)
  on.exit(options(old_options), add = TRUE)
  expect_error(basis_state("0"), "estimated to require")
})

test_that("standard gate matrices are complex, labelled, and unitary", {
  fixed <- c("H", "X", "Y", "Z", "S", "T", "CX", "CZ", "SWAP")
  rotations <- c("RX", "RY", "RZ")
  for (name in fixed) {
    matrix <- gate_matrix(name)
    dimension <- if (name %in% c("CX", "CZ", "SWAP")) 4L else 2L
    expect_type(matrix, "complex")
    expect_identical(dim(matrix), c(dimension, dimension))
    expect_equal(
      unname(Conj(t(matrix)) %*% matrix),
      unname(diag(as.complex(1), dimension)),
      tolerance = 1e-12
    )
  }
  for (name in rotations) {
    matrix <- gate_matrix(tolower(name), theta = 0.37)
    expect_type(matrix, "complex")
    expect_equal(
      unname(Conj(t(matrix)) %*% matrix),
      unname(diag(as.complex(1), 2L)),
      tolerance = 1e-12
    )
  }

  expect_identical(
    dimnames(gate_matrix("H")),
    list(output = c("|0\u27e9", "|1\u27e9"), input = c("|0\u27e9", "|1\u27e9"))
  )
  expect_identical(
    dimnames(gate_matrix("CX")),
    list(
      output = c("|00\u27e9", "|01\u27e9", "|10\u27e9", "|11\u27e9"),
      input = c("|00\u27e9", "|01\u27e9", "|10\u27e9", "|11\u27e9")
    )
  )
})

test_that("gate-matrix conventions match circuit gates", {
  expect_equal(
    unname(gate_matrix("H")),
    matrix(as.complex(c(1, 1, 1, -1) / sqrt(2)), 2L, byrow = TRUE)
  )
  expect_equal(
    unname(gate_matrix("RX", pi)),
    matrix(c(0, -1i, -1i, 0), 2L, byrow = TRUE),
    tolerance = 1e-12
  )
  expect_equal(
    unname(gate_matrix("RZ", pi / 2)),
    diag(c(exp(-1i * pi / 4), exp(1i * pi / 4))),
    tolerance = 1e-12
  )

  direct <- quantum_circuit(1) |>
    gate_h(1) |>
    simulate_quantum(backend = "reference")
  custom <- quantum_circuit(1) |>
    gate_unitary(gate_matrix("H"), qubits = 1, label = "H matrix") |>
    simulate_quantum(backend = "reference")
  expect_equal(custom$state, direct$state, tolerance = 1e-12)

  expect_error(gate_matrix("not-a-gate"), "Unknown standard gate")
  expect_error(gate_matrix("RX"), "theta")
  expect_error(gate_matrix("H", theta = 1), "must be `NULL`")
  expect_error(gate_matrix("RY", theta = Inf), "finite numeric")
})

test_that("state summaries have a stable factual schema", {
  result <- example_circuit("bell") |>
    simulate_quantum(backend = "reference")
  summary <- state_summary(result, qubits = 1:2)

  expect_s3_class(summary, "qv_state_summary")
  expect_named(
    summary,
    c(
      "n_qubits", "dimension", "norm", "support_size", "states",
      "qubits", "tolerance", "truncated", "schema_version"
    ),
    ignore.order = FALSE
  )
  expect_identical(summary$n_qubits, 2L)
  expect_identical(summary$dimension, 4)
  expect_equal(summary$norm, 1, tolerance = 1e-12)
  expect_identical(summary$support_size, 2L)
  expect_identical(summary$states$basis, c("00", "11"))
  expect_equal(summary$states$probability, c(0.5, 0.5), tolerance = 1e-12)
  expect_named(
    summary$states,
    c("index", "basis", "real", "imaginary", "magnitude", "probability", "phase"),
    ignore.order = FALSE
  )
  expect_named(
    summary$qubits,
    c("qubit", "x", "y", "z", "radius", "purity"),
    ignore.order = FALSE
  )
  expect_identical(summary$qubits$qubit, 1:2)
  expect_equal(summary$qubits$radius, c(0, 0), tolerance = 1e-12)
  expect_equal(summary$qubits$purity, c(0.5, 0.5), tolerance = 1e-12)
  expect_false(summary$truncated)
  expect_identical(summary$schema_version, 1L)
  expect_invisible(print(summary))
})

test_that("state summaries are deterministic and expose explicit truncation", {
  bell <- simulate_quantum(example_circuit("bell"), backend = "reference")
  compact <- state_summary(bell, top = 1)
  expect_identical(compact$states$index, 0L)
  expect_true(compact$truncated)
  expect_equal(nrow(compact$qubits), 0L)

  phased <- state_summary(bell$state * exp(1i * 0.83), qubits = 1:2)
  original <- state_summary(bell, qubits = 1:2)
  expect_equal(phased$states$probability, original$states$probability)
  expect_equal(phased$qubits, original$qubits, tolerance = 1e-12)

  expect_error(state_summary(c(1, 1)), "normalized statevector")
  expect_error(state_summary(bell, top = 0), "positive whole")
  expect_error(state_summary(bell, qubits = 0), "one-based")
  expect_error(state_summary(bell, tolerance = -1), "non-negative")
})

test_that("state summaries select top amplitudes without expanding sparse labels", {
  state <- complex(length.out = 2^18)
  populated <- c(1L, 2^17 + 1L, 2^18)
  state[populated] <- sqrt(c(0.4, 0.4, 0.2)) + 0i

  compact <- state_summary(state, top = 2)
  expect_identical(compact$support_size, 3L)
  expect_identical(compact$states$index, c(0L, 131072L))
  expect_equal(compact$states$probability, c(0.4, 0.4), tolerance = 1e-12)
  expect_identical(nchar(compact$states$basis), c(18L, 18L))
  expect_true(compact$truncated)
})

test_that("canonical teaching examples return circuits with exact targets", {
  names <- c("hadamard", "bell", "ghz", "phase-kickback", "grover-two")
  operation_counts <- c(1L, 2L, 3L, 4L, 12L)
  for (index in seq_along(names)) {
    circuit <- example_circuit(names[index])
    expect_s3_class(circuit, "qv_circuit")
    expect_length(circuit$operations, operation_counts[index])
    expect_false(
      any(vapply(circuit$operations, function(operation) identical(operation$type, "measure"), logical(1)))
    )
  }

  hadamard <- simulate_quantum(example_circuit("hadamard"), backend = "reference")
  expect_equal(hadamard$state, c(1, 1) / sqrt(2) + 0i, tolerance = 1e-12)

  bell <- simulate_quantum(example_circuit("bell"), backend = "reference")
  expect_equal(
    bell$state,
    c(1 / sqrt(2), 0, 0, 1 / sqrt(2)) + 0i,
    tolerance = 1e-12
  )

  ghz <- simulate_quantum(example_circuit("ghz"), backend = "reference")
  expected_ghz <- rep(0 + 0i, 8L)
  expected_ghz[c(1L, 8L)] <- 1 / sqrt(2)
  expect_equal(ghz$state, expected_ghz, tolerance = 1e-12)

  kickback <- simulate_quantum(example_circuit("phase-kickback"), backend = "reference")
  expect_equal(kickback$state, c(0.5, -0.5, -0.5, 0.5) + 0i, tolerance = 1e-12)

  grover <- simulate_quantum(example_circuit("grover-two"), backend = "reference")
  populated <- state_data(grover, include_zero = FALSE)
  expect_identical(populated$basis, "11")
  expect_equal(populated$probability, 1, tolerance = 1e-12)
})

test_that("lesson catalog is ordered, filterable, and internally consistent", {
  catalog <- quantum_lessons()
  expected_ids <- c(
    "quantum-course",
    "quantum-01-first-qubit",
    "quantum-02-gates-circuits",
    "quantum-03-phase-bloch",
    "quantum-04-entanglement",
    "quantum-05-measurement",
    "quantum-06-algorithms",
    "quantum-07-simulator-lab",
    "quantum-08-capstones"
  )
  expected_levels <- c(
    "start", "novice", "novice", "foundation", "intermediate",
    "intermediate", "advanced", "advanced", "expert"
  )

  expect_s3_class(catalog, "qv_lesson_catalog")
  expect_named(
    catalog,
    c("id", "order", "level", "title", "minutes", "prerequisites", "topics", "vignette"),
    ignore.order = FALSE
  )
  expect_identical(catalog$id, expected_ids)
  expect_identical(catalog$vignette, expected_ids)
  expect_identical(catalog$order, 0:8)
  expect_identical(catalog$level, expected_levels)
  expect_type(catalog$minutes, "integer")
  expect_identical(anyDuplicated(catalog$id), 0L)

  for (row in seq_len(nrow(catalog))) {
    prerequisites <- catalog$prerequisites[row]
    if (!nzchar(prerequisites)) next
    required <- strsplit(prerequisites, ",", fixed = TRUE)[[1L]]
    positions <- match(required, catalog$id)
    expect_false(anyNA(positions))
    expect_true(all(positions < row))
  }

  novice <- quantum_lessons(level = "novice")
  expect_identical(novice$id, expected_ids[2:3])
  selected <- quantum_lessons(id = c(expected_ids[5], expected_ids[7]))
  expect_identical(selected$id, expected_ids[c(5, 7)])
  expect_invisible(print(catalog))

  expect_error(quantum_lessons(id = "missing"), "Unknown lesson ID")
  expect_error(quantum_lessons(level = "master"), "Unknown curriculum level")
  expect_error(quantum_lessons(open = TRUE), "exactly one")
  expect_error(quantum_lessons(open = NA), "TRUE or FALSE")
})

test_that("reduced density matrices have correct trace and subsystem order", {
  bell <- simulate_quantum(example_circuit("bell"), backend = "reference")
  reduced <- reduced_density_matrix(bell, qubits = 1)
  expect_true(is.matrix(reduced))
  expect_type(reduced, "complex")
  expect_equal(unname(reduced), unname(Conj(t(reduced))), tolerance = 1e-12)
  expect_equal(sum(diag(reduced)), 1 + 0i, tolerance = 1e-12)
  expect_equal(unname(reduced), diag(as.complex(c(0.5, 0.5))), tolerance = 1e-12)
  expect_identical(
    dimnames(reduced),
    list(output = c("|0\u27e9", "|1\u27e9"), input = c("|0\u27e9", "|1\u27e9"))
  )

  state <- basis_state("10")
  q1_q2 <- reduced_density_matrix(state, qubits = c(1, 2))
  q2_q1 <- reduced_density_matrix(state, qubits = c(2, 1))
  expect_equal(unname(Re(diag(q1_q2))), c(0, 1, 0, 0))
  expect_equal(unname(Re(diag(q2_q1))), c(0, 0, 1, 0))

  full <- reduced_density_matrix(bell, qubits = c(2, 1))
  expect_equal(
    unname(full),
    bell$state %*% Conj(t(bell$state)),
    tolerance = 1e-12
  )

  expect_error(reduced_density_matrix(bell, qubits = c(1, 1)), "duplicate")
  expect_error(reduced_density_matrix(bell, qubits = 3), "one-based")
})

test_that("reduced density matrices agree with an explicit partial trace", {
  explicit_partial_trace <- function(state, qubits) {
    n_qubits <- as.integer(log2(length(state)))
    environment <- setdiff(seq_len(n_qubits), qubits)
    local_index <- function(bits, positions) {
      if (!length(positions)) return(0L)
      as.integer(sum(
        bits[positions] * 2^rev(seq.int(0L, length(positions) - 1L))
      ))
    }

    amplitudes <- matrix(
      0 + 0i,
      nrow = 2^length(qubits),
      ncol = 2^length(environment)
    )
    for (index in seq_along(state)) {
      zero_based <- index - 1L
      bits <- bitwAnd(
        bitwShiftR(zero_based, seq.int(0L, n_qubits - 1L)),
        1L
      )
      row <- local_index(bits, qubits) + 1L
      column <- local_index(bits, environment) + 1L
      amplitudes[row, column] <- state[index]
    }
    amplitudes %*% Conj(t(amplitudes))
  }

  set.seed(26072026)
  for (n_qubits in 2:5) {
    for (iteration in 1:5) {
      state <- complex(
        real = stats::rnorm(2^n_qubits),
        imaginary = stats::rnorm(2^n_qubits)
      )
      state <- state / sqrt(sum(Mod(state)^2))
      retained_count <- (iteration - 1L) %% n_qubits + 1L
      qubits <- sample(seq_len(n_qubits), retained_count)

      observed <- reduced_density_matrix(state, qubits)
      expected <- explicit_partial_trace(state, qubits)
      expect_equal(unname(observed), expected, tolerance = 1e-12)

      complement <- setdiff(seq_len(n_qubits), qubits)
      if (length(complement)) {
        expect_equal(
          entanglement_entropy(state, qubits),
          entanglement_entropy(state, complement),
          tolerance = 1e-11
        )
      }
    }
  }
})

test_that("reduced-density construction observes the memory option", {
  state <- c(1 + 0i, 0 + 0i)
  old_options <- options(qvivid.memory_limit_gib = 1e-12)
  on.exit(options(old_options), add = TRUE)
  expect_error(
    reduced_density_matrix(state, qubits = 1),
    "estimated to require"
  )
})

test_that("entanglement entropy distinguishes product, Bell, and GHZ states", {
  product <- basis_state("000")
  bell <- simulate_quantum(example_circuit("bell"), backend = "reference")
  ghz <- simulate_quantum(example_circuit("ghz"), backend = "reference")

  expect_identical(entanglement_entropy(product, qubits = 1), 0)
  expect_equal(entanglement_entropy(bell, qubits = 1), 1, tolerance = 1e-12)
  expect_equal(entanglement_entropy(bell, qubits = 2), 1, tolerance = 1e-12)
  expect_equal(entanglement_entropy(bell, qubits = c(1, 2)), 0, tolerance = 1e-12)
  expect_equal(entanglement_entropy(ghz, qubits = 1), 1, tolerance = 1e-12)
  expect_equal(entanglement_entropy(ghz, qubits = c(1, 2)), 1, tolerance = 1e-12)
  expect_equal(
    entanglement_entropy(bell, qubits = 1, base = exp(1)),
    log(2),
    tolerance = 1e-12
  )
  large_base <- 1e100
  expect_equal(
    entanglement_entropy(
      bell,
      qubits = 1,
      base = large_base,
      tolerance = 0.01
    ),
    log(2) / log(large_base),
    tolerance = 1e-15
  )
  expect_equal(
    entanglement_entropy(bell, qubits = 1, tolerance = 0.75),
    1,
    tolerance = 1e-12
  )

  expect_error(entanglement_entropy(bell, qubits = 1, base = 1), "greater than 1")
  expect_error(entanglement_entropy(bell, qubits = 1, base = 0.5), "greater than 1")
  expect_error(
    entanglement_entropy(bell, qubits = 1, tolerance = 1),
    "in [0, 1)",
    fixed = TRUE
  )
})

test_that("pure-state entropy uses the smaller side of a large partition", {
  state <- complex(length.out = 2^13)
  state[c(1L, 2^12 + 2L)] <- 1 / sqrt(2)
  old_options <- options(qvivid.memory_limit_gib = 0.001)
  on.exit(options(old_options), add = TRUE)

  expect_identical(entanglement_entropy(state, qubits = 1:13), 0)
  expect_equal(
    entanglement_entropy(state, qubits = 1:12),
    1,
    tolerance = 1e-12
  )
  expect_equal(
    entanglement_entropy(state, qubits = 2:13),
    1,
    tolerance = 1e-12
  )
})
