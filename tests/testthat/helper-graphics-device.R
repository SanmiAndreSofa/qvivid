close_qvivid_test_device <- function(device) {
  open_devices <- grDevices::dev.list()
  if (!is.null(open_devices) && device %in% open_devices) {
    grDevices::dev.off(device)
  }
  invisible(NULL)
}
