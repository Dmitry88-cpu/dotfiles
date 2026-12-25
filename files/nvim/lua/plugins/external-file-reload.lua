return {
  {
    "AstroNvim/astrocore",
    opts = function(_, opts)
      vim.opt.autoread = true
      local timer = assert((vim.uv or vim.loop).new_timer())
      timer:start(1000, 1000, vim.schedule_wrap(function()
        if vim.fn.getcmdwintype() ~= "" or vim.api.nvim_get_mode().mode ~= "n" then return end
        for _, buffer in ipairs(vim.api.nvim_list_bufs()) do
          if vim.api.nvim_buf_is_loaded(buffer)
            and vim.bo[buffer].buftype == ""
            and not vim.bo[buffer].modified
            and vim.fn.filereadable(vim.api.nvim_buf_get_name(buffer)) == 1 then
            vim.cmd("silent checktime " .. buffer)
          end
        end
      end))
      vim.api.nvim_create_autocmd("VimLeavePre", {
        once = true,
        callback = function()
          timer:stop()
          timer:close()
        end,
      })
      return opts
    end,
  },
}
