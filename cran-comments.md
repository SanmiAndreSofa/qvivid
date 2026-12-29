## qvivid 0.2.0 - update to 0.1.3

This update adds circuit composition, inversion, controlled gates, exact
Pauli moments, subsystem probabilities, reduced density matrices, pure-state
fidelity and entanglement entropy. New plots compare sampled measurements
with exact probabilities and track Pauli expectations across a circuit.

The native backend now batches unrecorded operations and specializes common
gates. Sampling groups classical outcomes before formatting bit strings.
Existing circuit and result schemas, the maintainer, the license and the
package dependencies are unchanged.

## Reverse dependencies

On 2026-12-27 the CRAN source index listed qvivid 0.1.3.
`tools::package_dependencies()` found no direct reverse dependencies
(including Suggests) and no recursive strong reverse dependencies.

## Local development checks

Windows x86_64, R 4.2.0 UCRT: `R CMD check --no-manual` returned
`Status: OK` with 734 assertions passed, zero failures, warnings or skips
in the test suite. Examples and vignette rebuilding passed.

## Release checks still pending - do not submit these draft notes

Build the release source archive with current R-release. Record its SHA-256,
the current R-devel `R CMD check --as-cran` result, the PDF manual check,
the Windows/macOS/Linux matrix and the ASAN/UBSAN results before submission.
Refresh the reverse-dependency check and verify the queue before upload.
Local development results above do not certify the release archive.
