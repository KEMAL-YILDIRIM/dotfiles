return {

  { -- lualine
    'nvim-lualine/lualine.nvim',
    event = 'UIEnter',
    dependencies = { 'nvim-tree/nvim-web-devicons' },
    config = function()
      local lualine = require 'lualine'
      -- local  options = {theme = 'palenight'}
      -- local  options = {theme = 'ayu_mirage'}
      -- Chat log buffers show their session folder (and its git branch)
      -- instead of `conductor://chat/<id>`.
      local function filename()
        return {
          'filename',
          path = 2,
          fmt = function(name)
            local cwd = vim.b.conductor_cwd
            if not cwd then
              return name
            end
            local branch = vim.b.conductor_git_branch
            return branch and (cwd .. '  ' .. branch) or cwd
          end,
        }
      end
      local defaults = {
        options = {
          theme = 'nightfly',
        },
        extensions = { 'conductor_input' },
        sections = {
          lualine_c = { filename() },
        },
        -- Same component when unfocused, so the folder stays while typing in the prompt.
        inactive_sections = {
          lualine_c = { filename() },
          lualine_x = { 'location' },
        },
      }
      lualine.setup(defaults)
    end,
  },
}
