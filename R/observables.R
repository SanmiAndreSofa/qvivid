# Each Pauli word permutes amplitudes by an XOR mask, with the phase
# i^number_of_Y times the sign from the original Y/Z bits.
.qv_pauli_reference <- function(state, flip, sign, quarter_turns) {
  total <- 0
  for (first in seq.int(0L, length(state) - 1L, by = 65536L)) {
    i <- seq.int(first, min(first + 65535L, length(state) - 1L))
    parity <- bitwAnd(i, sign)
    for (shift in c(16L, 8L, 4L, 2L, 1L)) {
      parity <- bitwXor(parity, bitwShiftR(parity, shift))
    }
    phase <- (1i)^quarter_turns * (1L - 2L * bitwAnd(parity, 1L))
    total <- total + sum(Re(Conj(state[bitwXor(i, flip) + 1L]) * phase * state[i + 1L]))
  }
  total
}

#' Exact means and variances of Pauli strings
#' @export
pauli_stats <- function(x, strings, qubits = NULL) {
  state <- .qv_pure_state_input(x)
  n <- .qv_validate_n_qubits(.qv_state_nqubits(state))
  state <- .qv_validate_state(state, n)
  if (is.null(qubits)) qubits <- rev(seq_len(n))
  qubits <- .qv_validate_qubits(qubits, n)
  if (!is.character(strings) || !length(strings) || !is.null(dim(strings)) ||
      anyNA(strings) || any(nchar(strings) != length(qubits)) ||
      any(grepl("[^IXYZ]", strings))) {
    .qv_abort("Each Pauli string must contain one I, X, Y or Z per selected qubit.")
  }
  words <- unique(strings)
  bits <- bitwShiftL(1L, qubits - 1L)
  masks <- vapply(strsplit(words, "", fixed = TRUE), function(word) {
    c(sum(bits[word %in% c("X", "Y")]), sum(bits[word %in% c("Y", "Z")]),
      sum(word == "Y") %% 4L)
  }, integer(3L))
  values <- if (is.loaded("qv_pauli", PACKAGE = "qvivid")) {
    .Call("qv_pauli", state, masks, PACKAGE = "qvivid")
  } else {
    vapply(seq_along(words), function(j) {
      .qv_pauli_reference(state, masks[1L, j], masks[2L, j], masks[3L, j])
    }, numeric(1))
  }
  expectation <- pmin(1, pmax(-1, values[match(strings, words)]))
  data.frame(pauli = unname(strings), expectation = expectation,
             variance = 1 - expectation^2, stringsAsFactors = FALSE)
}

# Put the requested MSB first in the output bit strings. R's first array
# axis varies fastest, so the corresponding axis order is reversed.
.qv_marginal <- function(probability, qubits) {
  n <- as.integer(log2(length(probability)))
  rest <- setdiff(seq_len(n), qubits)
  if (identical(qubits, rev(seq_len(n)))) return(probability)
  # Sum out one axis at a time, avoiding a 2^n by n index matrix.
  for (q in rev(rest)) {
    dim(probability) <- c(2^(q - 1L), 2L, length(probability) / 2^q)
    probability <- probability[, 1L, ] + probability[, 2L, ]
  }
  dim(probability) <- rep(2L, length(qubits))
  as.vector(aperm(probability, match(rev(qubits), sort(qubits))))
}

#' Exact basis probabilities of a selection of qubits
#' @export
marginal_probabilities <- function(x, qubits) {
  state <- .qv_pure_state_input(x)
  n <- .qv_validate_n_qubits(.qv_state_nqubits(state))
  qubits <- .qv_validate_qubits(qubits, n)
  probability <- if (inherits(x, "qv_result")) x$probabilities else {
    Mod(.qv_validate_state(state, n))^2
  }
  values <- .qv_marginal(probability, qubits)
  data.frame(basis = .qv_basis_labels(length(qubits)), probability = values)
}

#' Compare the exact distribution of classical bits with terminal samples
#' @export
measurement_data <- function(result) {
  .qv_measured(result, top = NULL)
}

.qv_measured <- function(result, top) {
  if (!inherits(result, "qv_result")) .qv_abort("Expected a simulation result.")
  mapping <- .qv_measurement_map(result$circuit)
  # Sort the measured wires by their classical destinations. Unused bits
  # are always zero and do not contribute to the marginal dimension.
  ordered <- mapping[order(mapping$clbit), , drop = FALSE]
  exact <- .qv_marginal(result$probabilities, rev(ordered$qubit))
  truncate <- !is.null(top) && sum(exact > 0) > top
  nonzero <- if (truncate) .qv_top_indices(exact, top) else which(exact > 0)
  keys <- .qv_pack_bits(nonzero - 1L, seq_len(nrow(ordered)), ordered$clbit)
  basis <- .qv_basis_labels(result$circuit$n_clbits, keys)
  if (is.null(result$shots)) {
    counts <- rep(NA_integer_, length(keys))
    sampled <- rep(NA_real_, length(keys))
  } else {
    counts <- result$counts$count[match(basis, result$counts$basis)]
    counts[is.na(counts)] <- 0L
    sampled <- counts / result$shots
  }
  data <- data.frame(basis = basis, exact = exact[nonzero], count = counts, sampled = sampled)
  if (!is.null(top)) {
    data <- data[order(data$exact, decreasing = TRUE), , drop = FALSE]
    if (truncate) {
      other <- if (is.null(result$shots)) NA_integer_ else result$shots - sum(counts)
      data <- rbind(data, data.frame(
        basis = "Other", exact = sum(exact[-nonzero]), count = other,
        sampled = if (is.na(other)) NA_real_ else other / result$shots
      ))
    }
    rownames(data) <- NULL
  }
  data
}
