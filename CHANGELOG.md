# Changelog

## 0.2.0

- Added about 170 commands, including text objects, folds, settings and Neovim defaults
- Added 11 languages, for a total of 42
- Added searches in the selected language as well as in English
- Added copying (`⌘↩`), Large Type (`⌥↩`) and the Neovim help (`⌃↩`) for every command
- Added settings for the keyword, language and Enter key to Configure Workflow, in place of `set locale`; set the Enter key again if `type` or `show` was changed
- Added a setting for commands that only Neovim has, which are not typed by default
- Added switching to a Latin input source before typing
- Changed `vimc-web` to open the cheat sheet in the default browser
- Changed the hotkey to be unset at installation
- Changed the requirement to Alfred 5 or later
- Fixed commands that typed the wrong keys, including `C`, `=iB`, `"xy`, `"xp`, `"+y` and `"+p`
- Changed the `sudo tee` command to work with file names that contain spaces
- Fixed visual mode and insert mode commands that left the mode before being typed
