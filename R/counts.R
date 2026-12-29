#' Compare terminal measurements with their exact probabilities
#' @export
plot_counts <- function(
    result, top = NULL,
    theme = c("nature", "npj", "colorblind", "dark", "light", "mono"),
    main = NULL, subtitle = NULL) {
  if (!inherits(result, "qv_result") || is.null(result$shots)) {
    .qv_abort("Provide a simulation result with `shots` to compare counts.")
  }
  if (is.null(top)) top <- 8L
  if (!.qv_is_whole_number(top) || top < 1) {
    .qv_abort("`top` must be a positive whole number or NULL.")
  }
  data <- .qv_measured(result, top)
  palette <- qv_palette(.qv_match_theme(theme))
  if (is.null(main)) main <- "Measurement outcomes"
  if (is.null(subtitle)) {
    subtitle <- sprintf("%s %s  /  %d classical %s",
                        format(result$shots, big.mark = ",", scientific = FALSE),
                        if (result$shots == 1L) "shot" else "shots",
                        result$circuit$n_clbits, if (result$circuit$n_clbits == 1L) "bit" else "bits")
  }
  old <- graphics::par(no.readonly = TRUE)
  on.exit(graphics::par(old), add = TRUE)
  graphics::par(mar = c(2.25, 0.5, 3.45, 0.5), family = palette$font_family,
                bg = palette$background, fg = palette$foreground, col.main = palette$foreground)
  graphics::plot.new()
  n <- nrow(data)
  graphics::plot.window(xlim = c(0, 1), ylim = c(0.35, n + 1.25), xaxs = "i", yaxs = "i")
  .qv_fill_figure(palette$background)
  .qv_title(main, subtitle, palette, line = 1.55)

  # Keep full bit strings whenever possible. Decimal indices avoid truncating
  # leading bits on a compact page with widely spaced classical destinations.
  labels <- data$basis
  label_cex <- .qv_fit_cex(labels, 0.22, palette$label_cex, minimum = 0.62)
  decimal <- any(graphics::strwidth(labels, cex = label_cex) > 0.22)
  if (decimal) {
    keep <- labels != "Other"
    labels[keep] <- as.character(strtoi(labels[keep], base = 2L))
  }
  left <- max(0.12, max(graphics::strwidth(labels, cex = label_cex)) + 0.045)
  right <- 0.69
  ymax <- max(data$exact, data$sampled)
  ticks <- pretty(c(0, ymax), n = 4L)
  limit <- min(1, max(ticks))
  ticks <- ticks[ticks <= limit]
  position <- function(p) left + (right - left) * p / limit
  y <- rev(seq_len(n))
  header <- n + 0.9
  font_size <- min(palette$label_cex, 0.7 / graphics::strheight("M"))
  if (font_size < 0.48 || right - left < 0.25) {
    .qv_abort("Too many labels for this device. Reduce `top` or enlarge the figure.")
  }
  graphics::segments(position(ticks), 0.5, position(ticks), n + 0.5, col = palette$grid)
  graphics::axis(1, at = position(ticks),
                 labels = paste0(format(100 * ticks, trim = TRUE, digits = 3), "%"),
                 col.axis = palette$muted, tick = FALSE, line = -0.4,
                 cex.axis = palette$annotation_cex)
  graphics::text(0.01, header, if (decimal) "Index" else "Bits", adj = 0,
                 font = 2, col = palette$muted, cex = palette$annotation_cex)
  graphics::text(0.01, y, labels, adj = 0, family = "mono",
                 col = palette$foreground, cex = min(label_cex, font_size))
  # Exact probability as a horizontal bar, observed share as a ring.
  graphics::rect(left, y - 0.16, position(data$exact), y + 0.16,
                 col = palette$primary, border = NA)
  graphics::points(position(data$sampled), y, pch = 21, cex = 1.6 * font_size,
                   col = palette$secondary, bg = palette$background, lwd = 1.8)
  graphics::segments(left, header, left + 0.035, header, col = palette$primary,
                     lwd = 3.5, lend = "butt")
  graphics::text(left + 0.048, header, "Exact", adj = 0,
                 col = palette$foreground, cex = palette$annotation_cex)
  marker <- (left + right) / 2
  graphics::points(marker, header, pch = 21, col = palette$secondary,
                   bg = palette$background, cex = 1.3 * palette$annotation_cex, lwd = 1.6)
  graphics::text(marker + 0.025, header, "Sampled", adj = 0,
                 col = palette$foreground, cex = palette$annotation_cex)
  for (column in c("Exact", "Count")) {
    x <- if (column == "Exact") 0.845 else 0.99
    value <- if (column == "Exact") {
      paste0(sprintf("%.3g", 100 * data$exact), "%")
    } else {
      as.character(data$count)
    }
    graphics::text(x, header, column, adj = 1, font = 2,
                   col = palette$muted, cex = palette$annotation_cex)
    graphics::text(x, y, value, adj = 1, col = palette$foreground,
                   cex = .qv_fit_cex(value, 0.135, font_size, minimum = 0.46))
  }
  invisible(data)
}
