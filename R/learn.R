.qv_learning_state <- function(x, argument = "x") {
  state <- if (inherits(x, "qv_result")) x$state else x
  n_qubits <- tryCatch(
    .qv_state_nqubits(state),
    error = function(error) {
      .qv_abort("`%s` must be a normalized statevector or `qv_result`: %s", argument, error$message)
    }
  )
  tryCatch(
    .qv_validate_state(state, n_qubits),
    error = function(error) {
      .qv_abort("`%s` must be a normalized statevector or `qv_result`: %s", argument, error$message)
    }
  )
}

.qv_learning_memory_guard <- function(bytes, purpose) {
  limit_gib <- getOption("qvivid.memory_limit_gib", 2)
  if (!is.numeric(limit_gib) || length(limit_gib) != 1L ||
      is.na(limit_gib) || limit_gib <= 0) {
    .qv_abort(
      "Option `qvivid.memory_limit_gib` must be one positive number or `Inf`."
    )
  }
  limit_bytes <- as.double(limit_gib) * 1024^3
  if (bytes > limit_bytes) {
    .qv_abort(
      paste0(
        "%s is estimated to require %s, above option ",
        "`qvivid.memory_limit_gib = %s`. Reduce the requested size or raise ",
        "the option only after confirming that enough memory is available."
      ),
      purpose,
      .qv_format_memory(bytes),
      format(limit_gib, scientific = FALSE, trim = TRUE)
    )
  }
  invisible(bytes)
}

#' Construct a computational basis state
#'
#' `basis_state()` turns a displayed binary ket label into the corresponding
#' dense qvivid statevector. The label is written from the highest-numbered
#' qubit to qubit 1, matching `state_data()` and qvivid plots.
#'
#' Allocation is checked against option `qvivid.memory_limit_gib`, which
#' defaults to 2 GiB. Raise the option only after confirming that sufficient
#' memory is available, or set it to `Inf` to explicitly disable the guard.
#'
#' @param label One non-empty binary character value, such as `"0"`, `"101"`,
#'   or `"0001"`. Ket punctuation is not included.
#' @return A normalized, plain complex vector of length `2^nchar(label)`.
#' @examples
#' basis_state("0")
#' state_data(basis_state("101"), include_zero = FALSE)
#' @export
basis_state <- function(label) {
  if (!is.character(label) || length(label) != 1L || is.na(label) ||
      !nzchar(label) || !grepl("^[01]+$", label)) {
    .qv_abort("`label` must be one non-empty binary character value such as `\"010\"`.")
  }
  n_qubits <- .qv_validate_n_qubits(nchar(label, type = "chars"))
  dimension <- 2^as.double(n_qubits)
  .qv_learning_memory_guard(
    dimension * 16,
    sprintf("Constructing the %d-qubit basis state", n_qubits)
  )

  bits <- as.integer(strsplit(label, "", fixed = TRUE)[[1L]])
  index <- sum(bits * 2^rev(seq.int(0L, n_qubits - 1L)))
  state <- complex(length.out = dimension)
  state[index + 1] <- 1 + 0i
  state
}

