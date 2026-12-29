\name{composition}
\alias{composition}
\alias{compose_circuit}
\alias{inverse_circuit}
\alias{gate_controlled}
\alias{gate_ccx}
\title{Reuse, Reverse and Control Unitary Operations}
\description{
Append a circuit on an ordered set of wires, construct its inverse, or
add a controlled one-qubit gate or a Toffoli gate.
}
\usage{
compose_circuit(circuit, other, qubits = NULL)

inverse_circuit(circuit)

gate_controlled(circuit, matrix, control, target, label = "CU")

gate_ccx(circuit, control1, control2, target)
}
\arguments{
  \item{circuit}{A \code{qv_circuit} without measurements.}
  \item{other}{A second \code{qv_circuit} without measurements.}
  \item{qubits}{A vector of distinct one-based destination qubit indices,
    one for every wire of \code{other}, including unused wires. By default
    source qubit \eqn{i} maps to destination qubit \eqn{i}.}
  \item{matrix}{A numeric or complex 2 by 2 unitary matrix.}
  \item{control, control1, control2, target}{Distinct one-based qubit indices.}
  \item{label}{A short non-empty character label for the controlled gate.}
}
\details{
\code{compose_circuit()} appends the operations of \code{other} in their
original order. For example, \code{qubits = c(3, 1)} maps the first wire to
qubit 3 and the second to qubit 1. Classical bits are unchanged.

\code{inverse_circuit()} reverses the operations and replaces each gate
matrix by its conjugate transpose. Rotation angles change sign. Apply
terminal measurements after composing and inverting circuits.

\code{gate_controlled()} applies \code{matrix} to the target only when the
control is one. The controlled operation is a single two-qubit gate in the
local order \code{c(control, target)}. The full phase of the supplied matrix
is retained.

\code{gate_ccx()} flips the target exactly when both controls are one.
It uses five two-qubit operations and no extra qubits. In diagrams and
recorded trajectories these operations appear individually. \code{CV}
denotes a controlled square root of X and \code{CV^-1} its inverse.
}
\value{
A new \code{qv_circuit} with the name and register sizes of \code{circuit}.
The input circuits are unchanged.
}
\seealso{\code{\link{quantum_circuit}}, \code{\link{gate_unitary}},
\code{\link{simulate_quantum}}}
\examples{
pair <- quantum_circuit(2) |> gate_h(1) |> gate_cx(1, 2)
prepared <- quantum_circuit(3) |> compose_circuit(pair, c(3, 1))
restored <- prepared |> compose_circuit(inverse_circuit(pair), c(3, 1))
state_data(simulate_quantum(restored), include_zero = FALSE)

phase <- diag(c(1, 1i))
prepared |> gate_controlled(phase, 3, 1, label = "CS") |> gate_ccx(1, 3, 2)
}
