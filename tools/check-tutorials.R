# Verify qvivid's executable learning materials.
#
# Run after installing the current package:
#   Rscript --vanilla tools/check-tutorials.R

.qv_find_root <- function() {
  candidates <- character()
  file_argument <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
  if (length(file_argument)) {
    script <- sub("^--file=", "", file_argument[[1L]])
    candidates <- c(candidates, dirname(normalizePath(script, mustWork = FALSE)))
  }
  candidates <- c(candidates, getwd())

  for (candidate in unique(candidates)) {
    current <- normalizePath(candidate, mustWork = FALSE)
    for (step in 0:8) {
      description <- file.path(current, "DESCRIPTION")
      if (file.exists(description)) {
        fields <- tryCatch(
          read.dcf(description, fields = "Package"),
          error = function(error) NULL
        )
        if (!is.null(fields) && identical(unname(fields[[1L]]), "qvivid")) {
          return(current)
        }
      }
      parent <- dirname(current)
      if (identical(parent, current)) break
      current <- parent
    }
  }
  stop("Could not locate the qvivid source root.", call. = FALSE)
}

.qv_check_tutorials <- function(root = .qv_find_root()) {
  failures <- character()
  passed <- character()

  record_failure <- function(label, error) {
    failures <<- c(failures, sprintf("%s: %s", label, conditionMessage(error)))
  }
  record_pass <- function(label) {
    passed <<- c(passed, label)
    message("[OK] ", label)
  }

  parse_file <- function(file, label = paste("parse", basename(file))) {
    tryCatch(
      {
        parse(file = file, keep.source = TRUE, encoding = "UTF-8")
        record_pass(label)
        TRUE
      },
      error = function(error) {
        record_failure(label, error)
        FALSE
      }
    )
  }

  tutorial_dir <- file.path(root, "inst", "tutorials")
  vignette_dir <- file.path(root, "vignettes")
  required_tutorials <- file.path(
    tutorial_dir,
    c("qvivid-course-labs.R", "qvivid-course-solutions.R")
  )

  missing <- required_tutorials[!file.exists(required_tutorials)]
  if (length(missing)) {
    failures <- c(
      failures,
      sprintf("missing tutorial file: %s", basename(missing))
    )
  }

  tutorial_files <- if (dir.exists(tutorial_dir)) {
    sort(list.files(
      tutorial_dir,
      pattern = "[.][Rr]$",
      full.names = TRUE,
      recursive = TRUE
    ))
  } else {
    character()
  }
  for (file in tutorial_files) parse_file(file)

  vignette_files <- if (dir.exists(vignette_dir)) {
    sort(list.files(
      vignette_dir,
      pattern = "[.](Rmd|rmd|Rnw|rnw)$",
      full.names = TRUE,
      recursive = TRUE
    ))
  } else {
    character()
  }
  if (!length(vignette_files)) {
    failures <- c(failures, "no vignette sources found")
  }

  if (requireNamespace("knitr", quietly = TRUE)) {
    for (file in vignette_files) {
      label <- paste("tangle and parse", basename(file))
      input <- tempfile(
        "qvivid-vignette-source-",
        fileext = paste0(".", tools::file_ext(file))
      )
      output <- tempfile("qvivid-vignette-", fileext = ".R")
      tryCatch(
        {
          # Dynamic GIF guards such as `eval = build_gif` are meaningful when
          # the setup chunk has run. purl() examines chunk options without
          # running setup code, so force those guards off in a temporary copy.
          # The GIF code is still tangled and parsed; it is never evaluated.
          source_lines <- readLines(file, warn = FALSE, encoding = "UTF-8")
          source_lines <- gsub(
            "eval[[:space:]]*=[[:space:]]*build_gif",
            "eval=FALSE",
            source_lines
          )
          writeLines(source_lines, input, useBytes = TRUE)
          suppressWarnings(knitr::purl(
            input = input,
            output = output,
            documentation = 0L,
            quiet = TRUE
          ))
          parse(file = output, keep.source = TRUE, encoding = "UTF-8")
          record_pass(label)
        },
        error = function(error) record_failure(label, error),
        finally = unlink(c(input, output), force = TRUE)
      )
    }
  } else {
    failures <- c(
      failures,
      "vignette tangling requires the declared VignetteBuilder package 'knitr'"
    )
  }

  # Only tutorial scripts are sourced. Tangled vignette code is parsed but is
  # deliberately not executed, so optional GIF chunks cannot run here.
  for (file in required_tutorials[file.exists(required_tutorials)]) {
    label <- paste("source", basename(file), "in a fresh environment")
    environment <- new.env(parent = baseenv())
    tryCatch(
      {
        sys.source(file, envir = environment, keep.source = TRUE)
        record_pass(label)
      },
      error = function(error) record_failure(label, error)
    )
  }

  if (length(failures)) {
    stop(
      paste0(
        "Tutorial verification failed:\n- ",
        paste(failures, collapse = "\n- ")
      ),
      call. = FALSE
    )
  }

  message(sprintf(
    "Tutorial verification passed (%d checks; %d tutorial scripts; %d vignettes).",
    length(passed),
    length(tutorial_files),
    length(vignette_files)
  ))
  invisible(list(
    root = root,
    checks = passed,
    tutorial_files = tutorial_files,
    vignette_files = vignette_files
  ))
}

if (sys.nframe() == 0L) {
  .qv_check_tutorials()
}
