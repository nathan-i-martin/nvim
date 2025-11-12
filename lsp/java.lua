-- Java
return {
  cmd = { "jdtls" },
  filetypes = { "java" },
  root_dir = require("lspconfig.util").root_pattern("gradlew", "pom.xml", ".git"),
}

