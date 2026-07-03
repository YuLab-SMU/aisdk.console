## R CMD check results

0 errors | 0 warnings | 0 notes

* This is a new release: the interactive terminal console extracted from the
  `aisdk` core package (>= 1.5.0), following the same companion-package
  pattern as aisdk.providers.
* Interactive-only surfaces (`console_chat()`, prompts, clipboard handling)
  are guarded with `interactive()` checks; examples are wrapped in
  `\donttest{}` + `if (interactive())`.
