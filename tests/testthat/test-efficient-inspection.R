# Independent oracle for the original per-shot classical-bit matrix.
legacy_shots <- function(probabilities, from, to, width, shots, seed) {
  set.seed(seed)
  draws <- sample.int(length(probabilities), shots, replace = TRUE,
                      prob = probabilities) - 1L
  bits <- matrix(0L, nrow = shots, ncol = width)
  for (i in seq_along(from)) {
    bits[, to[i]] <- (draws %/% 2^(from[i] - 1L)) %% 2L
  }
  labels <- apply(bits[, width:1L, drop = FALSE], 1L, paste0, collapse = "")
  observed <- sort(table(labels), decreasing = TRUE)
  data.frame(
    basis = names(observed), count = as.integer(observed),
    probability = as.integer(observed) / shots,
    row.names = NULL, stringsAsFactors = FALSE
  )
}

test_that("packed counts follow the original RNG stream, mapping and tie order", {
  state <- as.complex(seq_len(256L))
  state <- state / sqrt(sum(Mod(state)^2))
  check <- function(circuit, from, to, shots) {
    result <- simulate_quantum(circuit, initial_state = state, shots = shots, seed = 81L)
    after <- runif(3L)
    expected <- legacy_shots(result$probabilities, from, to, circuit$n_clbits, shots, 81L)
    expect_identical(result$counts, expected)
    expect_identical(after, runif(3L))
    result$counts
  }
  tied <- check(quantum_circuit(8), 1:8, 1:8, 32L)
  expect_gt(anyDuplicated(tied$count), 0L)
  check(quantum_circuit(8, 3), 1:3, 1:3, 375L)
  check(quantum_circuit(8, 1), 1L, 1L, 1L)
  from <- c(8L, 3L, 1L, 6L)
  to <- c(9L, 30L, 1L, 17L)
  wide <- quantum_circuit(8, 30) |> measure(from, to)
  counts <- check(wide, from, to, 1024L)
  expect_true(all(nchar(counts$basis) == 30L))
  expect_true(any(startsWith(counts$basis, "1")))
  expect_lte(nrow(counts), 16L)
})

test_that("byte-based labels retain leading zeros and boundaries up to bit 30", {
  for (width in c(1L, 7:9, 15:17, 23:25, 30L)) {
    max_index <- 2^width - 1
    powers <- 2^(0:(width - 1L))
    ids <- as.integer(c(max_index, 0, powers, powers - 1, max_index))
    expected <- vapply(ids, function(index) {
      paste0(as.integer(intToBits(index))[width:1L], collapse = "")
    }, character(1L))
    expect_identical(.qv_basis_labels(width, ids), expected)
  }
  expect_identical(.qv_basis_labels(30L, integer()), character())
})

test_that("partial ranking keeps stable ties, including ties above the cutoff", {
  weights <- c(3, 1, 7, 3, 12, 0, 7, 3, 1, 0, 3, 7, 12, 3, 0, 3)
  expected <- order(-weights, seq_along(weights))
  for (top in seq_along(weights)) {
    expect_identical(.qv_top_indices(weights, top), expected[seq_len(top)])
  }
  state <- as.complex(sqrt(weights / sum(weights)))
  # Seven selected states include only two of six tied at the threshold.
  view <- .qv_plot_data(state, top = 7L)
  expect_identical(view$index, sort(expected[1:7]) - 1L)
  expect_equal(sum(view$probability), sum(weights[expected[1:7]]) / sum(weights))
  result <- simulate_quantum(quantum_circuit(4), initial_state = state)
  expect_equal(view, .qv_plot_data(result, top = 7L))
})

test_that("printing shows at most eight populated exact states and the shot summary", {
  uniform <- simulate_quantum(quantum_circuit(4), initial_state = rep(0.25, 16),
                              shots = 53L, seed = 29L)
  output <- capture.output(returned <- print(uniform))
  expect_identical(returned, uniform)
  first_eight <- c("0000", "0001", "0010", "0011", "0100", "0101", "0110", "0111")
  expect_identical(grep("    |", output, fixed = TRUE, value = TRUE),
                   sprintf("    |%s>  %.6f", first_eight, 1 / 16))
  expect_true(any(grepl("8 more populated states", output, fixed = TRUE)))
  expect_true(any(grepl("53 shots | seed 29", output, fixed = TRUE)))
  displayed <- head(uniform$counts, 8L)
  expect_identical(tail(output, nrow(displayed)),
                   sprintf("    %s  %d", displayed$basis, displayed$count))

  sparse <- simulate_quantum(quantum_circuit(10) |> gate_x(10))
  output <- capture.output(print(sparse))
  expect_identical(grep("    |", output, fixed = TRUE, value = TRUE),
                   sprintf("    |1000000000>  %.6f", 1))
  expect_false(any(grepl("more populated states|shots", output)))
  expect_identical(state_data(sparse, include_zero = FALSE)$index, 512L)
})
