\name{example_circuit}
\alias{example_circuit}
\title{Build a Canonical Teaching Circuit}
\usage{
example_circuit(
  name = c("hadamard", "bell", "ghz", "phase-kickback", "grover-two")
)
}
\arguments{
\item{name}{One canonical example name: \code{"hadamard"}, \code{"bell"},
\code{"ghz"}, \code{"phase-kickback"}, or \code{"grover-two"}.}
}
\value{
An ordinary \code{qv_circuit}. Simulation is always explicit through
\code{simulate_quantum()}.
}
\description{
Builds a small, deterministic circuit used throughout the installed course.
The circuit contains only unitary operations, so it can be inspected, recorded,
or extended with terminal measurement.
}
\examples{
example_circuit("bell") |>
  simulate_quantum(backend = "reference")
}
