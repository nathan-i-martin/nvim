vim.g.mapleader = " "

vim.opt.clipboard = "unnamedplus"

-- Adds <ALT> - Moving lines.
vim.keymap.set("n", "<A-k>", ":m .-2<CR>==") -- Move line up in Normal mode
vim.keymap.set("n", "<A-j>", ":m .+1<CR>==") -- Move line down in Normal mode
vim.keymap.set("v", "<A-k>", ":m '<-2<CR>gv=gv") -- Move selection up in Visual mode
vim.keymap.set("v", "<A-j>", ":m '>+1<CR>gv=gv") -- Move selection down in Visual mode

vim.keymap.set("n", "<A-Down>", ":m .+1<CR>==") -- Move line down in Normal mode
vim.keymap.set("n", "<A-Up>", ":m .-2<CR>==") -- Move line up in Normal mode
vim.keymap.set("v", "<A-Down>", ":m '>+1<CR>gv=gv") -- Move selection down in Visual mode
vim.keymap.set("v", "<A-Up>", ":m '<-2<CR>gv=gv") -- Move selection up in Visual mode

-- Adds line jumping by quantities of n
local QUANTITY_TO_JUMP = 7
local function move_lines(direction)
    local delta = direction == "down" and QUANTITY_TO_JUMP or -QUANTITY_TO_JUMP
    local current_line = vim.fn.line(".")
    local target_line = math.max(1, math.min(vim.fn.line("$"), current_line + delta))
    local current_col = vim.fn.col(".")

    local mode = vim.fn.mode()

    if mode == "n" then
        -- Normal mode: just move the cursor
        vim.api.nvim_win_set_cursor(0, { target_line, current_col - 1 })

    elseif mode == "i" then
        vim.cmd("stopinsert")
        vim.api.nvim_win_set_cursor(0, { target_line, current_col - 1 })
        vim.defer_fn(function()
            vim.cmd("startinsert")
        end, 20) -- 20ms delay

    elseif mode:match("[vV]") then
        -- Visual mode: move the cursor and extend selection
        local move_cmd = direction == "down" and "10j" or "10k"
        vim.cmd("normal! " .. move_cmd)
    end
end
vim.keymap.set({ "n", "i", "v" }, "<C-Up>", function() move_lines("up") end, { silent = true })
vim.keymap.set({ "n", "i", "v" }, "<C-Down>", function() move_lines("down") end, { silent = true })



-- Returns to file directory
vim.keymap.set("n", "<C-d>", ":Neotree filesystem toggle<CR>")

-- Writes buffer to file
vim.keymap.set("n", "<C-s>", vim.cmd.write)
vim.keymap.set("i", "<C-s>", vim.cmd.write)

-- Telescope key bindings
local telescope = require("telescope.builtin")
vim.keymap.set("n","<C-f>", telescope.live_grep, {})

-- Git
vim.keymap.set("n","<leader>gs", vim.cmd.Git)

-- Delete whole words
vim.keymap.set("i", "<C-h>", "<C-w>", { noremap = true })
vim.keymap.set("i", "<C-Del>", "<Right><Esc>vwh<Del><Esc>i", { noremap = true }) -- Very specifically adds CTRL+Delete behaviour as many platforms handle it

-- Add CTRL mappings instead of forcing w or b
vim.keymap.set("n", "<C-h>", "b", { noremap = true, silent = true })
vim.keymap.set("n", "<C-l>", "w", { noremap = true, silent = true })
vim.keymap.set("n", "<C-Left>", "b", { noremap = true, silent = true })
vim.keymap.set("n", "<C-Right>", "w", { noremap = true, silent = true })

-- Fuzzy search Barbar buffers with Telescope
-- Function to get only Barbar-managed buffers
local actions = require("telescope.actions")
local action_state = require("telescope.actions.state")

-- Adds ALT-n-DELETE mappings for deleting tabs
for i = 1, 10 do
    vim.keymap.set("n", "<A-" .. i .. ">", function()
        vim.cmd("BufferGoto " .. i)
    end, { noremap = true, silent = true })
end




local pickers = require("telescope.pickers")
local finders = require("telescope.finders")
local conf = require("telescope.config").values
local make_entry = require("telescope.make_entry")