#' Inspect a standard quantum gate matrix
#'
#' Returns the exact local unitary used by qvivid's standard gate functions.
#' For a two-qubit gate, rows and columns use local basis order
#' `|00>, |01>, |10>, |11>`, with the first circuit qubit locally most
#' significant, matching `gate_unitary()`.
#'
#' @param name One gate name: `"H"`, `"X"`, `"Y"`, `"Z"`, `"S"`, `"T"`,
#'   `"RX"`, `"RY"`, `"RZ"`, `"CX"`, `"CZ"`, or `"SWAP"`. Matching is
#'   case-insensitive.
#' @param theta A finite rotation angle in radians. It is required for
#'   `RX`, `RY`, and `RZ` and must be `NULL` for fixed gates.
#' @return A plain complex matrix with ket-labelled rows and columns.
#' @examples
#' gate_matrix("H")
#' gate_matrix("rz", theta = pi / 3)
#' @export
gate_matrix <- function(name, theta = NULL) {
  choices <- c("H", "X", "Y", "Z", "S", "T", "RX", "RY", "RZ", "CX", "CZ", "SWAP")
  if (!is.character(name) || length(name) != 1L || is.na(name) || !nzchar(name)) {
    .qv_abort("`name` must be one non-empty standard gate name.")
  }
  name <- toupper(name)
  if (!name %in% choices) {
    .qv_abort(
      "Unknown standard gate `%s`; choose one of %s.",
      name,
      paste(choices, collapse = ", ")
    )
  }

  rotating <- name %in% c("RX", "RY", "RZ")
  if (rotating) {
    if (!is.numeric(theta) || length(theta) != 1L || !is.finite(theta)) {
      .qv_abort("`theta` must be one finite numeric angle for gate `%s`.", name)
    }
  } else if (!is.null(theta)) {
    .qv_abort("`theta` must be `NULL` for fixed gate `%s`.", name)
  }

  output <- .qv_gate_matrix(name, theta)
  output <- matrix(as.complex(output), nrow = nrow(output), ncol = ncol(output))
  basis <- if (nrow(output) == 2L) c("0", "1") else c("00", "01", "10", "11")
  labels <- .qv_ket(basis)
  dimnames(output) <- list(output = labels, input = labels)
  output
}

.qv_empty_qubit_summary <- function() {
  data.frame(
    qubit = integer(),
    x = numeric(),
    y = numeric(),
    z = numeric(),
    radius = numeric(),
    purity = numeric(),
    stringsAsFactors = FALSE
  )
}

.qv_format_console_amplitude <- function(value, digits = 6L, tolerance = 1e-14) {
  real <- Re(value)
  imaginary <- Im(value)
  if (abs(real) < tolerance) real <- 0
  if (abs(imaginary) < tolerance) imaginary <- 0
  real_text <- format(signif(real, digits), trim = TRUE, scientific = FALSE)
  imaginary_text <- format(signif(abs(imaginary), digits), trim = TRUE, scientific = FALSE)
  if (imaginary == 0) return(real_text)
  if (real == 0) {
    return(paste0(if (imaginary < 0) "-" else "", imaginary_text, "i"))
  }
  paste0(real_text, if (imaginary < 0) " - " else " + ", imaginary_text, "i")
}

