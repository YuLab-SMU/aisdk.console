test_that("extension runtime loads builtins and custom extension commands", {
  startup <- tempfile("aisdk-ext-")
  ext_dir <- file.path(startup, ".aisdk", "extensions", "custom")
  dir.create(ext_dir, recursive = TRUE)
  on.exit(unlink(startup, recursive = TRUE), add = TRUE)
  writeLines(c(
    "register_extension(",
    "  id = 'custom',",
    "  commands = list(hello = function(...) 'hi'),",
    "  state = list(value = 1)",
    ")"
  ), file.path(ext_dir, "extension.R"))

  session <- create_chat_session(model = "mock:test")
  runtime <- aisdk.console:::console_extension_runtime_load(session, startup_dir = startup)

  expect_true("r-console" %in% names(runtime$extensions))
  expect_true("custom" %in% names(runtime$extensions))
  expect_true("hello" %in% names(runtime$commands))
  expect_equal(session$get_metadata("console_extensions")[[length(session$get_metadata("console_extensions"))]], "custom")
})
