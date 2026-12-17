local v = vim

local custom_fname = require("lualine.components.filename"):extend()
local highlight = require("lualine.highlight")
local default_status_colors = { saved = "#228B22", modified = "#C70039" }

function custom_fname:init(options)
  custom_fname.super.init(self, options)
  self.status_colors = {
    saved = highlight.create_component_highlight_group({
      bg = default_status_colors.saved,
    }, "filename_status_saved", self.options),
    modified = highlight.create_component_highlight_group({
      bg = default_status_colors.modified,
    }, "filename_status_modified", self.options),
  }
  if self.options.color == nil then
    self.options.color = ""
  end
end

function custom_fname:update_status()
  local data = custom_fname.super.update_status(self)
  data = highlight.component_format_highlight(v.bo.modified and self.status_colors.modified or self.status_colors.saved)
    .. data
  return data
end

local gitSignsForFile = function()
  local gitsigns = v.b.gitsigns_status_dict
  if gitsigns then
    return {
      added = gitsigns.added or 0,
      modified = gitsigns.changed or 0,
      removed = gitsigns.removed or 0,
    }
  end
end

return {
  {
    "nvim-lualine/lualine.nvim",
    event = "VeryLazy",
    dependencies = {
      "catppuccin/nvim",
    },
    config = function()
      local lualine_opts = {
        options = {
          theme = "catppuccin-nvim",
          icons_enabled = true,
          component_separators = { left = "", right = "" },
          section_separators = { left = "", right = "" },
          disabled_filetypes = { statusline = {}, winbar = {} },
          ignore_focus = {},
          always_divide_middle = true,
          globalstatus = true,
          refresh = {
            statusline = 100,
            tabline = 1000,
            winbar = 250,
            events = {
              "WinEnter",
              "BufEnter",
              "BufWritePost",
              "SessionLoadPost",
              "FileChangedShellPost",
              "VimResized",
              "Filetype",
              "CursorHold",
              "CursorHoldI",
              "ModeChanged",
            },
          },
        },
        sections = {
          lualine_a = {
            { "b:gitsigns_head", color = { fg = "#000000" } },
          },
          lualine_b = {
            {
              "diagnostics",
              always_visible = true,
              update_in_insert = true,
              sources = {
                "nvim_lsp",
                "nvim_diagnostic",
                "nvim_workspace_diagnostic",
              },
            },
          },
          lualine_c = {
            { "filename", new_file_status = true, path = 1 },
          },
          lualine_x = {
            {
              require("noice").api.statusline.mode.get,
              cond = require("noice").api.statusline.mode.has,
              color = { fg = "#ff9e64" },
            },
          },
          lualine_y = { "progress" },
          lualine_z = {
            { "location", separator = { right = "" }, left_padding = 2 },
          },
        },
        winbar = {
          lualine_a = {},
          lualine_b = {
            { "diagnostics", update_in_insert = true },
            { "diff", source = gitSignsForFile },
          },
          lualine_c = { "navic" },
          lualine_z = {
            {
              "buffers",
              "searchcount",
              maxcount = 999,
              timeout = 500,
            },
          },
        },
        inactive_winbar = {},
        extensions = { "neo-tree", "quickfix", "nvim-dap-ui" },
      }

      local function overseer_component()
        local overseer = require("overseer")
        return {
          "overseer",
          label = "",
          colored = true,
          symbols = {
            [overseer.STATUS.FAILURE] = "✗ ",
            [overseer.STATUS.CANCELED] = "⊘ ",
            [overseer.STATUS.SUCCESS] = "✓ ",
            [overseer.STATUS.RUNNING] = "⟳ ",
          },
          unique = false,
        }
      end

      -- Overseer's task status is in the statusline only once overseer has loaded:
      -- requiring it here would make lazy.nvim load it just for this. When it's
      -- already loaded, the component goes in before the one setup call.
      if package.loaded["overseer"] then
        table.insert(lualine_opts.sections.lualine_x, 1, overseer_component())
      else
        v.api.nvim_create_autocmd("User", {
          pattern = "LazyLoad",
          callback = function(event)
            if event.data ~= "overseer.nvim" then
              return
            end

            local config = require("lualine").get_config()
            table.insert(config.sections.lualine_x, 1, overseer_component())
            require("lualine").setup(config)
            return true -- removes this autocmd
          end,
        })
      end

      require("lualine").setup(lualine_opts)
    end,
  },
}

