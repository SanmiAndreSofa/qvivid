\name{quantum_lessons}
\alias{quantum_lessons}
\alias{print.qv_lesson_catalog}
\title{Discover the qvivid Quantum-Computing Curriculum}
\usage{
quantum_lessons(id = NULL, level = NULL, open = FALSE)

\method{print}{qv_lesson_catalog}(x, ...)
}
\arguments{
\item{id}{Optional lesson ID or vector of lesson IDs.}
\item{level}{Optional level or vector of levels: \code{"start"},
\code{"novice"}, \code{"foundation"}, \code{"intermediate"},
\code{"advanced"}, or \code{"expert"}.}
\item{open}{Open the selected installed vignette. This requires exactly one
selected lesson and is \code{FALSE} by default.}
\item{x}{A \code{qv_lesson_catalog}.}
\item{...}{Unused additional arguments.}
}
\value{
A \code{qv_lesson_catalog} data frame with stable columns \code{id},
\code{order}, \code{level}, \code{title}, \code{minutes},
\code{prerequisites}, \code{topics}, and \code{vignette}. The print method
returns \code{x} invisibly.
}
\description{
Returns the complete novice-to-expert pure-state simulation lesson map or a
deterministic subset. It never opens a browser unless \code{open = TRUE} is
explicitly requested.
}
\examples{
quantum_lessons()
quantum_lessons(level = "novice")
quantum_lessons(id = "quantum-04-entanglement")
}
