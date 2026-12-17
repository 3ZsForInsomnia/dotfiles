local g = vim.g
local cmd = require("helpers").k_cmd
local keymap = require("helpers").k

local h = "<leader>h"
local k = function(command)
  return "lua require('kulala')." .. command .. "()"
end

local function select_kulala_env()
  local git_root = vim.fs.root(0, ".git")
  if not git_root then
    vim.notify("Not in a git repository", vim.log.levels.WARN)
    return
  end

  local env_file = git_root .. "/.http/http-client.env.json"
  if vim.fn.filereadable(env_file) ~= 1 then
    vim.notify("No .http/http-client.env.json found at project root", vim.log.levels.WARN)
    return
  end

  local content = vim.fn.readfile(env_file)
  local decoded = vim.json.decode(table.concat(content, "\n"))

  local is_env_key = function(key)
    return not vim.startswith(key, "$")
  end

  local env_names = vim.iter(vim.tbl_keys(decoded)):filter(is_env_key):totable()
  table.sort(env_names)

  vim.ui.select(env_names, { prompt = "Select Kulala environment" }, function(choice)
    if choice then
      require("kulala").set_selected_env(choice)
    end
  end)
end

local function split_env_var(var, sep)
  local str = os.getenv(var)
  if not str then
    return {}
  end
  local t = {}
  for s in string.gmatch(str, "([^" .. sep .. "]+)") do
    table.insert(t, s)
  end
  return t
end