#' Summarize and explain a quantum state
#'
#' Produces a compact, machine-readable summary while the print method gives a
#' learner-friendly account of the populated basis states and any requested
#' reduced single-qubit states. Probabilities and Bloch quantities are derived
#' from the same public contracts used by qvivid's plots.
#'
#' @param x A normalized complex statevector or `qv_result`.
#' @param top Maximum number of populated basis states retained, ordered by
#'   decreasing probability with statevector index as a deterministic tie
#'   breaker.
#' @param qubits Optional one-based qubit indices for reduced Bloch summaries.
#'   The default `integer()` avoids additional full-state scans.
#' @param tolerance Non-negative probability threshold used to identify
#'   populated amplitudes.
#' @return A `qv_state_summary` list. Its stable fields are `n_qubits`,
#'   `dimension`, `norm`, `support_size`, `states`, `qubits`, `tolerance`,
#'   `truncated`, and `schema_version`. `states` uses the stable
#'   `state_data()` columns. `qubits` has columns `qubit`, `x`, `y`, `z`,
#'   `radius`, and `purity`.
#' @examples
#' bell <- example_circuit("bell") |>
#'   simulate_quantum(backend = "reference")
#' state_summary(bell, qubits = 1:2)
#' @export
state_summary <- function(
    x,
    top = 8L,
    qubits = integer(),
    tolerance = 1e-12) {
  state <- .qv_learning_state(x)
  n_qubits <- .qv_state_nqubits(state)
  if (!.qv_is_whole_number(top) || top < 1L || top > .Machine$integer.max) {
    .qv_abort("`top` must be one positive whole number.")
  }
  if (!is.numeric(tolerance) || length(tolerance) != 1L ||
      !is.finite(tolerance) || tolerance < 0) {
    .qv_abort("`tolerance` must be one finite non-negative number.")
  }
  if (is.null(qubits)) qubits <- integer()
  if (!is.numeric(qubits)) {
    .qv_abort("`qubits` must be `integer()` or contain one-based qubit indices.")
  }
  qubits <- if (length(qubits)) {
    .qv_validate_qubits(qubits, n_qubits, argument = "qubits")
  } else {
    integer()
  }

  probability <- Mod(state)^2
  populated <- which(probability > tolerance)
  support_size <- length(populated)
  retained_count <- min(as.integer(top), support_size)
  retained <- integer()
  if (retained_count > 0L) {
    populated_probability <- probability[populated]
    if (retained_count == support_size) {
      retained <- populated[
        order(-populated_probability, populated)
      ]
    } else {
      cutoff_position <- support_size - retained_count + 1L
      cutoff <- sort.int(
        populated_probability,
        partial = cutoff_position
      )[cutoff_position]
      above <- populated[populated_probability > cutoff]
      tied <- populated[populated_probability == cutoff]
      retained <- c(
        above,
        utils::head(tied, retained_count - length(above))
      )
      retained <- retained[order(-probability[retained], retained)]
    }
  }
  states <- .qv_state_data_indices(
    state,
    indices = retained - 1L,
    tolerance = tolerance
  )
  rownames(states) <- NULL

  qubit_data <- .qv_empty_qubit_summary()
  if (length(qubits)) {
    pieces <- lapply(qubits, function(qubit) {
      vector <- bloch_vector(state, qubit = qubit)
      data.frame(
        qubit = as.integer(qubit),
        x = vector$x,
        y = vector$y,
        z = vector$z,
        radius = vector$radius,
        purity = vector$purity,
        stringsAsFactors = FALSE
      )
    })
    qubit_data <- do.call(rbind, pieces)
    rownames(qubit_data) <- NULL
  }

  structure(
    list(
      n_qubits = as.integer(n_qubits),
      dimension = as.double(length(state)),
      norm = unname(sum(probability)),
      support_size = as.integer(support_size),
      states = states,
      qubits = qubit_data,
      tolerance = as.double(tolerance),
      truncated = support_size > nrow(states),
      schema_version = 1L
    ),
    class = "qv_state_summary"
  )
}

#' @export
print.qv_state_summary <- function(x, ...) {
  cat("<qv_state_summary>\n")
  cat(sprintf(
    "  %d qubit%s | dimension %.0f | norm %.12g\n",
    x$n_qubits,
    if (x$n_qubits == 1L) "" else "s",
    x$dimension,
    x$norm
  ))
  cat(sprintf(
    "  %d basis state%s above tolerance %.3g\n",
    x$support_size,
    if (x$support_size == 1L) "" else "s",
    x$tolerance
  ))
  if (nrow(x$states)) {
    cat("  Leading amplitudes:\n")
    for (index in seq_len(nrow(x$states))) {
      amplitude <- complex(
        real = x$states$real[index],
        imaginary = x$states$imaginary[index]
      )
      cat(sprintf(
        "    %s %s  probability %.6f\n",
        .qv_format_console_amplitude(amplitude),
        .qv_ket(x$states$basis[index]),
        x$states$probability[index]
      ))
    }
    if (isTRUE(x$truncated)) cat("    ... additional populated states omitted\n")
  }
  if (nrow(x$qubits)) {
    cat("  Reduced qubits:\n")
    for (index in seq_len(nrow(x$qubits))) {
      cat(sprintf(
        "    q%d  (x, y, z) = (%.6f, %.6f, %.6f) | radius %.6f | purity %.6f\n",
        x$qubits$qubit[index],
        x$qubits$x[index],
        x$qubits$y[index],
        x$qubits$z[index],
        x$qubits$radius[index],
        x$qubits$purity[index]
      ))
    }
  }
  invisible(x)
}

