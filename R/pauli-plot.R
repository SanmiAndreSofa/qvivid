#' Follow Pauli expectations through a recorded circuit
#'
#' @param result A simulation with `record = TRUE`.
#' @param strings Pauli strings to track, in display order.
#' @param qubits One-based qubit indices in the order of the symbols in each
#'   string. The default uses all qubits, highest number first.
#' @return A data frame with one row per step and requested Pauli string.
#' @export
trajectory_pauli <- function(result, strings, qubits = NULL) {
  if (!inherits(result, "qv_result")) {
    .qv_abort("`result` must be a `qv_result`.")
  }
  if (!length(result$trajectory)) {
    .qv_abort("No trajectory was recorded; rerun with `record = TRUE`.")
  }
  frames <- lapply(result$trajectory, function(frame) {
    stats <- pauli_stats(frame$state, strings, qubits)
    data.frame(step = frame$step, label = frame$label, stats)
  })
  out <- do.call(rbind, frames)
  rownames(out) <- NULL
  out
}

.qv_pauli_scale <- function(palette) {
  anchors <- switch(
    palette$name,
    mono = c("#171717", "#909090", "#F7F7F7"),
    dark = c("#FBB273", "#1E2B40", "#61D5FB"),
    npj = c("#AB3168", "#F0F3F5", "#006D75"),
    light = c("#A7441C", "#F1F5F9", "#095CA5"),
    c("#B14306", "#F1F3F5", "#005E99")
  )
  grDevices::colorRampPalette(anchors)(201L)
}

# Contrast is determined from the actual fill, including the dark theme's
# inverted lightness at zero and the monotone grayscale ramp.
.qv_pauli_ink <- function(colors) {
  rgb <- grDevices::col2rgb(colors) / 255
  linear <- ifelse(rgb <= 0.04045, rgb / 12.92, ((rgb + 0.055) / 1.055)^2.4)
  luminance <- as.vector(c(0.2126, 0.7152, 0.0722) %*% linear)
  ifelse(luminance > 0.179, "#000000", "#FFFFFF")
}

.qv_pauli_labels <- function(values) {
  values[abs(values) < 0.005] <- 0
  ifelse(values == 0, "0", sub("[.]00$", "", sprintf("%+.2f", values)))
}

