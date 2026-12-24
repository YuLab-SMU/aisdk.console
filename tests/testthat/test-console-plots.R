test_that("only Positron enables console plot previews by default", {
  withr::local_options(aisdk.console.positron_plots = TRUE)
  expect_equal(console_positron_plots(list(GUI = "Positron")), isTRUE(capabilities("png")))
  expect_false(console_positron_plots(list(GUI = "RStudio")))
  expect_false(console_positron_plots(list(GUI = "X11")))

  withr::local_options(aisdk.console.positron_plots = FALSE)
  expect_false(console_positron_plots(list(GUI = "Positron")))
  tools <- aisdk::create_r_introspect_tools()
  expect_identical(console_plot_tools(tools), tools)
})

test_that("r_eval previews multiple pages without changing its result or safety checks", {
  skip_if_not_installed("callr")
  skip_if_not(capabilities("png"))
  wd <- withr::local_tempdir()
  images <- list()
  local_mocked_bindings(
    console_positron_plots = function() TRUE,
    console_display_plot = function(image) images[[length(images) + 1L]] <<- image
  )
  tools <- create_console_tools(working_dir = wd)
  eval_tool <- aisdk::find_tool(tools, "r_eval")
  expect_match(eval_tool$description, "Plots pane")
  expect_identical(eval_tool$parameters, aisdk::find_tool(aisdk::create_r_introspect_tools(), "r_eval")$parameters)
  expect_match(build_console_system_prompt(wd, wd, "permissive", "auto"), "print(p)", fixed = TRUE)

  out <- eval_tool$run(list(
    code = "plot(1:3); plot(3:1); .preview_test_value <- 42; .preview_test_value",
    working_dir = wd
  ))
  expect_match(out, "status: OK", fixed = TRUE)
  expect_match(out, "[1] 42", fixed = TRUE)
  expect_length(images, 2L)
  expect_s3_class(images[[1L]], "nativeRaster")
  expect_false(identical(images[[1L]], images[[2L]]))
  expect_false(exists(".preview_test_value", envir = globalenv(), inherits = FALSE))
  expect_length(list.files(wd), 0L)

  blocked <- eval_tool$run(list(code = "plot(1:4); readline('waiting')", working_dir = wd))
  expect_match(blocked, "status: REJECTED", fixed = TRUE)
  expect_match(eval_tool$run(list(code = "1 + 2", working_dir = wd)), "[1] 3", fixed = TRUE)
  expect_length(images, 2L)
})

test_that("ggplot auto-print and file-only ggsave produce one preview each", {
  skip_if_not_installed("callr")
  skip_if_not_installed("ggplot2")
  skip_if_not(capabilities("png"))
  wd <- withr::local_tempdir()
  previews <- list()
  local_mocked_bindings(
    console_positron_plots = function() TRUE,
    console_display_plot = function(image) previews[[length(previews) + 1L]] <<- dim(image)
  )
  eval_tool <- aisdk::find_tool(create_console_tools(profile = "legacy"), "r_eval")
  setup <- "library(ggplot2); p <- ggplot(mtcars, aes(wt, mpg)) + geom_point();"
  out <- eval_tool$run(list(code = paste(setup, "p"), working_dir = wd))
  expect_match(out, "status: OK", fixed = TRUE)
  expect_length(previews, 1L)
  expect_length(list.files(wd), 0L)

  out <- eval_tool$run(list(
    code = paste(setup, "f <- 'chart.png'; ggsave(f, p, width = 6, height = 4, dpi = 100)"),
    working_dir = wd
  ))
  expect_match(out, "chart.png", fixed = TRUE)
  expect_length(previews, 2L)
  expect_equal(previews[[2L]], c(400, 600))
  expect_equal(list.files(wd), "chart.png")
})

test_that("legacy R tools preserve explicit PNGs and do not retry on preview failure", {
  skip_if_not_installed("callr")
  skip_if_not(capabilities("png"))
  wd <- withr::local_tempdir()
  previews <- 0L
  local_mocked_bindings(
    console_positron_plots = function() TRUE,
    console_display_plot = function(image) {
      previews <<- previews + 1L
      stop("device unavailable")
    }
  )
  tools <- create_console_tools(working_dir = wd, profile = "legacy")
  out <- aisdk::find_tool(tools, "execute_r_code")$run(list(
    code = paste("png('chart.png'); plot(1:4); dev.off()",
                 "cat('once', file='log', append=TRUE); cat('done')", sep = "; ")
  ))
  expect_match(out, "done")
  expect_equal(previews, 1L)
  expect_equal(readLines(file.path(wd, "log"), warn = FALSE), "once")
  expect_true(file.exists(file.path(wd, "chart.png")))
  expect_true(length(attr(out, "aisdk_messages")) > 0L)
})

test_that("previews ignore oversized headers and unrelated files and limit page count", {
  folder <- withr::local_tempdir()
  shown <- 0L
  local_mocked_bindings(console_display_plot = function(image) shown <<- shown + 1L)
  for (i in 1:7) {
    png::writePNG(matrix(i / 10, 2, 2), file.path(folder, sprintf("plot-1-%d.png", i)))
  }
  png::writePNG(matrix(0.9, 2, 2), file.path(folder, "unrelated.png"))
  console_show_plots(folder)
  expect_equal(shown, 5L)

  last <- file.path(folder, "plot-1-7.png")
  bytes <- readBin(last, "raw", n = file.size(last))
  bytes[17:24] <- writeBin(c(20000L, 20000L), raw(), endian = "big")
  writeBin(bytes, last)
  shown <- 0L
  expect_silent(console_show_plots(folder))
  expect_equal(shown, 4L)
})
