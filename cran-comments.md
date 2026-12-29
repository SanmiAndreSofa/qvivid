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

On 2026-12-29 UTC the CRAN source index listed qvivid 0.1.3.
`tools::package_dependencies()` found no direct reverse dependencies
(including Suggests) and no recursive strong reverse dependencies.

## Release archive

R 4.6.2 built qvivid_0.2.0.tar.gz from commit
`b70131f46b17fe0eb8cbfa927c2432e74297108b`.

SHA-256: `f699a9a9675f74cecf9ad6df6c8a62df8f2ebebcc8496d67133a0c16ef72eb98`

## Checks on the exact archive

On Ubuntu 26.04.1 LTS, R-devel (2026-12-27 r91164), `R CMD check --as-cran`
returned `Status: OK` (0 errors, 0 warnings, 0 notes). Native registration
and PDF and HTML manual checks passed. A separate incoming feasibility
check, including remote checks and spelling, also returned `Status: OK`.

Windows x86_64, R 4.2.0 UCRT: `R CMD check --no-manual` returned
`Status: OK` with 738 assertions passed, zero failures, warnings or skips
in the test suite. Examples and vignette rebuilding passed.

Both Clang 22.1.8 sanitizer checks (ASAN and UBSAN) returned `Status: OK`,
each with 738 passes, zero failures, warnings or skips. The separate GCC
ASAN+UBSAN smoke test passed on the native statevector and Pauli routines.
All three checks verified instrumentation and reported no diagnostics.

## Platform checks

Windows, macOS and Ubuntu on R 4.6.2, plus Ubuntu on R 4.2.3 and R-devel
(2026-12-27 r91164), all returned `Status: OK`. Each test suite reported
738 passes without failures, warnings or skips.

* [Platform checks](https://github.com/SanmiAndreSofa/qvivid/actions/runs/52435723177)
* [Archive and sanitizer checks](https://github.com/SanmiAndreSofa/qvivid/actions/runs/52435725399)
