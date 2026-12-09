local baseWorkPath = '~/OneDrive/Dokumanlar/Obsidian'

return {
  { 'nanotee/luv-vimdocs', lazy = true },
  { 'milisims/nvim-luaref', lazy = true },
  {
    'epwalsh/obsidian.nvim',
    version = '*', -- recommended, use latest release instead of latest commit
    lazy = true,
    ft = 'markdown',
    -- Replace the above line with this if you only want to load obsidian.nvim for markdown files in your vault:
    -- event = {
    --   -- If you want to use the home shortcut '~' here you need to call 'vim.fn.expand'.
    --   -- E.g. "BufReadPre " .. vim.fn.expand "~" .. "/my-vault/**.md"
    --   "BufReadPre path/to/my-vault/**.md",
    --   "BufNewFile path/to/my-vault/**.md",
    -- },
    dependencies = {
      'nvim-lua/plenary.nvim',
    },
    config = function()
      local keymaps = function()
        -- Obsidian
        vim.keymap.set('n', '<leader>oc', "<cmd>lua require('obsidian').util.toggle_checkbox()<CR>", { desc = 'Obsidian Check Checkbox' })
        vim.keymap.set('n', '<leader>ot', '<cmd>ObsidianTemplate<CR>', { desc = 'Insert Obsidian Template' })
        vim.keymap.set('n', '<leader>oo', '<cmd>ObsidianOpen<CR>', { desc = 'Open in Obsidian App' })
        vim.keymap.set('n', '<leader>ob', '<cmd>ObsidianBacklinks<CR>', { desc = 'Show ObsidianBacklinks' })
        vim.keymap.set('n', '<leader>ol', '<cmd>ObsidianLinks<CR>', { desc = 'Show ObsidianLinks' })
        vim.keymap.set('n', '<leader>on', '<cmd>ObsidianNew<CR>', { desc = 'Create New Note' })
        vim.keymap.set('n', '<leader>oq', '<cmd>ObsidianQuickSwitch<CR>', { desc = 'Quick Switch' })
      end

      local options = {
        workspaces = {
          {
            name = 'personal',
            path = baseWorkPath .. '/personal',
          },
          {
            name = 'work',
            path = baseWorkPath .. '/work',
          },
        },

        completion = {
          blink = true,
          -- nvim_cmp = true,
          min_chars = 2,
        },

        new_notes_location = 'current_dir',

        -- markview.nvim renders markdown; obsidian's own UI layer would add a
        -- second set of conceals/extmarks and throw off table alignment.
        ui = { enable = false },

        wiki_link_func = function(opts)
          if opts.id == nil then
            return string.format('[[%s]]', opts.label)
          elseif opts.label ~= opts.id then
            return string.format('[[%s|%s]]', opts.id, opts.label)
          else
            return string.format('[[%s]]', opts.id)
          end
        end,

        mappings = {
          -- "Obsidian follow"
          ['<leader>op'] = {
            action = function()
              return require('obsidian').util.gf_passthrough()
            end,
            opts = { noremap = false, expr = true, buffer = true, desc = 'Obsidian follow Path' },
          },
        },

        note_frontmatter_func = function(note)
          -- This is equivalent to the default frontmatter function.
          local out = { id = note.id, aliases = note.aliases, tags = note.tags, area = '', project = '' }

          -- `note.metadata` contains any manually added fields in the frontmatter.
          -- So here we just make sure those fields are kept in the frontmatter.
          if note.metadata ~= nil and not vim.tbl_isempty(note.metadata) then
            for k, v in pairs(note.metadata) do
              out[k] = v
            end
          end
          return out
        end,

        note_id_func = function(title)
          -- Create note IDs in a Zettelkasten format with a timestamp and a suffix.
          -- In this case a note with the title 'My new note' will be given an ID that looks
          -- like '1657296016-my-new-note', and therefore the file name '1657296016-my-new-note.md'
          local suffix = ''
          if title ~= nil then
            -- If title is given, transform it into valid file name.
            suffix = title:gsub(' ', '-'):gsub('[^A-Za-z0-9-]', ''):lower()
          else
            -- If title is nil, just add 4 random uppercase letters to the suffix.
            for _ = 1, 4 do
              suffix = suffix .. string.char(math.random(65, 90))
            end
          end
          return tostring(os.time()) .. '-' .. suffix
        end,

        templates = {
          subdir = 'templates',
          date_format = '%Y-%m-%d-%a',
          time_format = '%H:%M',
          tags = '',
        },
      }

      local obsidian = require 'obsidian'
      obsidian.setup(options)

      keymaps()
    end,
  },
  {
    'OXY2DEV/markview.nvim',
    ft = { 'markdown', 'codecompanion' }, -- If you decide to lazy-load anyway
    init = function()
      -- conductor.nvim replaces the whole buffer of its chat logs and session
      -- browser pane on every update, which deletes all markview decorations.
      -- markview's own redraw cannot keep up: it only fires for the current
      -- buffer, and its 150 ms debounce restarts on every change, so while a
      -- reply streams (a rewrite every ~60 ms) it never fires and raw markdown
      -- flickers. Redraw on conductor's own event instead, in the same event
      -- loop tick (before the screen updates), merging rewrites within a tick.
      local pending = {}
      vim.api.nvim_create_autocmd('User', {
        desc = 'Redraw markview after conductor rewrites a buffer',
        group = vim.api.nvim_create_augroup('markview-conductor-redraw', { clear = true }),
        pattern = 'ConductorContentChanged',
        callback = function(event)
          local buffer = event.data and event.data.buf
          if not buffer or pending[buffer] then
            return
          end
          pending[buffer] = true
          vim.schedule(function()
            pending[buffer] = nil
            if not package.loaded['markview'] or not vim.api.nvim_buf_is_valid(buffer) then
              return
            end
            local ok, attached = pcall(function()
              return require('markview.state').buf_attached(buffer)
            end)
            if ok and attached then
              require('markview').render(buffer)
            end
          end)
        end,
      })
    end,
    opts = {
      preview = {
        filetypes = { 'markdown', 'codecompanion' },
        ignore_buftypes = { 'nofile', 'acwrite' },
        condition = function(bufnr)
          -- Render conductor.nvim chat logs and the session browser's content
          -- pane despite their nofile buftype (not the browser's list buffer).
          local name = vim.api.nvim_buf_get_name(bufnr)
          if name:match '^conductor://chat/' or name == 'conductor://browser' then
            return true
          end
          return nil -- fall back to filetypes/ignore_buftypes checks
        end,
      },
    },
    config = function(_, opts)
      require('markview').setup(opts)
      vim.keymap.set('n', '<leader>om', '<CMD>Markview splitToggle<CR>', { desc = '[M]arkdown Split and Toggle' })
    end,
  },
}
