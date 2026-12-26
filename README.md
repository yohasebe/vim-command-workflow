# Vim Command Alfred Workflow

**An Alfred workflow to search a Vim cheat sheet and** ***type commands***

This workflow searches a cheat sheet of more than 400 Vim commands and types the selected one into the frontmost application running Vim, Neovim, etc.

The descriptions build on the multilingual [vim-cheat-sheet](https://github.com/rtorr/vim-cheat-sheet) project.

<img src='https://github.com/yohasebe/vim-command-workflow/blob/main/media/screenshot-01.png?raw=true' width="700" />

## Requirements

- [Alfred](https://www.alfredapp.com/) 5 or later
- [Alfred Powerpack](https://www.alfredapp.com/shop/)

## Installation

1. Download [vim-command.alfredworkflow](https://github.com/yohasebe/vim-command-workflow/raw/main/vim-command.alfredworkflow).
2. Double-click the file to import it into Alfred.
3. Set up a hotkey if you like (`⌃⌥⌘V` for instance).

Typing commands needs Alfred to be allowed in System Settings > Privacy & Security > Accessibility.

## Usage

Type `vimc` in Alfred, or press the hotkey, and enter one or more words. Descriptions, categories and the commands themselves are searched, in English and in the selected language.

| Key | Action |
| --- | --- |
| `↩` | Type the command (can be changed in the settings) |
| `⌘↩` | Copy the command |
| `⌥↩` | Show the command in Large Type |
| `⌃↩` | Open the command's page in the Neovim help |
| `⇧` or `⌘Y` | Preview the help page |

- A complete `:` command, such as `:wq`, is run at once. For a command with a part to fill in, such as `:e[dit] {file}`, typing stops where that part begins.
- Commands for visual mode and insert mode are typed as they are. All others are preceded by `Esc`, except for the `q` that stops recording a macro.
- Regular expression items are typed as text, without `Esc`.
- Commands that only Neovim has are shown in Large Type until they are turned on in the settings.
- `{n}|` and `{n}gt` start with a number of your choice, so they are copied instead of typed.
- Copying gives the notation of the list, such as `:e[dit] {file}`.

<img src='https://github.com/yohasebe/vim-command-workflow/blob/main/media/screencast-01.gif?raw=true' width="800" />

Type `vimc-web` (the keyword followed by `-web`) to open the [Vim cheat sheet](https://vim.rtorr.com) in the selected language.

## Settings

Open the workflow in Alfred and press **Configure Workflow…**

| Setting | Description |
| --- | --- |
| Keyword | The keyword to start a search (default: `vimc`) |
| Language | The language of the descriptions, one of 42 (default: English). Those without a translation are shown in English |
| Enter key | Type, type and show in Large Type, copy, or show in Large Type |
| Neovim | Type commands that only Neovim has (default: off). In Vim, some of them change the text |
| Input source | Switch to a Latin input source before typing, so that a Japanese, Chinese or Korean input method does not take the keys. The input source stays switched |

### Updating from 0.1

The variables `type` and `show` and the `set locale` keyword are replaced by these settings. If you had set `type` to `false`, choose **Show in Large Type** for the Enter key. The code for Burmese is now `my`.

## Development

The commands are listed in `data/commands.txt`. The scripts need Ruby and Neovim.

```
ruby scripts/compile.rb                  # build workflow/compiled
test/run.sh                              # run every command in Neovim
ruby scripts/pack_workflow.rb --write    # build vim-command.alfredworkflow
```

`pack_workflow.rb` compares `workflow/` with the folder named by `ALFRED_WORKFLOW_DIR`.

## Author

Yoichiro Hasebe (<yohasebe@gmail.com>)
