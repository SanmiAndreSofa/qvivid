## Test environments

* Ubuntu 22.04.5 LTS, R-devel (2026-08-09 r90385),
  x86_64-pc-linux-gnu, `R CMD check --as-cran`
* Ubuntu latest, R-devel, R-release, and R 4.2
* Windows latest, R-release
* macOS latest, R-release
* R-hub clang-ASAN and clang-UBSAN containers, R-devel
  (2026-08-09 r90385), Clang 22.1.8
* R-hub gcc-ASAN-UBSAN container, GCC 15.2.1

## R CMD check results

The exact `qvivid_0.1.3.tar.gz` source archive was built with R-release and
checked with current R-devel using `R CMD check --as-cran`:

0 errors | 0 warnings | 0 notes

Its SHA-256 checksum is:

`9c2ddc860aa2f6599493c71ad864430de4ec4b62fe8ca901b47d5860a23da44a`

The CRAN incoming feasibility check reports only:

`Days since last update: 1`

Cross-platform checks return `Status: OK` on Ubuntu R-devel, R-release, and
R 4.2, Windows R-release, and macOS R-release. Full exact-archive checks in
the clang-ASAN and clang-UBSAN containers also return `Status: OK`, with no
sanitizer diagnostics. A separate exact-archive GCC ASAN+UBSAN smoke test
installed the package, exercised both compiled statevector kernels through
the public API against the reference backend, and reported no sanitizer
diagnostics; the installed library was verified to contain both ASAN and
UBSAN instrumentation.

## Maintenance update

This is a maintenance update to qvivid 0.1.2 in response to the CRAN
additional sanitizer checks.

Both reported AddressSanitizer traces terminated in the optional `ragg`
package's vendored AGG font cache while rendering plotmath text. They
contained no qvivid native-code frame and occurred before the qvivid native
statevector tests were reached.

Version 0.1.3 therefore:

* stops automatically selecting `ragg` when it happens to be installed and
  removes it from Suggests;
* uses base R PNG and TIFF devices with each R build's platform-configured
  bitmap backend for raster export and animation frames;
* adds PNG/TIFF device regression coverage; and
* adds permanent full-package clang-ASAN/UBSAN gates plus a focused,
  independently instrumented GCC ASAN+UBSAN native-kernel gate.

There are no public API, numerical-result, or native-statevector-kernel
changes in version 0.1.3.

## Downstream dependencies

There are currently no known downstream dependencies.
