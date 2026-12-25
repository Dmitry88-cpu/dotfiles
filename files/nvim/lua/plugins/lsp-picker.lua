return {
  "AstroNvim/astrolsp",
  opts = function(_, opts)
    opts.mappings.n.gd = {
      function() require("snacks").picker.lsp_definitions() end,
      desc = "Find definitions",
      cond = "textDocument/definition",
    }

    local references = {
      function() require("snacks").picker.lsp_references() end,
      desc = "Find references",
      cond = "textDocument/references",
    }
    opts.mappings.n.grr = references
    opts.mappings.n["<Leader>lR"] = references
  end,
}
