-- [[ Basic Keymaps ]]
--  See `:help map.set()`

vim.g.mapleader = " "
local map = vim.keymap

-- reset defaults
map.set("n", "gc", "<NOP>")
map.set("n", "gcc", "<NOP>")

-- Set highlight on search, but clear on pressing CTRL + x in normal mode
vim.o.hlsearch = true
map.set("n", "//", function()
	if vim.v.hlsearch == 1 then
		vim.cmd("nohlsearch")
	end
end, { desc = "Clear search highlight if active" })

-- return to normal mode
map.set({ "i", "x" }, "<C-c>", "<ESC><ESC>", { desc = "Press ESC" })

--  See `:help wincmd` for a list of all window commands
map.set("n", "<C-h>", "<C-w><C-h>", { desc = "Move focus to the left window" })
map.set("n", "<C-l>", "<C-w><C-l>", { desc = "Move focus to the right window" })
map.set("n", "<C-j>", "<C-w><C-j>", { desc = "Move focus to the lower window" })
map.set("n", "<C-k>", "<C-w><C-k>", { desc = "Move focus to the upper window" })

-- indentation while stay in indent mode
map.set("v", "<", "<gv", { desc = "Decrease the indent" })
map.set("v", ">", ">gv", { desc = "Increase the indent" })

-- visual mode > move selected lines
map.set("v", "<M-j>", ":m '>+1<CR>gv=gv", { desc = "Move selected lines down" })
map.set("v", "<M-k>", ":m '<-2<CR>gv=gv", { desc = "Move selected lines up" })

-- keep the cursor in the center of page while navigating page up or down
map.set("n", "<C-d>", "<C-d>zz", { desc = "Page down while keeping cursor at the middle of the page" })
map.set("n", "<C-u>", "<C-u>zz", { desc = "Page down while keeping cursor at the middle of the page" })

