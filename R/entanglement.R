.qv_pure_state_input <- function(x) {
  if (inherits(x, "qv_result")) x <- x$state
  if (!is.null(dim(x))) {
    .qv_abort("Expected a statevector or a `qv_result`.")
  }
  x
}

.qv_subsystem <- function(x, qubits, memory_limit_gib, entropy) {
  state <- .qv_pure_state_input(x)
  n <- .qv_validate_n_qubits(.qv_state_nqubits(state))
  qubits <- .qv_validate_qubits(qubits, n)
  if (!is.numeric(memory_limit_gib) || length(memory_limit_gib) != 1L ||
      is.na(memory_limit_gib) || memory_limit_gib <= 0) {
    .qv_abort("`memory_limit_gib` must be one positive number or `Inf`.")
  }

  # The two sides of a pure-state bipartition share the same nonzero
  # spectrum. For entropy we can always form the smaller reduced matrix.
  if (entropy && length(qubits) > n / 2) {
    qubits <- setdiff(seq_len(n), qubits)
  }
  size <- 2^length(qubits)
  # Check before converting, validating the norm, or permuting the state.
  # Include state-sized work buffers and the Hermitian eigensolver workspace.
  estimated <- 16 * (5 * 2^n + (if (entropy) 5 else 1) * size^2)
  if (estimated > memory_limit_gib * 1024^3) {
    .qv_abort(
      paste0("Subsystem calculation is estimated to require %s, ",
             "above `memory_limit_gib = %s`."),
      .qv_format_memory(estimated),
      format(memory_limit_gib, trim = TRUE)
    )
  }
  state <- .qv_validate_state(state, n)
  if (!length(qubits)) return(0)

  # R varies the first array dimension fastest. Put the last requested
  # qubit there so the first requested qubit is the leading basis bit.
  axes <- seq_len(n)
  permutation <- c(rev(qubits), setdiff(axes, qubits))
  if (!identical(permutation, axes)) {
    dim(state) <- rep.int(2L, n)
    state <- aperm(state, permutation)
  }
  dim(state) <- c(size, 2^(n - length(qubits)))
  # Columns correspond to orthogonal states of the discarded qubits.
  density <- state %*% Conj(t(state))
  if (!entropy) return(density)

  spectrum <- eigen(density, symmetric = TRUE, only.values = TRUE)$values
  # A rank-deficient density matrix may have numerical zeros of either sign.
  spectrum <- spectrum[spectrum > .Machine$double.eps * size]
  spectrum <- spectrum / sum(spectrum)
  -sum(spectrum * log2(spectrum))
}

#' Compare pure states and inspect entanglement
#'
#' The first entry in `qubits` is the most significant bit of the returned
#' matrix's basis. For example, `c(3, 1)` orders rows and columns as
#' `|q3 q1>` from `00` through `11`. The reduction contracts the amplitudes
#' over omitted qubits directly. Keeping all qubits produces the full density
#' matrix, which has `4^n` entries for an n-qubit state.
#'
#' Entanglement entropy uses the smaller side of the bipartition. Selecting
#' the whole register gives zero for every pure state. Fidelity is the squared
#' magnitude of the inner product and is invariant under global phase.
#'
#' @param x,y Normalized numeric or complex statevectors, or `qv_result`
#'   objects. The two states compared for fidelity must have equal length.
#' @param qubits One or more distinct one-based indices to retain.
#' @param memory_limit_gib Maximum estimated calculation memory in GiB.
#'   Defaults to option `qvivid.memory_limit_gib`, or 2 if unset. Use `Inf` to
#'   disable the guard only when enough memory is available.
#' @return `state_fidelity()` returns a number from zero to one.
#'   `reduced_density()` returns a complex square matrix of dimension
#'   `2^length(qubits)`. `entanglement_entropy()` returns the von Neumann
#'   entropy in bits across the selected qubits and their complement.
#' @examples
#' bell <- quantum_circuit(2) |> gate_h(1) |> gate_cx(1, 2) |> simulate_quantum()
#' state_fidelity(bell, 1i * bell$state)
#' reduced_density(bell, 1)
#' entanglement_entropy(bell, 1)
#' @name entanglement
NULL

#' @rdname entanglement
#' @export
state_fidelity <- function(x, y) {
  x <- .qv_pure_state_input(x)
  y <- .qv_pure_state_input(y)
  if (length(x) != length(y)) {
    .qv_abort("Fidelity requires states of equal length.")
  }
  n <- .qv_validate_n_qubits(.qv_state_nqubits(x))
  x <- .qv_validate_state(x, n)
  y <- .qv_validate_state(y, n)
  min(1, Mod(sum(Conj(x) * y))^2)
}

#' @rdname entanglement
#' @export
reduced_density <- function(
    x, qubits, memory_limit_gib = getOption("qvivid.memory_limit_gib", 2)) {
  .qv_subsystem(x, qubits, memory_limit_gib, entropy = FALSE)
}

#' @rdname entanglement
#' @export
entanglement_entropy <- function(
    x, qubits, memory_limit_gib = getOption("qvivid.memory_limit_gib", 2)) {
  .qv_subsystem(x, qubits, memory_limit_gib, entropy = TRUE)
}
