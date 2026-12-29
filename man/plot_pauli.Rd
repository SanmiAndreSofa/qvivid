\name{plot_pauli}
\alias{trajectory_pauli}
\alias{plot_pauli}
\title{Follow Pauli Expectations Through a Recorded Circuit}
\description{
Compute exact Pauli expectations and variances from the initial state and
every recorded state. Display the expectations as a heatmap.
}
\usage{
trajectory_pauli(result, strings, qubits = NULL)

plot_pauli(
  result,
  strings,
  qubits = NULL,
  theme = c("nature", "npj", "colorblind", "dark", "light", "mono"),
  main = NULL,
  subtitle = NULL
)
}
\arguments{
  \item{result}{A \code{qv_result} from \code{simulate_quantum()} with
  \code{record = TRUE}.}
  \item{strings}{A character vector of Pauli strings, in display order.
  Each string has one of \code{I}, \code{X}, \code{Y}, or \code{Z}
  per selected qubit.}
  \item{qubits}{One-based qubit indices in the order of the symbols in
  each string. The default uses all qubits, highest number first.}
  \item{theme}{A qvivid visual preset.}
  \item{main, subtitle}{Optional title and subtitle.}
}
\details{
Each tile is a single recorded expectation on a fixed scale from
\eqn{-1} to \eqn{+1}. Step zero is the initial state. Subsequent columns
appear in circuit order, without interpolation. A terminal measurement
records the same state because sampling does not collapse the statevector.
The chart rounds values to two decimal places where space permits and
may omit some axis labels for a dense grid. The returned data keep all
steps and all requested strings at full precision.
}
\value{
A data frame with columns \code{step}, \code{label}, \code{pauli},
\code{expectation}, and \code{variance}, ordered by step and then by
the input strings, including duplicates. The plot returns the data
invisibly and draws using base graphics.
}
\examples{
result <- quantum_circuit(2) |>
  gate_h(1) |>
  gate_cx(1, 2) |>
  simulate_quantum(record = TRUE)
trajectory_pauli(result, c("XX", "YY", "ZZ"))
plot_pauli(result, c("XX", "YY", "ZZ", "ZI", "IZ"))
}
\seealso{\code{\link{pauli_stats}}, \code{\link{plot_execution}}}