-- preserve paste buffer
map.set("x", "<leader>p", [["_dP]], { desc = "Preserve Paste buffer" })

-- coppy to system clipboard so not loose it while navigate between files
map.set({ "n", "v" }, "<leader>y", "<NOP>", { desc = "Copy" })
map.set({ "n", "v" }, "<leader>yy", [["+y]], { desc = "Copy text to system clipboard" })
map.set({ "n", "v" }, "<leader>ya", "ggVGy", { desc = "Copy all on page" })
map.set({ "n", "v" }, "<leader>yp", function()
	local results = {
		vim.fn.expand("%:p"),
		vim.fn.expand("%:h"),
		vim.fn.expand("%:t"),
		vim.fn.expand("%:t:r"),
		vim.fn.expand("%:e"),
	}

	vim.ui.select({
		"1. Absolute: " .. results[1],
		"2. Directory: " .. results[2],
		"3. Filename: " .. results[3],
		"4. Filename only: " .. results[4],
		"5. Extension: " .. results[5],
	}, { prompt = "Choose to copy to clipboard:" }, function(_, index)
		if not index then
			return -- picker cancelled
		end
		local result = results[index]
		vim.fn.setreg("+", result)
		vim.notify("Copied: " .. result)
	end)
end, { desc = "Copy current buffer path to system clipboard" })

-- quickfix
map.set("n", "<leader>qn", "<CMD>:cn<CR>", { noremap = true, desc = "Quickfix Next" })
map.set("n", "<leader>qp", "<CMD>:cp<CR>", { noremap = true, desc = "Quickfix Previous" })
map.set("n", "<leader>qq", function()
	local qf_exists = false
	for _, win in pairs(vim.fn.getwininfo()) do
		if win["quickfix"] == 1 then
			qf_exists = true
		end
	end
	if qf_exists == true then
		vim.cmd("cclose")
		return
	end
	if not vim.tbl_isempty(vim.fn.getqflist()) then
		vim.cmd("copen")
	end
end, { noremap = true, desc = "Quickfix Toggle" })

-- tabs
local function tab_actions()
	local actions = {
		n = "tabnew",
		x = "tabclose",
		a = "tabonly",
		l = "tabnext",
		h = "tabprevious",
		d = "tabnew %",
		[","] = "-tabmove", -- move tab left
		["."] = "+tabmove", -- move tab right
	}

	while true do
		vim.api.nvim_echo({ { "Tab mode: n=new x=close a=only l=next h=prev d=dup ,=move left .=move right (any other key exits)", "ModeMsg" } }, false, {})
		vim.cmd("redraw")

		local ok, key = pcall(vim.fn.getcharstr)
		if not ok then
			break -- interrupted (e.g. <C-c>)
		end

		local cmd = actions[key]
		if cmd then
			-- keep the mode active on errors (e.g. moving past first/last tab), but show them
			local success, error_message = pcall(vim.cmd, cmd)
			if not success then
				vim.notify("Tab mode: " .. tostring(error_message), vim.log.levels.WARN)
			end
		else
			break -- any other key exits
		end
	end

	vim.api.nvim_echo({ { "Tab mode exited", "ModeMsg" } }, false, {})
end

map.set("n", "tm", tab_actions, { desc = "Tab Mode" })
map.set("n", "tn", "<CMD>tabnew<CR>", { desc = "Tab open New" }) -- open new tab
map.set("n", "tc", "<CMD>tabc<CR>", { desc = "Tab close Current" }) -- close current tab
map.set("n", "to", "<CMD>tabo<CR>", { desc = "Tab close All but this" }) -- close current tab
map.set("n", "tl", "<CMD>tabn<CR>", { desc = "Tab Next" }) --  go to next tab
map.set("n", "th", "<CMD>tabp<CR>", { desc = "Tab Previous" }) --  go to previous tab
map.set("n", "t,", "<CMD>-tabmove<CR>", { desc = "Tab move left" }) --  move current tab one position left
map.set("n", "t.", "<CMD>+tabmove<CR>", { desc = "Tab move right" }) --  move current tab one position right
map.set("n", "td", "<CMD>tabnew %<CR>", { desc = "Tab Duplicate current buffer in new tab" })
-- TODO: implement a proper "go to previously visited tab" (needs a TabLeave autocmd to track history)
-- map.set("n", "tt", "<CMD>g:lasttat <CR>", { desc = "Tab open last used Tab" })
map.set("n", "t", "<NOP>", { desc = "Tab" })

-- buffers
map.set("n", "<leader>b", "<NOP>", { desc = "Buffer" })
map.set("n", "<leader>bo", ":%bd|e#<CR>", { desc = "Buffer close all but One" })
map.set("n", "<leader>bn", ":bn<CR>", { desc = "Next Buffer" })
map.set("n", "<leader>bp", ":bp<CR>", { desc = "Previous Buffer" })
map.set({ "n", "v" }, "<leader>bs", ":cd %:h<CR>", { desc = "Buffer Set path to current " })

-- save and quit
map.set("n", "<leader>s", "<NOP>", { desc = "Save" })
map.set("n", "<leader>sf", "<CMD>:w<CR>", { noremap = true, desc = "Save File" })
map.set("n", "<leader>sa", "<CMD>:wa<CR>", { noremap = true, desc = "Save All buffers" })
map.set("n", "<leader>so", "<CMD>:w<CR><cmd>:so<cr>", { noremap = true, desc = "Save and Source out" })
map.set("n", "<leader>sw", "<CMD>:wqa<CR>", { noremap = true, desc = "Save all and Quit" })
map.set("n", "<leader>sq", "<CMD>:qa!<CR>", { noremap = true, desc = "Quit all without saving" })
map.set("n", "Q", "<NOP>", { desc = "No map for Q" })

-- session
vim.keymap.set("n", "<leader>sd", function()
	require("persistence").load()
end, { desc = "load the session for the current directory" })
vim.keymap.set("n", "<leader>ss", function()
	require("persistence").select()
end, { desc = "select a session to load" })
vim.keymap.set("n", "<leader>sl", function()
	require("persistence").load({ last = true })
end, { desc = "load the last session" })
