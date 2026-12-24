# aisdk.console (development version)

* The built-in console agent now shows R plots in Positron's Plots pane
  during chat. Plotting code continues to run in an isolated R process.

# aisdk.console 0.1.0

* Initial release: the interactive terminal chat console extracted from the
  `aisdk` core package.
* `console_chat()` interactive REPL with streaming output, slash commands
  (`/model`, `/inspect`, `/fork`, `/reset`, ...), the clean/inspect/debug
  view modes, status bar, tool timeline, and inspector overlay.
* `create_console_agent()` / `create_console_tools()` built-in terminal
  agent (minimal and legacy profiles) with shell, file, and R tools running
  in the aisdk sandbox.
* Session event log and branching UI backed by the core
  `aisdk::session_append_event()` family; persona state and the project
  extension runtime (`.aisdk/extensions/`).
* Integrates with core seams: publishes the app state via the
  `aisdk.console_app_state` option so core tool logging feeds the console
  timeline, and reuses `aisdk::resolve_console_startup_model()` /
  `aisdk::prompt_console_provider_profile()` for model setup.
