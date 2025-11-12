return {
    "mfussenegger/nvim-jdtls",
    ft = { "java" },
    config = function()
        local jdtls = require("jdtls")
        local project_root = require("jdtls.setup").find_root({ "gradlew", "pom.xml", ".git" })
        local workspace_dir = vim.fn.stdpath("data") .. "/jdtls-workspace/" .. vim.fn.fnamemodify(project_root, ":p:h:t")

        local config = {
            cmd = { "jdtls", "-data", workspace_dir },
            root_dir = project_root,
            capabilities = require("cmp_nvim_lsp").default_capabilities(),
        }

        jdtls.start_or_attach(config)

        jdtls.setup_dap({ hotcodereplace = "auto" })
        jdtls.setup.add_commands()
    end,
}

