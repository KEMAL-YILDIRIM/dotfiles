-- Lets lazygit (running in a lazygit.nvim floating terminal) hand `edit` and
-- `diff` requests to this Neovim. lazygit calls `request` through
-- `nvim --server %NVIM% --remote-expr`; the lazygit float is then closed and the
-- queued actions run in the window that was active before lazygit opened.
local M = {}

local stop_delay_ms = 100
local poll_interval_ms = 20
local poll_timeout_ms = 3000

local queue = {}
local pending = false

local function find_lazygit_buffer()
  for _, buffer in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_valid(buffer) and vim.bo[buffer].filetype == 'lazygit' and vim.bo[buffer].buftype == 'terminal' then
      return buffer
    end
  end
end

local function job_is_running(buffer)
  local channel = vim.bo[buffer].channel
  return channel > 0 and vim.fn.jobwait({ channel }, 0)[1] == -1
end

--- lazygit.nvim only cleans up when lazygit exits with code 0, so a stopped job
--- leaves its float and buffer behind. Mirror its cleanup here.
local function close_lazygit_buffer(buffer)
  if not vim.api.nvim_buf_is_valid(buffer) then
    return
  end
  for _, window in ipairs(vim.fn.win_findbuf(buffer)) do
    pcall(vim.api.nvim_win_close, window, true)
  end
  pcall(vim.api.nvim_buf_delete, buffer, { force = true })
  LAZYGIT_BUFFER = nil
  LAZYGIT_LOADED = false
  vim.g.lazygit_opened = 0
end

--- Make sure the current window is a normal (non-floating) one.
local function focus_normal_window()
  if vim.api.nvim_win_get_config(0).relative == '' then
    return
  end
  for _, window in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if vim.api.nvim_win_get_config(window).relative == '' then
      vim.api.nvim_set_current_win(window)
      return
    end
  end
end

local actions = {}

function actions.edit(path, line)
  vim.cmd('stopinsert')
  focus_normal_window()
  vim.cmd('edit ' .. vim.fn.fnameescape(path))
  if line and line > 0 then
    local target = math.min(line, vim.api.nvim_buf_line_count(0))
    vim.api.nvim_win_set_cursor(0, { target, 0 })
    vim.cmd('normal! zz')
  end
end

function actions.add_buffer(path)
  vim.cmd('badd ' .. vim.fn.fnameescape(path))
end

function actions.diff(root, relative_path)
  vim.cmd('stopinsert')
  focus_normal_window()
  require('diffview').open { '-C' .. root, '--', relative_path }
end

local function run_queue()
  local requests = queue
  queue = {}
  pending = false
  for _, request in ipairs(requests) do
    local ok, err = pcall(actions[request.action], unpack(request.arguments, 1, request.count))
    if not ok then
      vim.notify('lazygit handoff (' .. request.action .. ') failed: ' .. tostring(err), vim.log.levels.ERROR)
    end
  end
end

local function wait_for_lazygit_exit(buffer)
  local timer = assert(vim.uv.new_timer())
  local waited = 0
  -- Ticks are scheduled onto the main loop, so several can queue up while
  -- Neovim is busy; only the first one that sees lazygit gone may finish.
  local done = false
  timer:start(
    poll_interval_ms,
    poll_interval_ms,
    vim.schedule_wrap(function()
      if done then
        return
      end
      waited = waited + poll_interval_ms
      local finished = not vim.api.nvim_buf_is_valid(buffer) or not job_is_running(buffer)
      if not finished and waited < poll_timeout_ms then
        return
      end
      done = true
      timer:stop()
      if not timer:is_closing() then
        timer:close()
      end
      if not finished then
        vim.notify('lazygit handoff: lazygit did not exit in time', vim.log.levels.WARN)
      end
      -- Give lazygit.nvim's own on_exit cleanup a turn before mirroring it.
      vim.schedule(function()
        close_lazygit_buffer(buffer)
        run_queue()
      end)
    end)
  )
end

--- Called from lazygit through `--remote-expr`. Returns immediately.
---@param action 'edit'|'diff'
function M.request(action, ...)
  if not actions[action] then
    vim.notify('lazygit handoff: unknown action ' .. tostring(action), vim.log.levels.ERROR)
    return 0
  end

  local arguments = { ... }
  local count = select('#', ...)
  local last = queue[#queue]
  if action == 'edit' and last and (last.action == 'edit' or last.action == 'add_buffer') then
    -- Further files from the same request are added as hidden buffers.
    table.insert(queue, { action = 'add_buffer', arguments = arguments, count = 1 })
  else
    table.insert(queue, { action = action, arguments = arguments, count = count })
  end

  if pending then
    return 0
  end
  pending = true

  local buffer = find_lazygit_buffer()
  if not buffer then
    vim.schedule(run_queue)
    return 0
  end

  vim.defer_fn(function()
    if vim.api.nvim_buf_is_valid(buffer) and job_is_running(buffer) then
      pcall(vim.fn.jobstop, vim.bo[buffer].channel)
    end
    wait_for_lazygit_exit(buffer)
  end, stop_delay_ms)
  return 0
end

return M
