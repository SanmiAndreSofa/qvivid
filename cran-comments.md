## Test environments

Preflight results for the exact `qvivid_0.1.1.tar.gz` source archive will be
recorded here after it is built and checked.

## R CMD check results

Pending checks of the exact `qvivid_0.1.1.tar.gz` source archive.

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
