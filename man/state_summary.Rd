\name{state_summary}
\alias{state_summary}
\alias{print.qv_state_summary}
\title{Summarize and Explain a Quantum State}
\usage{
state_summary(x, top = 8L, qubits = integer(), tolerance = 1e-12)

\method{print}{qv_state_summary}(x, ...)
}
\arguments{
\item{x}{A normalized complex statevector, a \code{qv_result}, or, for the
print method, a \code{qv_state_summary}.}
\item{top}{Maximum number of populated basis states retained, ordered by
decreasing probability with statevector index as a deterministic tie breaker.}
\item{qubits}{Optional one-based qubit indices for reduced Bloch summaries.
The default avoids additional full-state scans.}
\item{tolerance}{A non-negative probability threshold used to identify
populated amplitudes.}
\item{...}{Unused additional arguments.}
}
\value{
A \code{qv_state_summary} list with stable fields \code{n_qubits},
\code{dimension}, \code{norm}, \code{support_size}, \code{states},
\code{qubits}, \code{tolerance}, \code{truncated}, and
\code{schema_version}. \code{states} has the stable \code{state_data()}
columns \code{index}, \code{basis}, \code{real}, \code{imaginary},
\code{magnitude}, \code{probability}, and \code{phase}. \code{qubits} has
columns \code{qubit}, \code{x}, \code{y}, \code{z}, \code{radius}, and
\code{purity}. The print method returns \code{x} invisibly.
}
\description{
Produces a compact machine-readable state summary and a learner-friendly
printed account of populated basis states and requested reduced qubits.
Probabilities and Bloch quantities use the same data contracts as qvivid's
plots.
}
\examples{
bell <- example_circuit("bell") |>
  simulate_quantum(backend = "reference")
state_summary(bell, qubits = 1:2)
}
