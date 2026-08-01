## Test environments

* Ubuntu 22.04.5 LTS, R-devel (2026-07-30 r90327),
  x86_64-pc-linux-gnu
* Ubuntu latest, R-release
* Ubuntu 22.04, R 4.2
* Windows latest, R-release
* macOS latest, R-release

## R CMD check results

The exact `qvivid_0.1.2.tar.gz` source archive was built with R-release and
checked with current R-devel using `R CMD check --as-cran`:

0 errors | 0 warnings | 0 notes

Its SHA-256 checksum is:

`b1f5a7b7f7e6e8ca5aeabe73960edef49615a3524512fd4c99f978dd5c35c135`

The CRAN incoming feasibility check reports only the standard
`New submission` note. Cross-platform checks return `Status: OK` on Ubuntu
R-release, Ubuntu R-devel, Ubuntu R 4.2, Windows R-release, and macOS
R-release.

## Resubmission

This is a resubmission of qvivid 0.1.1.

In response to the latest automated pretest:

* Added `.aspell/defaults.R` and `.aspell/qvivid.rds` for "Chuang", the
  correctly spelled surname in the cited reference, and verified the exact
  archive with CRAN's incoming Aspell configuration.
* Rechecked the canonical GitHub package and issue URLs. Both are public and
  accessible; the earlier Debian findings were transient 60-second,
  zero-byte timeouts.
* The Windows pretest installed the package successfully with gcc 14.3.0,
  after which the check helper could not run its compiled-code inspection
  because `cc` was absent from the check host's PATH. The same archive passed
  compiled-code inspection on Debian and in the current R-devel preflight; no
  package-source workaround was made.

In response to the earlier manual review:

* Revised the Description to remove the redundant phrase "in R", replace
  unexplained specialist terms, and cite Nielsen and Chuang (2010,
  ISBN:9781107002173).
* Replaced `\dontrun{}` around animation examples with executable examples
  guarded by an optional-dependency check.
* Removed redundant `par()` changes from animation and figure-export code.
* Made restoration of graphics parameters unconditional and strengthened
  graphics-device cleanup throughout the tests.

No runtime, API, numerical, plotting, or native-code behavior changed in
version 0.1.2.

## Downstream dependencies

There are currently no known downstream dependencies.
