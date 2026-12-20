return {
    "neovim/nvim-lspconfig",
    dependencies = {
        "stevearc/conform.nvim",
        "williamboman/mason.nvim",
        "williamboman/mason-lspconfig.nvim",
        "hrsh7th/cmp-nvim-lsp",
        "hrsh7th/cmp-buffer",
        "hrsh7th/cmp-path",
        "hrsh7th/cmp-cmdline",
        "hrsh7th/nvim-cmp",
        "L3MON4D3/LuaSnip",
        "saadparwaiz1/cmp_luasnip",
        "j-hui/fidget.nvim",
    },

    config = function()
        -- Formatting
        require("conform").setup({
            formatters_by_ft = {},
        })

        -- Completion
        local cmp = require("cmp")
        local cmp_lsp = require("cmp_nvim_lsp")

        local capabilities = vim.tbl_deep_extend(
            "force",
            vim.lsp.protocol.make_client_capabilities(),
            cmp_lsp.default_capabilities()
        )

        -- UI
        require("fidget").setup({})

        -- Mason
        require("mason").setup()

        require("mason-lspconfig").setup({
            ensure_installed = {
                "gopls",
                "clangd",
                "jdtls",
                "ts_ls",
                "html",
                "cssls",
                "sqls",
                "markdown_oxide",
                "lua_ls",
            },
        })

        vim.o.winborder = "rounded"

        -- Go-specific configuration
        vim.lsp.config("gopls", {
            settings = {
                gopls = {
                    analyses = {
                        unusedparams = true,
                        shadow = true,
                    },
                    staticcheck = true,
                },
            },
        })

        -- Completion behavior
        local cmp_select = {
            behavior = cmp.SelectBehavior.Select,
        }

        cmp.setup({
            enabled = function()
                local context = require("cmp.config.context")

                return not context.in_treesitter_capture("comment")
                    and not context.in_syntax_group("Comment")
            end,

            snippet = {
                expand = function(args)
                    require("luasnip").lsp_expand(args.body)
                end,
            },

            mapping = cmp.mapping.preset.insert({
                ["<C-p>"] = cmp.mapping.select_prev_item(cmp_select),
                ["<C-n>"] = cmp.mapping.select_next_item(cmp_select),
                ["<CR>"] = cmp.mapping.confirm({ select = false }),
                ["<C-y>"] = cmp.mapping.complete(),
            }),

            sources = cmp.config.sources({
                { name = "copilot", group_index = 2 },
                { name = "nvim_lsp" },
                { name = "luasnip" },
            }, {
                { name = "buffer" },
            }),
        })

        -- Diagnostics
        vim.diagnostic.config({
            update_in_insert = true,

            float = {
                focusable = true,
                style = "minimal",
                border = "rounded",
                source = "always",
                header = "",
                prefix = "",
            },

            virtual_text = {
                prefix = "●",
                spacing = 4,
            },
        })
    end,
}

