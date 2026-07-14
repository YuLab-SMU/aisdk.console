# --- Issue #30: /export writes the transcript as Markdown / R Markdown ------

test_that("console_export_transcript writes a readable markdown transcript", {
  session <- aisdk::create_chat_session(model = MockModel$new())
  session$append_message("user", "how do I export this chat?")
  session$append_message("assistant", "Use the /export command.")

  path <- file.path(tempfile("console-export-"), "transcript.md")
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  aisdk.console:::console_export_transcript(session, path)

  content <- readLines(path, warn = FALSE)
  expect_equal(content[[1]], "# aisdk console chat")
  expect_true(any(grepl("^## You$", content)))
  expect_true(any(grepl("how do I export this chat\\?", content)))
  expect_true(any(grepl("^## Assistant$", content)))
  expect_true(any(grepl("Use the /export command\\.", content)))
})

test_that("console_export_transcript adds a YAML header for .Rmd paths", {
  session <- aisdk::create_chat_session(model = MockModel$new())
  session$append_message("user", "hello")
  session$append_message("assistant", "hi there")

  path <- file.path(tempfile("console-export-"), "transcript.Rmd")
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  aisdk.console:::console_export_transcript(session, path)

  content <- readLines(path, warn = FALSE)
  expect_equal(content[[1]], "---")
  expect_true(any(grepl("^title:", content)))
  expect_true(any(grepl("^output: html_document$", content)))
  expect_true(any(grepl("^## You$", content)))
})

test_that("console_export_transcript flattens content blocks and skips tool turns", {
  session <- aisdk::create_chat_session(model = MockModel$new())
  session$append_message("user", list(
    list(type = "text", text = "look at this"),
    list(type = "image_url", image_url = list(url = "data:image/png;base64,xxx"))
  ))
  session$append_message("assistant", "Looks good.")

  path <- file.path(tempfile("console-export-"), "transcript.md")
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  aisdk.console:::console_export_transcript(session, path)

  content <- paste(readLines(path, warn = FALSE), collapse = "\n")
  expect_true(grepl("look at this", content, fixed = TRUE))
  expect_false(grepl("base64", content, fixed = TRUE))
})

test_that("/export command reports success and writes the file", {
  session <- aisdk::create_chat_session(model = MockModel$new())
  session$append_message("user", "ping")
  session$append_message("assistant", "pong")

  path <- file.path(tempfile("console-export-"), "cmd-transcript.md")
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)

  result <- aisdk.console:::handle_command(
    paste("/export", path),
    session = session,
    stream = TRUE
  )

  expect_false(result$exit)
  expect_true(file.exists(path))
  expect_true(any(grepl("pong", readLines(path, warn = FALSE), fixed = TRUE)))
})
