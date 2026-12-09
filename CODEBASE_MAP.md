# Codebase Map
_Last updated: 2026-12-09_

## Architecture Overview

Personal Neovim configuration (kickstart-modular based, Windows). `init.lua`
loads, in order: `options` → `utils` → `keymap` → `lazy-plugins` (lazy.nvim,
imports every spec under `lua/plugins/`) → `commands` (autocommands).
Plugin specs are grouped by concern, one file per area.

## Core Components

| File | Area |
|---|---|
| `lua/plugins/note.lua` | Notes and Markdown: obsidian.nvim (vault commands), markview.nvim (rendering) |
| `lua/plugins/format.lua` | Global tab/wrap/conceal options, conform.nvim formatters (Prettier for Markdown), mini.nvim, vim-sleuth |
| `lua/plugins/conductor.lua` | conductor.nvim, loaded from the local checkout `D:/projects/conductor.nvim`; external WezTerm terminal backend |
| `lua/plugins/statusbar.lua` | lualine; conductor chat buffers show their session folder (`vim.b.conductor_cwd`) |
| `lua/plugins/theme.lua` | catppuccin (palette from Tailwind colours), `:ThemeDim [0-100]`, zen-mode, colorizer |
| `lua/plugins/database.lua` | vim-dadbod-ui; realigns SQL Server result tables |
| `lua/plugins/lsp/`, `lua/plugins/debug/` | LSP servers, debug adapters (C#, Lua) |
| `lua/utils.lua` | `F.get_executable` / `F.get_conform_formatter` (bypass `.cmd` shims on Windows) |

### Markdown rendering stack
- **markview.nvim** renders Markdown. It sets `conceallevel = 3` itself when
  it attaches; nothing else may force the conceal level on Markdown buffers
  (the `conceal-setting` autocommand in `format.lua` skips them).
- **obsidian.nvim** keeps its commands and keymaps, but its UI layer is off
  (`ui = { enable = false }`) so markview is the only renderer.
- `preview.condition` additionally renders conductor.nvim's `nofile` buffers
  `conductor://chat/*` (chat logs) and `conductor://browser` (session browser
  content pane); every other `nofile` buffer stays ignored.
- Markdown buffers use `nowrap` so wide tables keep their columns.
- Prettier (via conform) pads table columns in the file itself.

## Data Flow
[To be documented]

## Key Patterns
- **lazy.nvim `opts` + custom `config`**: a function `config` replaces the
  default `setup(opts)` call, so it must call `require('<plugin>').setup(opts)`
  itself (see markview in `note.lua`).
- **One renderer per buffer**: overlapping conceal/extmark layers (markview and
  obsidian's UI) disagree on widths and break table alignment.

## Recent Changes
- 2026-12-09 Render the conductor session browser content pane with markview (`1bcf0f2`).
- 2026-12-09 Markview tables aligned: stop forcing `conceallevel = 1` on
  Markdown, disable obsidian's UI layer, pass `opts` to markview, `nowrap` for
  Markdown (`7b12324`).
- Put the WezTerm spawn call for conductor on one line (`a0c00e8`).
- lualine shows the conductor session folder in chat statuslines (`decf5a4`).
- catppuccin palette built from real Tailwind colours (`a2ba9f9`); dimmed
  theme colours with `:ThemeDim` (`c60d2c5`).
- 2026-12-09 Initial codebase map created