#' Display exact Pauli expectations across circuit steps
#'
#' @inheritParams trajectory_pauli
#' @param theme A qvivid visual preset.
#' @param main,subtitle Optional plot title and subtitle.
#' @return The data from `trajectory_pauli()`, invisibly.
#' @export
plot_pauli <- function(
    result,
    strings,
    qubits = NULL,
    theme = c("nature", "npj", "colorblind", "dark", "light", "mono"),
    main = NULL,
    subtitle = NULL) {
  palette <- qv_palette(.qv_match_theme(theme))
  data <- trajectory_pauli(result, strings, qubits)
  steps <- length(result$trajectory)
  rows <- length(strings)
  if (is.null(qubits)) qubits <- rev(seq_len(result$circuit$n_qubits))
  if (is.null(main)) {
    main <- if (is.null(result$circuit$name)) "Pauli expectations" else result$circuit$name
  }
  if (is.null(subtitle)) {
    wires <- paste0("q", qubits, collapse = "  ")
    subtitle <- if (identical(main, "Pauli expectations")) {
      paste("Qubit order  \u00b7 ", wires)
    } else {
      paste("Pauli expectations  \u00b7 ", wires)
    }
  }

  old <- graphics::par(no.readonly = TRUE)
  on.exit(graphics::par(old), add = TRUE)
  graphics::par(bg = palette$background, fg = palette$foreground,
                family = palette$font_family, col.main = palette$foreground)
  line <- graphics::par("csi") * graphics::par("mex")
  compact <- min(graphics::par("fin")) < 3
  label_cex <- palette$label_cex
  width <- max(graphics::strwidth(strings, cex = label_cex, font = 2, units = "inches"))
  left <- max(2, 1 + width / line)
  if (left + 5.4 >= graphics::par("fin")[1L] / line) {
    .qv_abort("Use a wider figure or shorter Pauli strings for these labels.")
  }
  graphics::par(mar = c(if (compact) 2.65 else 3.15, left, if (compact) 2.7 else 3.4, 3.4))
  graphics::plot.new()
  graphics::plot.window(c(-0.5, steps - 0.5), c(0.5, rows + 0.5), xaxs = "i", yaxs = "i")
  .qv_fill_figure(palette$background)
  if (is.character(main)) main <- .qv_ellipsize_text(main, steps * 0.86, palette$title_cex)
  if (is.character(subtitle)) {
    subtitle <- .qv_ellipsize_text(subtitle, steps * 0.88, palette$subtitle_cex)
  }
  .qv_title(main, subtitle, palette, line = if (compact) 1.05 else 1.4)

  # One tile per observation. Use the same [-1, 1] map even for a single
  # constant series or a circuit with no gates.
  ramp <- .qv_pauli_scale(palette)
  fills <- ramp[1L + round(100 * (data$expectation + 1))]
  x <- data$step
  y <- rep(rev(seq_len(rows)), steps)
  dx <- 0.5 - min(0.025, graphics::xinch(0.008))
  dy <- 0.5 - min(0.025, graphics::yinch(0.008))
  graphics::rect(x - dx, y - dy, x + dx, y + dy, col = fills, border = NA)
  numbers <- .qv_pauli_labels(data$expectation)
  cex <- palette$annotation_cex
  fits <- graphics::strwidth(numbers, cex = cex) < 1.75 * dx
  if (any(fits) && graphics::strheight("0", cex = cex) < 1.35 * dy) {
    graphics::text(x[fits], y[fits], numbers[fits], cex = cex,
                   col = .qv_pauli_ink(fills[fits]))
  }

  # Keep row order (including repeated strings) and avoid label collisions
  # on dense charts by thinning only the ticks, never the data.
  spacing <- max(1, ceiling(1.5 * graphics::strheight("X", cex = label_cex, font = 2)))
  keep <- seq.int(1L, rows, by = spacing)
  graphics::text(-0.5 - graphics::xinch(line * 0.38), rows + 1L - keep,
                 strings[keep], adj = c(1, 0.5), xpd = NA, font = 2,
                 cex = label_cex, col = palette$foreground)
  tick_width <- graphics::strwidth(as.character(steps - 1L), cex = label_cex)
  stride <- max(1, ceiling(1.8 * tick_width))
  ticks <- seq.int(0, steps - 1L, by = stride)
  if (steps > 1L && stride > 1) {
    ticks <- c(ticks[steps - 1L - ticks >= stride], steps - 1L)
  }
  graphics::axis(1, at = ticks, labels = ticks, tick = FALSE, mgp = c(0, 0.35, 0),
                 cex.axis = label_cex, col.axis = palette$muted, las = 1)
  graphics::mtext("Circuit step", side = 1, line = 1.55, cex = label_cex,
                  col = palette$foreground)

  # Reserve a separate column for the continuous key, aligned with the tiles.
  left_key <- steps - 0.5 + graphics::xinch(line * 0.55)
  right_key <- left_key + graphics::xinch(line * 0.55)
  breaks <- seq(0.5, rows + 0.5, length.out = length(ramp) + 1L)
  graphics::rect(left_key, breaks[-length(breaks)], right_key, breaks[-1L],
                 col = ramp, border = NA, xpd = NA)
  key_values <- if (compact) c(-1, 0, 1) else seq(-1, 1, by = 0.5)
  graphics::text(right_key + graphics::xinch(line * 0.3),
                 0.5 + rows * (key_values + 1) / 2,
                 format(key_values, trim = TRUE), adj = c(0, 0.5),
                 cex = cex, col = palette$muted, xpd = NA)
  invisible(data)
}
