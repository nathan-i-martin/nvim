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
vim.keymap.set("n","<C-p>", telescope.find_files, {})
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

local bbye = require("barbar.bbye")

-- Adds ALT-n-DELETE mappings for deleting tabs
for i = 1, 10 do
    vim.keymap.set("n", "<A-" .. i .. ">", function()
        vim.cmd("BufferGoto " .. i)
    end, { noremap = true, silent = true })
end


local function refresh_picker()
    local new_buffers = {}

    for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
        if vim.api.nvim_buf_is_valid(bufnr)
            and vim.fn.buflisted(bufnr) == 1 then

            local name = vim.api.nvim_buf_get_name(bufnr)
            local display = name ~= ""
                and vim.fn.fnamemodify(name, ":~:.")
                or "[No Name]"

            table.insert(new_buffers, {
                name = name,
                display = display,
                bufnr = bufnr,
            })
        end
    end

    require("telescope.pickers").new({}, {
        prompt_title = "Search Open Buffers",
        finder = require("telescope.finders").new_table({
            results = new_buffers,
            entry_maker = function(entry)
                return {
                    value = entry,
                    display = entry.display,
                    ordinal = entry.name ~= ""
                        and entry.name
                        or entry.display,
                    bufnr = entry.bufnr,
                }
            end,
        }),
        sorter = require("telescope.config").values.generic_sorter({}),

        attach_mappings = function(prompt_bufnr, map)

            local function select_buffer()
                local selection = action_state.get_selected_entry()
                if not selection then return end

                actions.close(prompt_bufnr)
                vim.api.nvim_set_current_buf(selection.bufnr)
            end

            local function delete_buffer()
                local selection = action_state.get_selected_entry()
                if not selection then return end

                local bufnr = selection.bufnr
                local buffers = vim.api.nvim_list_bufs()
                local current_index

                for i, b in ipairs(buffers) do
                    if b == bufnr then
                        current_index = i
                        break
                    end
                end

                -- Find the next listed buffer, preferring the one after this buffer
                local next_buffer

                if current_index then
                    for i = current_index + 1, #buffers do
                        if vim.api.nvim_buf_is_valid(buffers[i])
                            and vim.fn.buflisted(buffers[i]) == 1
                            and buffers[i] ~= bufnr then
                            next_buffer = buffers[i]
                            break
                        end
                    end

                    -- If no next buffer exists, use the previous one
                    if not next_buffer then
                        for i = current_index - 1, 1, -1 do
                            if vim.api.nvim_buf_is_valid(buffers[i])
                                and vim.fn.buflisted(buffers[i]) == 1
                                and buffers[i] ~= bufnr then
                                next_buffer = buffers[i]
                                break
                            end
                        end
                    end
                end

                -- Switch away before deleting the current buffer
                if bufnr == vim.api.nvim_get_current_buf() and next_buffer then
                    vim.api.nvim_set_current_buf(next_buffer)
                end

                vim.api.nvim_buf_delete(bufnr, { force = true })

                actions.close(prompt_bufnr)

                if next_buffer then
                    vim.schedule(refresh_picker)
                else
                    vim.schedule(function()
                        vim.cmd("Neotree")
                    end)
                end
            end


            map("i", "<CR>", select_buffer)
            map("n", "<CR>", select_buffer)

            map("i", "<Del>", delete_buffer)
            map("n", "<Del>", delete_buffer)

            return true
        end,
    }):find()
end

vim.keymap.set("n", "<A-=>", refresh_picker, {
    noremap = true,
    silent = true,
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

