# Neovim Configuration

Personal Neovim configuration based on kickstart-modular.nvim. Windows-based setup.

## Project Structure

```
nvim/
├── init.lua              # Entry point - loads core modules
├── lua/
│   ├── options.lua       # Vim options (line numbers, folds, clipboard, etc.)
│   ├── keymap.lua        # Core keymaps (leader=Space)
│   ├── commands.lua      # Autocommands
│   ├── utils.lua         # Utility functions
│   ├── lazy-plugins.lua  # Lazy.nvim plugin manager setup
│   ├── plugins/          # Plugin configurations (auto-imported by Lazy)
│   │   ├── lsp/          # LSP-related configs (servers, keymaps, capabilities)
│   │   ├── debug/        # DAP configurations (C#, Lua, UI)
│   │   └── *.lua         # Individual plugin configs
│   └── snippets/         # Custom snippets (lua, cs, js)
```

## Plugin Manager

Uses **lazy.nvim** with modular imports from `lua/plugins/`. Plugins are automatically loaded from the plugins directory.

## Language Support

LSP servers configured in `lua/plugins/lsp/servers.lua`:
- **C#**: roslyn_ls (Roslyn LSP)
- **TypeScript/JavaScript**: ts_ls
- **Lua**: lua_ls
- **Python**: pyright
- **Rust**: rust_analyzer
- **XML**: lemminx

Debug adapters in `lua/plugins/debug/`:
- C# debugging
- Lua debugging

## Code Style (Lua)

Enforced via StyLua (`.stylua.toml`):
- **Indent**: 2 spaces
- **Line width**: 160 characters
- **Quotes**: Single preferred
- **Line endings**: Unix
- **Call parentheses**: None (no parens for single string/table args)

## Key Conventions

- **Leader key**: Space
- **Window navigation**: `<C-h/j/k/l>`
- **Tab operations**: `t` prefix (`tn`, `tc`, `tl`, `th`, `td`, `tm`)
- **Buffer operations**: `<leader>b` prefix
- **Save operations**: `<leader>s` prefix
- **Quickfix**: `<leader>q` prefix
- **Copy to clipboard**: `<leader>y` prefix

## When Editing This Config

1. Follow existing patterns in similar files
2. Use 2-space indentation, single quotes where possible
3. Place new plugins in `lua/plugins/` as separate files
4. LSP servers go in `lua/plugins/lsp/servers.lua`
5. Debug configs go in `lua/plugins/debug/`
6. Custom snippets go in `lua/snippets/`
7. Keep descriptions concise in keymap definitions

## Testing Changes

After making changes:
1. Save the file (`:w`)
2. Source if needed (`:so` for lua files)
3. Or restart Neovim
4. Check `:Lazy` for plugin status
5. Check `:checkhealth` for issues

## Session Learnings
<!-- Learnings captured by /learn command -->

### 2026-12-09
- **A lazy.nvim spec with `opts` and a custom `config` function ignores
  `opts`** unless `config` calls `setup(opts)` itself. markview ran on its
  defaults this way, so its `preview` settings never applied.
- **markview.nvim needs `conceallevel = 3`** and sets it when it attaches.
  Forcing level 1 (once done in a `BufEnter` autocommand) leaves one column
  per concealed markup run, which misaligns rendered tables.
- **markview heading styles use a whole-line highlight** (`line_hl_group`,
  default priority 4096), whose text colour overrides other plugins' inline
  highlights at any priority. conductor's `## You` uses a line highlight at
  priority 4500 to stay green.
- **markview skips `nofile` buffers** unless `preview.condition` returns
  `true` for them; conductor's chat logs and session browser are allow-listed
  by buffer name. markview redraws only on the buffer's own `TextChanged` /
  `CursorMoved`, so a buffer rewritten from another window may need an
  explicit redraw.
- **Testing a worktree of this config**: lazy.nvim imports specs from the real
  config directory, so `-u <worktree>/init.lua` still loads the main config.
  Test changed behaviour with `nvim --clean` plus only the needed plugin on
  the runtime path, prepended from Lua (`vim.opt.rtp:prepend`): `set rtp^=`
  breaks on the space in the home path. markview does not render headlessly.

### 2026-12-22
- **markview.nvim was replaced by render-markdown.nvim.** markview stops
  rendering a table once it reaches 90% of a wrapping window's width
  (`renderers/markdown.lua`), and skips tables left of a sideways-scrolled
  window, so wide tables in conductor's wrapping chat windows stayed raw.
  render-markdown wraps the cells of rows that do not fit
  (`pipe_table.wrap`). The 2026-12-09 notes above describe markview.
- **render-markdown also redraws only on the current buffer's events**; a
  forced `require('render-markdown').render { buf = buffer }` skips its
  debounce and runs on the next event loop tick. Check attachment with
  `require('render-markdown.core.manager').attached(buffer)`.
- **render-markdown's heading background is an inline highlight** (priority
  4096), so conductor's `## You` line highlight keeps its green text on the
  heading band.
- **render-markdown renders headlessly**, unlike markview. With `nvim -l`,
  run `runtime! plugin/render-markdown.lua` after prepending it to the
  runtime path, and read colours with `vim.api.nvim__inspect_cell`.
