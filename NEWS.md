# qvivid 0.2.0

- Run unrecorded native circuits on one private state buffer. Specialize X,
  diagonal, CX, CZ and SWAP updates. Group sampled outcomes before turning
  them into bit strings and avoid formatting every amplitude for a summary.
- Add `compose_circuit()`, `inverse_circuit()`, `gate_controlled()` and
  `gate_ccx()` without changing the circuit or result schema.
- Compute exact Pauli expectations and variances, ordered marginal
  probabilities, pure-state fidelity, reduced states and entanglement entropy.
- Compare terminal shot frequencies to exact probabilities with
  `measurement_data()` and `plot_counts()`. Track Pauli correlations with
  `trajectory_pauli()` and `plot_pauli()`. Both views support figure export.
- Show hidden probability mass in truncated state views, mark measurement
  destinations, and improve small probability axes and monochrome phase cues.

# qvivid 0.1.3

## CRAN maintenance

- Replaced automatic `ragg` raster devices with base R PNG and TIFF devices
  using each R build's platform-configured bitmap backend. This avoids an
  AddressSanitizer failure in the third-party AGG font cache while preserving
  qvivid's raster-export and GIF APIs.
- Added PNG/TIFF device regression coverage and permanent ASAN/UBSAN release
  gates so the complete installed-package test suite reaches the compiled
  statevector checks before release.
- Made no changes to the public API, numerical results, or native statevector
  kernels.

# qvivid 0.1.2

## CRAN resubmission

- Added a package-specific spelling dictionary for the cited author name in
  the Description.
- Strengthened release preflight checks to exercise CRAN's incoming spelling
  checks and require a current R-devel build.
- Made no changes to runtime behavior, the public API, numerical results,
  plotting, or native code.

# qvivid 0.1.1

## CRAN resubmission

- Revised the package description and added a reference for the implemented
  quantum-computing methods.
- Made the animation examples executable when their optional dependency is
  available.
- Removed redundant graphics-parameter changes and strengthened restoration
  of graphics parameters and devices.

# qvivid 0.1.0

## Simulation

- Added an R-native circuit API with standard one- and two-qubit gates,
  rotation gates, custom unitary gates, and terminal measurement mapping.
- Added interchangeable compiled and reference statevector backends with a
  common result schema.
- Added reproducible terminal-shot sampling and optional gate-by-gate state
  recording.

## Inspection and visualization

- Added tidy state, count, trajectory, and reduced Bloch-vector data.
- Added circuit, phase-aware state, synchronized execution, Bloch-sphere, and
  Bloch-trajectory figures.
- Added six visual presets and publication-sized PDF, SVG, PNG, and TIFF
  export.
- Added optional GIF export for state evolution and Bloch trajectories.

## Stability

- Established the public 0.1.x API and schema compatibility policy described
  in the Getting Started vignette and README.
- Added cross-platform checks and native/reference numerical parity tests.