--
--
-- Old project-level git status polling code
--
--

--
-- Git module for getting git info per file and project as I like
--

-- local icons = require("lazyvim.config").icons
-- local M = {}

-- M.handle = nil
-- M.timer = v.loop.new_timer()
-- M.statusValues = { fileCount = 0, addCount = 0, delCount = 0, untracked = 0 }
-- M.isInsideARepo = nil
--
-- M.isInRepo = function()
--   if M.isInsideARepo ~= nil then
--     return M.isInsideARepo
--   end
--
--   M.handle = io.popen([[
--     if GPATH=`git rev-parse --show-toplevel --quiet 2>/dev/null`; then
--       echo "repo: $GPATH"
--     fi
--   ]])
--
--   local raw = M.handle:read("*a")
--   local repo = string.len(raw) > 0
--
--   M.isInsideARepo = repo
--
--   return repo
-- end

-- M.gitStatus = {
--   filesTouched = function()
--     return icons.kinds.File .. " " .. M.statusValues.fileCount
--   end,
--   modified = function()
--     return icons.git.added .. M.statusValues.addCount
--   end,
--   removed = function()
--     return icons.git.removed .. M.statusValues.delCount
--   end,
--   untracked = function()
--     return icons.kind.Module .. " " .. M.statusValues.untracked
--   end,
-- }

-- M.gitStatusForRepo = function()
--   if not M.isInRepo() then
--     M.statusValues = {
--       fileCount = "N/A",
--       addCount = "N/A",
--       delCount = "N/A",
--       untracked = "N/A",
--     }
--     return
--   end
--
--   vim.system({
--     "sh",
--     "-c",
--     [[
--       git diff --shortstat;
--       echo "SEPARATOR";
--       git ls-files --others --exclude-standard | wc -l
--     ]],
--   }, {}, function(result)
--     if result.code == 0 then
--       local output = result.stdout
--       local parts = v.split(output, "SEPARATOR")
--       local statusText = parts[1] or ""
--       local untracked = v.trim(parts[2] or "0")
--
--       local fileCount = string.match(statusText, "(%d+) file") or "0"
--       local addCount = string.match(statusText, "(%d+) inser") or "0"
--       local delCount = string.match(statusText, "(%d+) del") or "0"
--
--       M.statusValues = {
--         fileCount = fileCount,
--         addCount = addCount,
--         delCount = delCount,
--         untracked = untracked,
--       }
--     else
--       -- Fallback on error
--       M.statusValues = {
--         fileCount = "ERR",
--         addCount = "ERR",
--         delCount = "ERR",
--         untracked = "ERR",
--       }
--     end
--   end)
-- end

--
-- Old Lualine to initiate project-level git status polling
--

-- vim.defer_fn(function()
--   M.isInsideARepo = M.isInRepo()
--   if not M.isInsideARepo then
--     return
--   end
--
--   M.gitStatusForRepo()
--   M.timer:start(10000, 10000, function()
--     M.gitStatusForRepo()
--   end)
-- end, 5000)

--
-- Old Lualine status lualine_b items
--

-- {
--   M.gitStatus.untracked,
--   cond = function()
--     return M.isInRepo()
--   end,
--   color = { fg = "#74b2ff" },
--   separator = "",
-- },
-- {
--   M.gitStatus.filesTouched,
--   cond = function()
--     return M.isInRepo()
--   end,
--   color = { fg = "#e3c78a" },
--   separator = "",
-- },
-- {
--   M.gitStatus.modified,
--   cond = function()
--     return M.isInRepo()
--   end,
--   color = { fg = "#36c692" },
--   separator = "",
-- },
-- {
--   M.gitStatus.removed,
--   cond = function()
--     return M.isInRepo()
--   end,
--   color = { fg = "#ff5454" },
-- },
