## Test environments

* Ubuntu 24.04.4 LTS, R-devel (2026-06-21 r90185),
  x86_64-pc-linux-gnu
* Ubuntu latest, R-release
* Ubuntu 22.04, R 4.2
* Windows latest, R-release
* macOS latest, R-release

## R CMD check results

The exact `qvivid_0.1.1.tar.gz` source archive was built with R-release and
checked with R-devel using `R CMD check --as-cran`: 0 errors, 0 warnings,
0 notes. Its SHA-256 checksum is
`7aa0229e614451680c6e127315969fcc62d2e3bf2447fecd6195858894d59760`.

The CRAN incoming feasibility check reported 0 errors, 0 warnings, and the
single expected note for a new submission. Cross-platform checks also returned
`Status: OK` on Ubuntu R-release, Ubuntu R-devel, Ubuntu R 4.2, Windows
R-release, and macOS R-release.

## Submission notes

This is a resubmission. In response to the reviewer's comments:

* Revised the Description to remove the redundant phrase "in R", replace
  specialist terms flagged by the spell check, and cite Nielsen and Chuang
  (2010, ISBN:9781107002173).
* Replaced `\dontrun{}` around animation examples with executable examples
  guarded by an optional-dependency check.
* Removed redundant `par()` changes from animation and figure-export code.
* Made restoration of graphics parameters unconditional and strengthened
  graphics-device cleanup throughout the tests.

## Downstream dependencies

There are currently no known downstream dependencies.
