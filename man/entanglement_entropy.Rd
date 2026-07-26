\name{entanglement_entropy}
\alias{entanglement_entropy}
\title{Calculate Bipartite Entanglement Entropy}
\usage{
entanglement_entropy(x, qubits, base = 2, tolerance = 1e-12)
}
\arguments{
\item{x}{A normalized complex statevector or \code{qv_result}.}
\item{qubits}{One or more distinct one-based qubit indices retained in the
reduced state.}
\item{base}{Logarithm base greater than one. The default reports entropy in
bits.}
\item{tolerance}{A finite number in \code{[0, 1)} used to decide whether a
negative reduced-density eigenvalue is floating-point round-off. Positive
eigenvalues are retained when calculating entropy.}
}
\value{
One non-negative numeric entropy value.
}
\description{
Calculates the von Neumann entropy of the selected subsystem. Because qvivid
statevectors represent pure global states, this is the entanglement entropy
across the selected-subsystem partition.
}
\details{
For a pure global state, complementary subsystems have the same nonzero
Schmidt spectrum. The function therefore computes the reduced state for the
smaller side of the partition and returns zero directly when all qubits are
selected.
}
\examples{
bell <- example_circuit("bell") |>
  simulate_quantum(backend = "reference")
entanglement_entropy(bell, qubits = 1)
}
