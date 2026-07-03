test_that("console_send_user_message powers initial prompt turns", {
  model <- MockModel$new(list(list(
    text = "I can diagnose that.",
    tool_calls = NULL,
    finish_reason = "stop",
    usage = list(total_tokens = 10)
  )))
  session <- create_chat_session(model = model)
  app_state <- aisdk.console:::create_console_app_state(session, view_mode = "clean")

  capture.output({
    ok <- aisdk.console:::console_send_user_message(
      input = "Diagnose this error",
      session = session,
      stream = FALSE,
      app_state = app_state
    )
  })

  expect_true(ok)
  expect_equal(session$get_history()[[1]]$role, "user")
  expect_equal(session$get_history()[[1]]$content, "Diagnose this error")
  expect_equal(session$get_last_response(), "I can diagnose that.")
})

test_that("console minimal profile includes the new introspect tools", {
  tools <- create_console_tools(profile = "minimal")
  names <- vapply(tools, function(t) t$name, character(1))
  expect_true("r_eval" %in% names)
  expect_true("r_session_state" %in% names)
  # original minimal tools still present
  expect_true("bash" %in% names)
  expect_true("read_file" %in% names)
})

test_that("[B] dynamic-dispatch console_chat() still aborts via subprocess marker", {
  # If the agent tries do.call("console_chat", ...) or get("console_chat")()
  # to sneak past r_eval's parse-time blocklist (layer A, tested in aisdk),
  # the in-package self-check on AISDK_INSIDE_R_EVAL must still abort
  # instead of entering the REPL.
  testthat::skip_if_not_installed("callr")
  skip_if(system.file(package = "aisdk.console") == "", "aisdk.console not installed")
  tool <- aisdk::find_tool(aisdk::create_r_introspect_tools(), "r_eval")
  # The refusal marker asserted below proves the subprocess aborted via the
  # AISDK_INSIDE_R_EVAL self-check rather than blocking in the REPL until the
  # timeout fired -- a genuine hang would surface as a timeout message, not
  # this marker. We deliberately do not assert on wall-clock elapsed time,
  # which is unreliable on loaded CRAN build machines (see WRE: "Note that ...
  # you should not test the elapsed time taken").
  out <- tool$run(list(
    code = "library(aisdk.console); do.call(\"console_chat\", list())",
    timeout_secs = 10L
  ))
  expect_match(out, "refused to start inside an r_eval subprocess", fixed = TRUE)
})
