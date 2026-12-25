return {
  "sindrets/diffview.nvim",
  config = function(_, opts)
    require("diffview").setup(opts)

    local FilePanel = require("diffview.scene.views.diff.file_panel").FilePanel
    local update_components = FilePanel.update_components

    -- Keep directory folds when Git refreshes and rebuilds the file trees.
    function FilePanel:update_components()
      self.saved_directory_folds = self.saved_directory_folds or {}

      if self.components then
        self.components.comp:deep_some(function(component)
          local directory = component.context
          if directory and type(directory.collapsed) == "boolean" then
            local key = directory.kind .. ":" .. directory.path
            self.saved_directory_folds[key] = directory.collapsed
          end
        end)
      end

      update_components(self)

      self.components.comp:deep_some(function(component)
        local directory = component.context
        if directory and type(directory.collapsed) == "boolean" then
          local key = directory.kind .. ":" .. directory.path
          local collapsed = self.saved_directory_folds[key]
          if collapsed ~= nil then directory.collapsed = collapsed end
        end
      end)
    end
  end,
}
