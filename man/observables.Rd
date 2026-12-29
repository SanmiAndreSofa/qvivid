\name{pauli_stats}
\alias{pauli_stats}
\alias{marginal_probabilities}
\alias{measurement_data}
\alias{plot_counts}
\title{Inspect Pauli Observables and Measurement Distributions}
\description{
Compute exact observables and probabilities from a pure state. Compare
classical outcomes with sampled counts from the same simulation.
}
\usage{
pauli_stats(x, strings, qubits = NULL)

marginal_probabilities(x, qubits)

measurement_data(result)

plot_counts(
  result, top = NULL,
  theme = c("nature", "npj", "colorblind", "dark", "light", "mono"),
  main = NULL, subtitle = NULL
)
}
\arguments{
  \item{x}{A normalized numeric or complex statevector or a \code{qv_result}.}
  \item{strings}{Character vector of Pauli words, one uppercase letter
  \code{I}, \code{X}, \code{Y} or \code{Z} per selected qubit.}
  \item{qubits}{Distinct one-based qubits ordered from left to right in each
  word or basis label. The default for Pauli words is the entire register,
  highest numbered qubit first.}
  \item{result}{A \code{qv_result}. Plotting counts requires shots.}
  \item{top}{How many individual outcomes to show. The default is eight,
  ranked by exact probability. All remaining outcomes form one additional row.}
  \item{theme}{A qvivid visual preset.}
  \item{main, subtitle}{Optional plot title and subtitle.}
}
\details{
Each Pauli operator squares to the identity, so its variance is one minus
the square of its expectation. The calculation uses bit permutations and
signs without allocating a full operator. The first letter acts on the first
requested qubit. For example, \code{"XI"} on \code{c(1, 3)} applies X to
qubit 1. The default two-qubit order is \code{c(2, 1)}.

Marginals sum out qubits outside the selection. Measurement probabilities
also account for classical wiring, including unused bits, which remain zero.
The highest numbered classical bit is at the left. The plot shows exact
probability as a bar, sample proportion as a ring, and the number of
observations at the right. Long bit strings may be shown as decimal indices.
}
\value{
\code{pauli_stats()} returns a data frame with \code{pauli},
\code{expectation} and \code{variance}, in input order.
\code{marginal_probabilities()} returns \code{basis} and \code{probability}
for all assignments, including zeros.
\code{measurement_data()} returns \code{basis}, \code{exact}, \code{count}
and \code{sampled} for outcomes with positive exact probability, in ascending
classical order. The last two columns are missing when no shots were requested.
\code{plot_counts()} invisibly returns the displayed rows with the same
columns. The optional \code{Other} row sums all omitted probabilities and counts.
}
\seealso{\code{\link{simulate_quantum}}, \code{\link{save_quantum_plot}}}
\examples{
bell <- quantum_circuit(2) |> gate_h(1) |> gate_cx(1, 2)
result <- bell |> measure_all() |> simulate_quantum(shots = 256, seed = 1)
pauli_stats(result, c("XX", "YY", "ZZ"))
marginal_probabilities(result, 1)
measurement_data(result)
plot_counts(result)
}
