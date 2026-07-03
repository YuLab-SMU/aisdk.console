test_that("console status line includes context metrics when available", {
  session <- aisdk::create_chat_session(model = "openai:gpt-5-mini")
  session$append_message("user", "hello world")
  app_state <- aisdk.console:::create_console_app_state(session, view_mode = "clean")

  line <- aisdk.console:::build_console_status_line(app_state)

  expect_match(line, "Model: openai:gpt-5-mini")
  expect_match(line, "Ctx: 400.0k")
  expect_match(line, "Used:")
  expect_match(line, "Left:")
  expect_match(line, "Out: 128.0k")
})

test_that("console status line shows DeepSeek V4 million-token context", {
  session <- aisdk::create_chat_session(model = "deepseek:deepseek-v4-flash")
  session$append_message("user", "hello world")
  app_state <- aisdk.console:::create_console_app_state(session, view_mode = "clean")

  line <- aisdk.console:::build_console_status_line(app_state)

  expect_match(line, "Model: deepseek:deepseek-v4-flash")
  expect_match(line, "Ctx: 1.0M")
  expect_match(line, "Out: 384.0k")
  expect_no_match(line, "Ctx\\(est\\): 64.0k")
})
