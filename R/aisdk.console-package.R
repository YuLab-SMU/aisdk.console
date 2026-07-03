#' aisdk.console: Interactive Terminal Chat Console for the aisdk Toolkit
#'
#' Terminal front end for the aisdk family. The core \pkg{aisdk} package
#' provides the execution engine (sessions, streaming, tools, hooks,
#' sandbox, model setup); this package provides the interactive console UI
#' on top of it: the [console_chat()] REPL, view modes with a status bar and
#' inspector overlay, paste and clipboard-image handling, session branching,
#' personas, a project extension runtime, and the built-in terminal agent
#' ([create_console_agent()] / [create_console_tools()]).
#'
#' @section Core seams used:
#' Integration with core happens only through exported aisdk API:
#' \itemize{
#'   \item the `aisdk.console_app_state` option publishes the app state so
#'     core tool logging feeds the console timeline;
#'   \item `aisdk::resolve_console_startup_model()` and
#'     `aisdk::prompt_console_provider_profile()` back the startup and
#'     `/model` flows;
#'   \item the `aisdk::session_append_event()` family persists session
#'     events and branches;
#'   \item optional siblings (aisdk.channels, aisdk.skills) are reached via
#'     `aisdk::companion_pkg_available()` / `aisdk::companion_pkg_get()`.
#' }
#'
#' @import aisdk
#' @importFrom rlang %||% abort warn
#' @importFrom jsonlite fromJSON toJSON
#' @importFrom digest digest
#' @importFrom stats setNames
#' @importFrom utils capture.output flush.console head str tail
#' @keywords internal
"_PACKAGE"
