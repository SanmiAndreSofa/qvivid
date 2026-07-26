\name{gate_matrix}
\alias{gate_matrix}
\title{Inspect a Standard Quantum Gate Matrix}
\usage{
gate_matrix(name, theta = NULL)
}
\arguments{
\item{name}{One of \code{"H"}, \code{"X"}, \code{"Y"}, \code{"Z"},
\code{"S"}, \code{"T"}, \code{"RX"}, \code{"RY"}, \code{"RZ"},
\code{"CX"}, \code{"CZ"}, or \code{"SWAP"}. Matching is case-insensitive.}
\item{theta}{A finite rotation angle in radians. Required for RX, RY, and RZ;
must be \code{NULL} for fixed gates.}
}
\value{
A plain complex matrix with ket-labelled rows and columns.
}
\description{
Returns the exact local unitary used by qvivid's standard gate functions.
Two-qubit matrices use local basis order \code{|00>, |01>, |10>, |11>}; the
first circuit qubit is locally most significant, matching
\code{gate_unitary()}.
}
\examples{
gate_matrix("H")
gate_matrix("rz", theta = pi / 3)
}
