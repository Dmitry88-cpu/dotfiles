return {
  {
    "AstroNvim/astrocore",
    opts = function()
      -- Work around terminal redraw glitches when synchronized output is used in iTerm2.
      if vim.env.TERM_PROGRAM == "iTerm.app" then vim.opt.termsync = false end
    end,
  },
}