#' Build a canonical teaching circuit
#'
#' The returned circuit contains only unitary operations, so learners can
#' inspect exact states, record trajectories, or append `measure_all()` as the
#' lesson requires.
#'
#' @param name One of `"hadamard"`, `"bell"`, `"ghz"`,
#'   `"phase-kickback"`, or `"grover-two"`.
#' @return An ordinary `qv_circuit`; simulation is always explicit through
#'   `simulate_quantum()`.
#' @examples
#' example_circuit("bell") |>
#'   simulate_quantum(backend = "reference")
#' @export
example_circuit <- function(
    name = c("hadamard", "bell", "ghz", "phase-kickback", "grover-two")) {
  name <- match.arg(name)
  switch(
    name,
    hadamard = quantum_circuit(1, name = "Hadamard superposition") |>
      gate_h(1),
    bell = quantum_circuit(2, name = "Bell state") |>
      gate_h(1) |>
      gate_cx(1, 2),
    ghz = quantum_circuit(3, name = "GHZ state") |>
      gate_h(1) |>
      gate_cx(1, 2) |>
      gate_cx(2, 3),
    `phase-kickback` = quantum_circuit(2, name = "Phase kickback") |>
      gate_x(2) |>
      gate_h(2) |>
      gate_h(1) |>
      gate_cx(1, 2),
    `grover-two` = quantum_circuit(2, name = "Two-qubit Grover search") |>
      gate_h(1) |>
      gate_h(2) |>
      gate_cz(1, 2) |>
      gate_h(1) |>
      gate_h(2) |>
      gate_x(1) |>
      gate_x(2) |>
      gate_cz(1, 2) |>
      gate_x(1) |>
      gate_x(2) |>
      gate_h(1) |>
      gate_h(2)
  )
}

.qv_lesson_catalog <- function() {
  data.frame(
    id = c(
      "quantum-course",
      "quantum-01-first-qubit",
      "quantum-02-gates-circuits",
      "quantum-03-phase-bloch",
      "quantum-04-entanglement",
      "quantum-05-measurement",
      "quantum-06-algorithms",
      "quantum-07-simulator-lab",
      "quantum-08-capstones"
    ),
    order = 0:8,
    level = c(
      "start", "novice", "novice", "foundation", "intermediate",
      "intermediate", "advanced", "advanced", "expert"
    ),
    title = c(
      "Quantum computing with qvivid",
      "Your first qubit",
      "Gates and circuits",
      "Phase and the Bloch sphere",
      "Entanglement and reduced states",
      "Measurement and uncertainty",
      "Quantum algorithms",
      "Inside the simulator",
      "Expert capstones"
    ),
    minutes = as.integer(c(15, 40, 50, 55, 65, 55, 80, 75, 120)),
    prerequisites = c(
      "",
      "quantum-course",
      "quantum-01-first-qubit",
      "quantum-02-gates-circuits",
      "quantum-03-phase-bloch",
      "quantum-04-entanglement",
      "quantum-05-measurement",
      "quantum-06-algorithms",
      "quantum-07-simulator-lab"
    ),
    topics = c(
      "roadmap,setup,reproducibility",
      "qubits,basis states,superposition",
      "unitaries,gate matrices,circuit composition",
      "complex phase,rotations,Bloch geometry",
      "Bell states,reduced density matrices,entropy",
      "Born rule,shots,classical-bit mapping",
      "phase kickback,Grover search,algorithm design",
      "statevectors,backends,memory,validation",
      "experiments,analysis,publication,research projects"
    ),
    vignette = c(
      "quantum-course",
      "quantum-01-first-qubit",
      "quantum-02-gates-circuits",
      "quantum-03-phase-bloch",
      "quantum-04-entanglement",
      "quantum-05-measurement",
      "quantum-06-algorithms",
      "quantum-07-simulator-lab",
      "quantum-08-capstones"
    ),
    stringsAsFactors = FALSE
  )
}