local function get_buffer_finder()
    local buffers = {}

    for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
        if vim.api.nvim_buf_is_valid(bufnr)
            and vim.fn.buflisted(bufnr) == 1 then

            local name = vim.api.nvim_buf_get_name(bufnr)
            local display = name ~= ""
                and vim.fn.fnamemodify(name, ":~:.")
                or "[No Name]"

            table.insert(buffers, {
                name = name,
                display = display,
                bufnr = bufnr,
            })
        end
    end

    return finders.new_table({
        results = buffers,
        entry_maker = function(entry)
            return {
                value = entry,
                display = entry.display,
                ordinal = entry.name ~= ""
                    and entry.name
                    or entry.display,
                bufnr = entry.bufnr,
                path = entry.name,
            }
        end,
    })
end

local function get_file_finder()
    local command

    if vim.fn.executable("rg") == 1 then
        command = {
            "rg",
            "--files",
            "--color",
            "never",
        }
    elseif vim.fn.executable("fd") == 1 then
        command = {
            "fd",
            "--type",
            "f",
            "--color",
            "never",
        }
    else
        command = {
            "find",
            ".",
            "-type",
            "f",
        }
    end

    return finders.new_oneshot_job(command, {
        cwd = vim.fn.getcwd(),
        entry_maker = make_entry.gen_from_file({}),
    })
end

local function refresh_picker()
    local mode = "buffers"

    pickers.new({}, {
        prompt_title = "Buffers / Files",
        finder = get_buffer_finder(),
        sorter = conf.generic_sorter({}),
        previewer = conf.file_previewer({}),

        on_input_filter_cb = function(prompt)
            local new_mode = prompt == ""
                and "buffers"
                or "files"

            if new_mode == mode then
                return {}
            end

            mode = new_mode

            if mode == "buffers" then
                return {
                    updated_finder = get_buffer_finder(),
                }
            else
                return {
                    updated_finder = get_file_finder(),
                }
            end
        end,

        attach_mappings = function(prompt_bufnr, map)

            local function select_entry()
                local selection = action_state.get_selected_entry()
                if not selection then return end

                actions.close(prompt_bufnr)

                if selection.bufnr then
                    vim.api.nvim_set_current_buf(selection.bufnr)
                elseif selection.path then
                    vim.cmd.edit(vim.fn.fnameescape(selection.path))
                end
            end

            local function delete_buffer()
                if mode ~= "buffers" then return end

                local picker = action_state.get_current_picker(prompt_bufnr)

                picker:delete_selection(function(entry)
                    if not entry or not entry.bufnr then
                        return false
                    end

                    vim.api.nvim_buf_delete(entry.bufnr, {
                        force = true,
                    })

                    return true
                end)
            end

            map("i", "<CR>", select_entry)
            map("n", "<CR>", select_entry)

            map("i", "<Del>", delete_buffer)
            map("n", "<Del>", delete_buffer)

            return true
        end,
    }):find()
end

vim.keymap.set("n", "<C-p>", refresh_picker, {
    noremap = true,
    silent = true,
    desc = "Search Buffers and Files",
})





-- Toggle Terminal
vim.keymap.set("n", "<C-t>", "<cmd>ToggleTerm<CR>", { noremap = true, silent = true })
vim.keymap.set("t", "<C-t>", "<cmd>ToggleTerm<CR>", { noremap = true, silent = true })
vim.keymap.set("t", "<Esc>", "<C-c><CR>exit<CR>", { noremap = true, silent = true }) -- Totally shuts down the terminal instance

-- Go to definition
vim.keymap.set("n", "<CR>", function()
    local clients = vim.lsp.get_clients()
    if clients and #clients > 0 then
        vim.lsp.buf.definition()
    else
        print("No active LSP servers")
    end
end, { noremap = true, silent = true })

-- Suggest fixes on error. If there's no error, instead show code docs.
local _border = "rounded"

local function bordered_hover(_opts)
    _opts = _opts or {}
    return vim.lsp.buf.hover(vim.tbl_deep_extend("force", _opts, {
        border = _border
    }))
end

local function bordered_code_action(_opts)
    _opts = _opts or {}
    return vim.lsp.buf.code_action(vim.tbl_deep_extend("force", _opts, {
        border = _border,
        context = { only = { "quickfix" } } -- Ensure only error fixes appear
    }))
end

vim.keymap.set("n", "<Tab>", function()
    local diagnostics = vim.diagnostic.get(vim.api.nvim_get_current_buf())

    bordered_hover({ focusable = false }) -- Show hover first

    if #diagnostics > 0 then
        vim.defer_fn(function()
            bordered_code_action({})
        end, 100) -- Delay slightly to ensure hover shows first
    end
end, { noremap = true, silent = true })

