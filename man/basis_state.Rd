\name{basis_state}
\alias{basis_state}
\title{Construct a Computational Basis State}
\usage{
basis_state(label)
}
\arguments{
\item{label}{One non-empty binary character value, such as \code{"0"},
\code{"101"}, or \code{"0001"}. Do not include ket punctuation.}
}
\value{
A normalized plain complex vector of length \code{2^nchar(label)}.
}
\description{
Turns a displayed binary basis label into the corresponding dense qvivid
statevector. The label is written from the highest-numbered qubit to qubit 1,
matching \code{state_data()} and qvivid plots.
}
\details{
Allocation is checked against option \code{qvivid.memory_limit_gib}, which
defaults to 2 GiB. Raise the option only after confirming that sufficient
memory is available, or set it to \code{Inf} to explicitly disable the guard.
}
\examples{
basis_state("0")
state_data(basis_state("101"), include_zero = FALSE)
}