#' Discover the qvivid quantum-computing curriculum
#'
#' Returns the complete novice-to-expert lesson map or a deterministic subset.
#' No browser is opened unless `open = TRUE` is explicitly requested.
#'
#' @param id Optional lesson ID or vector of lesson IDs.
#' @param level Optional level or vector of levels: `"start"`, `"novice"`,
#'   `"foundation"`, `"intermediate"`, `"advanced"`, or `"expert"`.
#' @param open Open the selected installed vignette. This requires exactly one
#'   selected lesson and is `FALSE` by default.
#' @return A `qv_lesson_catalog` data frame with stable columns `id`, `order`,
#'   `level`, `title`, `minutes`, `prerequisites`, `topics`, and `vignette`.
#' @examples
#' quantum_lessons()
#' quantum_lessons(level = "novice")
#' quantum_lessons(id = "quantum-04-entanglement")
#' @export
quantum_lessons <- function(id = NULL, level = NULL, open = FALSE) {
  catalog <- .qv_lesson_catalog()
  valid_levels <- unique(catalog$level)
  if (!is.logical(open) || length(open) != 1L || is.na(open)) {
    .qv_abort("`open` must be TRUE or FALSE.")
  }
  if (!is.null(id)) {
    if (!is.character(id) || !length(id) || anyNA(id) || any(!nzchar(id))) {
      .qv_abort("`id` must be NULL or contain non-empty lesson IDs.")
    }
    unknown <- setdiff(id, catalog$id)
    if (length(unknown)) {
      .qv_abort(
        "Unknown lesson ID%s: %s.",
        if (length(unknown) == 1L) "" else "s",
        paste(unknown, collapse = ", ")
      )
    }
    catalog <- catalog[catalog$id %in% id, , drop = FALSE]
  }
  if (!is.null(level)) {
    if (!is.character(level) || !length(level) || anyNA(level) || any(!nzchar(level))) {
      .qv_abort("`level` must be NULL or contain curriculum level names.")
    }
    unknown <- setdiff(level, valid_levels)
    if (length(unknown)) {
      .qv_abort(
        "Unknown curriculum level%s: %s.",
        if (length(unknown) == 1L) "" else "s",
        paste(unknown, collapse = ", ")
      )
    }
    catalog <- catalog[catalog$level %in% level, , drop = FALSE]
  }
  rownames(catalog) <- NULL
  class(catalog) <- c("qv_lesson_catalog", "data.frame")

  if (isTRUE(open)) {
    if (nrow(catalog) != 1L) {
      .qv_abort("`open = TRUE` requires exactly one selected lesson.")
    }
    lesson <- tryCatch(
      utils::vignette(catalog$vignette[[1L]], package = "qvivid"),
      error = function(error) NULL
    )
    if (is.null(lesson)) {
      .qv_abort(
        "Installed lesson `%s` is unavailable; reinstall qvivid with its vignettes.",
        catalog$id[[1L]]
      )
    }
    print(lesson)
  }
  catalog
}

#' @export
print.qv_lesson_catalog <- function(x, ...) {
  cat("<qv_lesson_catalog>\n")
  cat(sprintf("  %d lesson%s\n", nrow(x), if (nrow(x) == 1L) "" else "s"))
  if (nrow(x)) {
    for (index in seq_len(nrow(x))) {
      cat(sprintf(
        "  %d  %-14s  %s (%d min)\n",
        x$order[index],
        paste0("[", x$level[index], "]"),
        x$title[index],
        x$minutes[index]
      ))
      cat(sprintf("     %s\n", x$id[index]))
    }
  }
  invisible(x)
}

