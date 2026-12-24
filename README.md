# aisdk.console

Interactive terminal chat console for the [aisdk](https://github.com/YuLab-SMU/aisdk) toolkit.

`aisdk.console` is the terminal front end of the aisdk family: an
interactive REPL over the core `ChatSession` execution engine, with
streaming output, slash commands, an inspector overlay with per-turn tool
timelines, paste/clipboard-image handling, session branching, and the
built-in terminal agent (shell, file, and R tools in the aisdk sandbox).

## Installation

```r
# install.packages("remotes")
remotes::install_github("YuLab-SMU/aisdk.console")
```

## Usage

```r
library(aisdk.console)

# Start with the default intelligent terminal agent
console_chat("openai:gpt-4o")

# Simple chat mode without tools
console_chat("openai:gpt-4o", agent = NULL)

# Continue an existing core session
chat <- aisdk::create_chat_session("anthropic:claude-3-5-sonnet-latest")
console_chat(chat)
```

`aisdk::ask_ai()` (and the RStudio addin) collects the recent error context
and opens this console automatically when aisdk.console is installed.

## Plots in Positron

In Positron's R console, ask the built-in agent to “Plot mpg against wt
from mtcars with ggplot2.” The plot appears in **Plots** while the chat
stays open. No local execution permission or file export is needed.

The agent's `r_eval` and legacy `execute_r_code` tools run R in a separate
process. The pane receives PNG previews of up to five recent pages per
tool call. If the code only saves a PNG with `ggsave()` or `png()`, the
console previews the last saved PNG. For other file formats, ask the agent
to also `print(p)` in the same call. Explicitly saved files are kept.

To disable previews, run `options(aisdk.console.positron_plots = FALSE)`
before starting a chat.

## Relationship to aisdk

The core `aisdk` package provides the engine (sessions, streaming, tools,
hooks, sandbox, model setup); this package provides the terminal UI on top
of it, through core's exported extension API only. Model/provider setup is
shared core functionality: `aisdk::resolve_console_startup_model()` and the
`/model` chooser flow work identically for other front ends such as
aisdk.shiny.