return {
  {
    "mistweaverco/kulala.nvim",
    ft = { "http", "rest", "gql", "graphql" },
    submodules = false,
    opts = {
      kulala_core = {
        download_url = "https://github.com/mistweaverco/kulala-core/releases/download/%s/%s",
      },
      ui = {
        split_direction = "horizontal",
      },
    },
    keys = {
      cmd({
        key = h .. "a",
        action = "enew<cr><cmd>set filetype=http",
        desc = "Open new HTTP buffer",
      }),
      cmd({
        key = h .. "A",
        action = k("scratchpad"),
        desc = "Open http scratchpad",
      }),
      cmd({
        key = h .. "C",
        action = k("close"),
        desc = "Close http scratchpad",
      }),
      cmd({
        key = h .. "t",
        action = k("toggle_view"),
        desc = "Toggle headers/body",
      }),
      cmd({
        key = h .. "s",
        action = k("show_stats"),
        desc = "Show stats",
      }),
      cmd({
        key = h .. "e",
        action = k("download_graphql_schema"),
        desc = "Download Gql Schema",
      }),
      cmd({
        key = h .. "c",
        action = k("run"),
        desc = "Run HTTP request",
      }),
      cmd({
        key = h .. "i",
        action = k("inspect"),
        desc = "Inspect HTTP request",
      }),
      cmd({
        key = h .. "p",
        action = k("jump_prev"),
        desc = "Jump to previous request",
      }),
      cmd({
        key = h .. "n",
        action = k("jump_next"),
        desc = "Jump to next request",
      }),
      cmd({
        key = h .. "r",
        action = k("replay"),
        desc = "Replay HTTP request",
      }),
      keymap({
        key = h .. "E",
        action = select_kulala_env,
        desc = "Select Kulala environment",
      }),
    },
  },
  {
    "yoshio15/vim-trello",
    cmd = "VimTrello",
    config = function()
      g.vimTrelloApiKey = os.getenv("TRELLO_API_KEY")
      g.vimTrelloToken = os.getenv("TRELLO_API_TOKEN")
    end,
  },
  {
    -- dir = "~/src/jira-ai",
    "3ZsForInsomnia/jira-ai",
    event = "VeryLazy",
    config = true,
    opts = {
      log_level = "INFO",
      picker = "snacks",
      jira_projects = split_env_var("JIRA_PROJECTS", ","),
      jira_base_url = os.getenv("JIRA_BASE_URL"),
      jira_email_address = os.getenv("JIRA_EMAIL_ADDRESS"),
      jira_api_token = os.getenv("JIRA_API_TOKEN"),
    },
  },
  {
    "ramilito/kubectl.nvim",
    dependencies = "saghen/blink.download",
    lazy = true,
    config = true,
    keys = {
      cmd({
        key = "<leader>ko",
        action = "lua require('kubectl').open()",
        desc = "Open kubectl buffer",
      }),
      cmd({
        key = "<leader>kc",
        action = "lua require('kubectl').close()",
        desc = "Close kubectl buffer",
      }),
      cmd({
        key = "<leader>kt",
        action = "lua require('kubectl').toggle()",
        desc = "Toggle kubectl buffer",
      }),
    },
  },
  {
    "numToStr/Comment.nvim",
    config = true,
    event = "VeryLazy",
  },
  {
    "liuchengxu/vista.vim",
    cmd = "Vista",
    config = function()
      g.vista_default_executive = "nvim_lsp"
      g.vista_sidebar_position = "vertical topleft"
      g.vista_sidebar_width = 35
    end,
  },
  {
    "mbbill/undotree",
    cmd = "UndotreeToggle",
    keys = {
      cmd({
        key = "<leader>uu",
        action = "UndotreeToggle",
        desc = "Toggle UndoTree",
      }),
    },
  },
  {
    "lewis6991/hover.nvim",
    event = "VeryLazy",
    config = function()
      return {
        init = function()
          require("hover.providers.lsp")
          require("hover.providers.gh")
          require("hover.providers.jira")
          require("hover.providers.dictionary")
          require("hover.providers.dap")
          require("hover.providers.fold_preview")
          require("hover.providers.diagnostic")
          require("hover.providers.man")
          require("hover.providers.gh_user")
        end,

        preview_opts = {
          border = "single",
          width = 50,
        },
        preview_window = true,
        title = true,
      }
    end,
    keys = {
      cmd({
        key = "<C-k>",
        action = "lua require('hover').hover()",
        desc = "Hover",
      }),
      cmd({
        key = "<C-h>",
        action = "lua require('hover').hover_switch('next')",
        desc = "Hover next",
      }),
      cmd({
        key = "<C-l>",
        action = "lua require('hover').hover_switch('previous')",
        desc = "Hover prev",
      }),
      cmd({
        key = "<M-f>",
        action = "lua require('hover').hover_select()",
        desc = "Hover select",
      }),
    },
  },
  {
    "m4xshen/hardtime.nvim",
    event = "VeryLazy",
    opts = {
      -- The "" filetype is for `nofile`, which is used by VimTrello
      disabled_filetypes = {
        "netrw",
        "lazy",
        "mason",
        "neo-tree",
        "noice",
        "trouble",
        "dbui",
        "vista_kind",
        "dbout",
        "chatgpt-input",
        "copilot-chat",
        "NeogitPopup",
        "codecompanion",
        "octo",
        "snacks_notif_history",
        "k8s_pod_logs",
      },
      max_count = 4,
      restricted_keys = {
        ["w"] = { "n", "x" },
        ["b"] = { "n", "x" },
      },
      hints = {
        ["0w"] = {
          message = function()
            return "Use ^ instead of 0w"
          end,
          length = 2,
        },
        ["wh"] = {
          message = function()
            return "Use e instead of wh"
          end,
          length = 2,
        },
      },
    },
  },
  {
    "MeanderingProgrammer/render-markdown.nvim",
    ft = { "markdown", "codecompanion" },
    opts = {
      preset = "obsidian",
      filetypes = { "markdown", "codecompanion" },
      debounce = 250,
      completions = {
        blink = { enabled = true },
        lsp = { enabled = true },
      },
    },
  },
  {
    "HakonHarnes/img-clip.nvim",
    event = "VeryLazy",
    opts = {
      filetypes = {
        codecompanion = {
          prompt_for_file_name = false,
          template = "[Image]($FILE_PATH)",
          use_absolute_path = true,
        },
      },
    },
    keys = {
      cmd({
        key = "<leader>zp",
        action = "PasteImage",
        desc = "Paste image form clipboard into buffer",
      }),
    },
  },
  {
    "kawre/leetcode.nvim",
    -- Loads only for `nvim leetcode.nvim` (the plugin's documented entry point) or :Leet
    lazy = vim.fn.argv(0, -1) ~= "leetcode.nvim",
    cmd = "Leet",
    build = ":TSUpdate html",
    dependencies = {
      "nvim-lua/plenary.nvim",
      "MunifTanjim/nui.nvim",
    },
    opts = {
      lang = "typescript",
    },
  },
  {
    "relf108/nvim-unstack",
    version = "*",
    lazy = true,
    cmd = { "NvimUnstack", "UnstackFromClipboard" },
    opts = {
      showsigns = true,
      mapkey = false,
    },
    keys = {
      keymap({
        key = "<leader>zt",
        action = ":'<,'>NvimUnstack",
        desc = "Explore stacktrace from visual selection",
      }),
      cmd({
        key = "<leader>zT",
        action = "UnstackFromClipboard",
        desc = "Explore stacktrace from clipboard",
      }),
    },
  },
  {
    "DamianVCechov/hexview.nvim",
    config = true,
    cmd = { "Hex", "HexSet", "UnHex" },
  },
  {
    "razak17/tailwind-fold.nvim",
    ft = { "html", "javascriptreact", "typescriptreact", "vue", "svelte", "astro" },
    config = true,
    dependencies = { "nvim-treesitter/nvim-treesitter" },
  },
  -- {
  --   "gregorias/nvim-surround-wk",
  --   config = true,
  -- },
}
