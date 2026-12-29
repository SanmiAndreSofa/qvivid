.qv_require_unitary <- function(circuit) {
  .qv_validate_circuit(circuit)
  if (.qv_has_measurement(circuit)) {
    .qv_abort("A circuit with a measurement cannot be composed or inverted.")
  }
}

#' Compose circuits and construct controlled operations
#'
#' @param circuit A circuit without measurements.
#' @param other A circuit without measurements to append.
#' @param qubits Destination indices for the qubits of `other`, in order.
#'   By default, source qubit i maps to destination qubit i.
#' @return A `qv_circuit` with the same register sizes and name as `circuit`.
#' @name composition
#' @export
compose_circuit <- function(circuit, other, qubits = NULL) {
  .qv_require_unitary(circuit)
  .qv_require_unitary(other)
  if (is.null(qubits)) qubits <- seq_len(other$n_qubits)
  if (length(qubits) != other$n_qubits || !is.null(dim(qubits))) {
    .qv_abort("`qubits` must be a vector with one destination per qubit in `other`.")
  }
  qubits <- .qv_validate_qubits(qubits, circuit$n_qubits)
  mapped <- lapply(other$operations, function(operation) {
    operation$qubits <- qubits[operation$qubits]
    operation
  })
  circuit$operations <- c(circuit$operations, mapped)
  circuit
}

.qv_adjoint_gate <- function(operation) {
  operation$matrix <- Conj(t(operation$matrix))
  if (operation$name %in% c("RX", "RY", "RZ")) {
    theta <- -operation$parameters$theta
    if (theta == 0) theta <- 0
    operation$parameters$theta <- theta
    axis <- tolower(substring(operation$name, 2L))
    operation$label <- sprintf("R%s(%.3g)", axis, theta)
  } else if (!is.null(operation$parameters$adjoint_of)) {
    original <- operation$parameters$adjoint_of
    operation$name <- original$name
    operation$label <- original$label
    operation$parameters <- original$parameters
  } else if (!operation$name %in% c("H", "X", "Y", "Z", "CX", "CZ", "SWAP")) {
    # Store the original name and label so even a user-supplied label ending
    # in "^-1" round-trips. Keep the controlled gate's wire semantics.
    operation$parameters <- list(adjoint_of = operation[c("name", "label", "parameters")])
    if (operation$name != "CU") operation$name <- "U"
    operation$label <- paste0("inv(", operation$label, ")")
  }
  operation
}

#' @rdname composition
#' @export
inverse_circuit <- function(circuit) {
  .qv_require_unitary(circuit)
  circuit$operations <- lapply(rev(circuit$operations), .qv_adjoint_gate)
  circuit
}

#' @rdname composition
#' @param matrix A numeric or complex 2 by 2 unitary matrix.
#' @param control,control1,control2,target Distinct one-based qubit indices.
#' @param label The label of the controlled operation.
#' @export
gate_controlled <- function(circuit, matrix, control, target, label = "CU") {
  wires <- .qv_control_wires(circuit, control, target)
  # The first local bit is the control, independently of global bit order.
  controlled <- diag(1 + 0i, 4L)
  controlled[3:4, 3:4] <- .qv_validate_matrix(matrix, 1L)
  .qv_add_gate(circuit, "CU", wires, controlled, label = label)
}

#' @rdname composition
#' @export
gate_ccx <- function(circuit, control1, control2, target) {
  .qv_control_wires(circuit, control1, control2, target)
  # V^2 = X. For control bits a and b, the net power on the target is
  # b - (a XOR b) + a = 2ab. The two CNOTs restore b.
  v <- matrix(c(1 + 1i, 1 - 1i, 1 - 1i, 1 + 1i), 2L) / 2
  circuit |>
    gate_controlled(v, control2, target, label = "CV") |>
    gate_cx(control1, control2) |>
    gate_controlled(Conj(t(v)), control2, target, label = "CV^-1") |>
    gate_cx(control1, control2) |>
    gate_controlled(v, control1, target, label = "CV")
}
