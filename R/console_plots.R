# Keep all model-supplied R code in the original tools' subprocesses. Only
# bounded PNG previews cross into the IDE, never a serialized plot or R code.
console_positron_plots <- function(platform = .Platform) {
  identical(platform$GUI, "Positron") &&
    isTRUE(getOption("aisdk.console.positron_plots", TRUE)) &&
    isTRUE(capabilities("png"))
}

console_plot_tools <- function(tools) {
  if (!console_positron_plots()) return(tools)

  lapply(tools, function(original) {
    if (!original$name %in% c("r_eval", "execute_r_code")) return(original)
    tool(
      name = original$name,
      description = paste(original$description,
        "Plots appear in Positron's Plots pane. Use plot() or print(p) directly."
      ),
      parameters = original$parameters,
      layer = original$layer,
      meta = original$meta,
      execute = function(args) console_run_with_plots(original, args)
    )
  })
}

console_run_with_plots <- function(original, args) {
  if (!is.character(args$code) || length(args$code) != 1L ||
      is.na(args$code) || !nzchar(args$code)) return(original$run(args))

  folder <- tempfile("aisdk-plots-")
  if (!dir.create(folder, mode = "0700", showWarnings = FALSE)) return(original$run(args))
  on.exit(unlink(folder, recursive = TRUE), add = TRUE)

  # Leave the user's code at top level and visible to r_eval's preflight.
  # The line directive keeps parse errors relative to their original code.
  setup <- paste(deparse(console_plot_setup), collapse = "\n")
  args$code <- paste0("(", setup, ")(", deparse1(folder), ")\n#line 1 \"<text>\"\n", args$code)
  result <- original$run(args)
  if (original$name == "r_eval" && !grepl("\nstatus: OK\n", result, fixed = TRUE)) return(result)
  if (original$name == "execute_r_code" && startsWith(result, "Error:")) return(result)

  # A preview failure must never retry the tool or discard its text/artifacts.
  tryCatch(console_show_plots(folder), error = function(e) NULL)
  result
}

# This function is sent as source to a clean R process. Keep it self-contained.
console_plot_setup <- function(folder) {
  device <- 0L
  options(device = function(...) {
    device <<- device + 1L
    filename <- sprintf("plot-%06d-%%06d.png", device)
    grDevices::png(file.path(folder, filename), width = 1440, height = 960, res = 160)
  })

  # A file-only plot bypasses the default device. Remember the last explicit
  # PNG in this process without scanning the user's working directory.
  saved <- NULL
  track <- function() {
    path <- attr(.Device, "filepath")
    if (is.null(path) && isNamespaceLoaded("ggplot2")) {
      # ragg devices don't publish a filepath. ggsave has already resolved
      # its output filename by the time it starts drawing the page.
      save_plot <- getExportedValue("ggplot2", "ggsave")
      for (i in rev(seq_len(sys.nframe()))) {
        if (identical(sys.function(i), save_plot)) {
          path <- sys.frame(i)$filename
          break
        }
      }
    }
    if (is.character(path) && grepl("\\.png$", path, ignore.case = TRUE) &&
        dirname(path) != folder) saved <<- path
  }
  setHook("plot.new", track)
  setHook("grid.newpage", track)
  reg.finalizer(environment(), function(e) {
    # Copy only after the explicit device has finished writing the PNG.
    if (is.null(e$saved)) return()
    size <- file.size(e$saved)
    if (isTRUE(size >= 24 && size <= 16 * 1024^2)) {
      file.copy(e$saved, file.path(e$folder, "saved.png"))
    }
  }, onexit = TRUE)
  invisible(NULL)
}

console_show_plots <- function(folder) {
  paths <- list.files(folder, "^plot-[0-9]+-[0-9]+\\.png$", full.names = TRUE)
  if (!length(paths)) paths <- file.path(folder, "saved.png")
  previous <- NULL
  for (path in tail(paths, 5L)) {
    size <- file.size(path)
    if (!isTRUE(size >= 24 && size <= 16 * 1024^2)) next
    if (isTRUE(nzchar(Sys.readlink(path), keepNA = TRUE))) next
    bytes <- readBin(path, "raw", n = size)
    # r_eval can print the same ggplot again to capture its value.
    if (identical(bytes, previous)) next
    previous <- bytes
    # Bound the decoded image size before allocating a nativeRaster.
    dims <- readBin(bytes[17:24], "integer", n = 2L, size = 4L, endian = "big")
    if (!isTRUE(all(dims > 0L) && prod(dims) <= 12e6)) next
    image <- tryCatch(png::readPNG(bytes, native = TRUE), error = function(e) NULL)
    if (!is.null(image)) console_display_plot(image)
  }
}

console_display_plot <- function(image) {
  # Never send a preview to the user's open PDF or other file device.
  ark <- ".ark.graphics.device"
  current <- grDevices::dev.cur()
  if (!identical(names(current), ark)) {
    devices <- grDevices::dev.list()
    if (ark %in% names(devices)) {
      grDevices::dev.set(devices[[ark]])
    } else if (identical(getOption("device"), ark)) {
      grDevices::dev.new()
    } else {
      return(invisible(NULL))
    }
  }
  if (current > 1L) {
    on.exit(if (grDevices::dev.cur() != current) grDevices::dev.set(current), add = TRUE)
  }

  grid::grid.newpage()
  grid::grid.raster(image)

  # Ark publishes the current page on device deactivation. Without this
  # switch, the last plot can stay pending until console_chat() returns.
  if (current == 1L || identical(names(current), ark)) {
    grDevices::pdf(NULL)
    grDevices::dev.off()
  }
  invisible(NULL)
}
