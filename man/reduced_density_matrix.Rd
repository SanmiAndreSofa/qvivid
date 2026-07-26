\name{reduced_density_matrix}
\alias{reduced_density_matrix}
\title{Compute a Reduced Density Matrix from a Pure State}
\usage{
reduced_density_matrix(x, qubits)
}
\arguments{
\item{x}{A normalized complex statevector or \code{qv_result}.}
\item{qubits}{One or more distinct one-based qubit indices to retain.}
}
\value{
A plain complex matrix with ket-labelled rows and columns and trace one. Row
and column order follows the supplied \code{qubits}.
}
\description{
Evaluates a partial trace directly from a pure statevector without constructing
the full-system density matrix. The first qubit supplied is the most-significant
qubit in the returned local basis, matching qvivid's custom-unitary convention.
}
\details{
Allocation is checked against option \code{qvivid.memory_limit_gib}, which
defaults to 2 GiB. The estimate includes state-reordering workspace and the
returned matrix. Raise the option only after confirming that sufficient memory
is available, or set it to \code{Inf} to explicitly disable the guard.
}
\examples{
bell <- example_circuit("bell") |>
  simulate_quantum(backend = "reference")
reduced_density_matrix(bell, qubits = 1)
}