#' Compute a reduced density matrix from a pure state
#'
#' The partial trace is evaluated directly from the statevector without
#' constructing the full-system density matrix. The first qubit supplied in
#' `qubits` is the most-significant qubit in the returned local basis, matching
#' qvivid's custom-unitary convention.
#'
#' Allocation is checked against option `qvivid.memory_limit_gib`, which
#' defaults to 2 GiB. The estimate includes state-reordering workspace and the
#' returned matrix. Raise the option only after confirming that sufficient
#' memory is available, or set it to `Inf` to explicitly disable the guard.
#'
#' @param x A normalized complex statevector or `qv_result`.
#' @param qubits One or more distinct one-based qubit indices to retain.
#' @return A plain complex matrix with ket-labelled rows and columns. Its trace
#'   is one; row and column order follows the supplied `qubits`.
#' @examples
#' bell <- example_circuit("bell") |>
#'   simulate_quantum(backend = "reference")
#' reduced_density_matrix(bell, qubits = 1)
#' @export
reduced_density_matrix <- function(x, qubits) {
  state <- .qv_learning_state(x)
  n_qubits <- .qv_state_nqubits(state)
  qubits <- .qv_validate_qubits(qubits, n_qubits, argument = "qubits")
  local_dimension <- 2^as.double(length(qubits))
  estimated_bytes <- length(state) * 16 + local_dimension^2 * 32
  .qv_learning_memory_guard(
    estimated_bytes,
    sprintf(
      "Computing the reduced density matrix for %d qubit%s",
      length(qubits),
      if (length(qubits) == 1L) "" else "s"
    )
  )

  state_array <- array(state, dim = rep.int(2L, n_qubits))
  environment <- setdiff(seq_len(n_qubits), qubits)
  permutation <- c(rev(qubits), environment)
  reordered <- if (identical(permutation, seq_len(n_qubits))) {
    state_array
  } else {
    aperm(state_array, permutation)
  }
  amplitudes <- matrix(
    as.complex(reordered),
    nrow = local_dimension,
    ncol = length(state) / local_dimension
  )
  density <- amplitudes %*% Conj(t(amplitudes))
  basis <- .qv_basis_labels(length(qubits))
  labels <- .qv_ket(basis)
  dimnames(density) <- list(output = labels, input = labels)
  density
}

#' Calculate bipartite entanglement entropy
#'
#' Calculates the von Neumann entropy of the subsystem retained by `qubits`.
#' Because qvivid statevectors represent pure global states, this is the
#' entanglement entropy across the selected-subsystem partition.
#'
#' For a pure global state, complementary subsystems have the same nonzero
#' Schmidt spectrum. The function therefore computes the reduced state for the
#' smaller side of the partition and returns zero directly when all qubits are
#' selected.
#'
#' @param x A normalized complex statevector or `qv_result`.
#' @param qubits One or more distinct one-based qubit indices retained in the
#'   reduced state.
#' @param base Logarithm base greater than one. The default `2` reports
#'   entropy in bits.
#' @param tolerance A finite number in `[0, 1)` used to decide whether a
#'   negative reduced-density eigenvalue is floating-point round-off. Positive
#'   eigenvalues are retained when calculating entropy.
#' @return One non-negative numeric entropy value.
#' @examples
#' bell <- example_circuit("bell") |>
#'   simulate_quantum(backend = "reference")
#' entanglement_entropy(bell, qubits = 1)
#' @export
entanglement_entropy <- function(x, qubits, base = 2, tolerance = 1e-12) {
  if (!is.numeric(base) || length(base) != 1L || !is.finite(base) || base <= 1) {
    .qv_abort("`base` must be one finite number greater than 1.")
  }
  if (!is.numeric(tolerance) || length(tolerance) != 1L ||
      !is.finite(tolerance) || tolerance < 0 || tolerance >= 1) {
    .qv_abort("`tolerance` must be one finite number in [0, 1).")
  }

  state <- .qv_learning_state(x)
  n_qubits <- .qv_state_nqubits(state)
  qubits <- .qv_validate_qubits(qubits, n_qubits, argument = "qubits")
  if (length(qubits) == n_qubits) {
    return(0)
  }

  complement <- setdiff(seq_len(n_qubits), qubits)
  retained <- if (length(complement) < length(qubits)) complement else qubits
  density <- reduced_density_matrix(state, qubits = retained)
  hermitian <- (density + Conj(t(density))) / 2
  values <- Re(eigen(hermitian, symmetric = TRUE, only.values = TRUE)$values)
  if (any(values < -tolerance)) {
    .qv_abort("Reduced density matrix has a negative eigenvalue beyond numerical tolerance.")
  }
  values[values < 0] <- 0
  total <- sum(values)
  if (!is.finite(total) || total <= 0) {
    .qv_abort("Reduced density eigenvalues do not form a valid probability distribution.")
  }
  values <- values / total
  positive <- values > 0
  if (sum(positive) <= 1L) {
    return(0)
  }
  entropy <- -sum(values[positive] * log(values[positive])) / log(base)
  as.numeric(entropy)
}
