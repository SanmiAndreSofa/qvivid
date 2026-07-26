# qvivid course labs

This directory contains an offline practice companion for the eight numbered
lessons returned by `quantum_lessons()`. The lab file is a runnable scaffold;
the solution file is a complete reference implementation with numerical
checks.

The course uses small exact statevectors. Every executed example has at most
three qubits, every sampling example has an explicit seed, and nothing needs
an internet connection. The files do not create GIFs, open browsers, or write
outside R's temporary directory.

## Course map

| Lab | Lesson | Main ideas |
|---:|---|---|
| 1 | Your first qubit | Basis states, amplitudes, normalization, and superposition |
| 2 | Gates and circuits | Unitary matrices, circuit composition, and reversibility |
| 3 | Phase and the Bloch sphere | Relative phase, rotations, and geometric interpretation |
| 4 | Entanglement and reduced states | Bell states, partial traces, purity, and entropy |
| 5 | Measurement and uncertainty | Born probabilities, finite shots, seeds, and bit mapping |
| 6 | Quantum algorithms | Phase kickback and a two-qubit Grover search |
| 7 | Inside the simulator | Statevector ordering, trajectories, backends, and validation |
| 8 | Expert capstones | Parameter sweeps, numerical checks, and reproducible experiments |

Open the course landing page or one selected installed lesson with:

```r
qvivid::quantum_lessons("quantum-course", open = TRUE)
qvivid::quantum_lessons("quantum-01-first-qubit", open = TRUE)
```

## Run the labs

After installing qvivid, locate the files without relying on a working
directory:

```r
tutorial_dir <- system.file("tutorials", package = "qvivid")
lab_file <- file.path(tutorial_dir, "qvivid-course-labs.R")
solution_file <- file.path(tutorial_dir, "qvivid-course-solutions.R")

c(lab = lab_file, solutions = solution_file)
stopifnot(file.exists(lab_file), file.exists(solution_file))
```

The scaffold is deliberately safe to source from beginning to end. Each TODO
starts from a valid value, so a learner can run the complete file before
changing one experiment at a time.

```r
source(lab_file)
```

Pause here and attempt the TODO prompts before loading the solution. The
solution file runs independent `stopifnot()` checks and stops immediately if a
mathematical invariant is not met.

```r
solution_env <- new.env(parent = globalenv())
sys.source(
  solution_file,
  envir = solution_env
)
```

To edit rather than source the installed copy, copy the lab into a project
directory you control and work on that copy:

```r
file.copy(
  lab_file,
  file.path(getwd(), "qvivid-course-labs.R"),
  overwrite = FALSE
)
```

## Scope

qvivid currently performs exact **pure-state** simulation. Measurement is
terminal: shots are sampled from the final state. The package does not yet
simulate noise, connect to quantum hardware, collapse a state in the middle of
a circuit, or perform classical feed-forward. The advanced labs teach how to
reason rigorously within that boundary and identify where a density-matrix or
hardware backend would be required.
