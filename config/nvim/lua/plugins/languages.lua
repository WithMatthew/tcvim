local portable = require("config.portable")

-- Neovim has already resolved the .editorconfig sections for this buffer.
local function has_editorconfig_indent(buf)
  local rules = vim.b[buf].editorconfig
  return type(rules) == "table" and (rules.indent_size or rules.indent_style or rules.tab_width)
end

return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        clangd = {
          mason = false,
          root_markers = {
            ".clangd",
            "compile_commands.json",
            "compile_flags.txt",
            "CMakePresets.json",
            "CMakeLists.txt",
            ".git",
          },
          cmd = {
            "clangd-msvc.cmd",
            "--log=error",
            "--background-index",
            "--clang-tidy",
            "--header-insertion=iwyu",
            "--completion-style=detailed",
            "--function-arg-placeholders",
            "--fallback-style=Google",
            -- Allow clangd to discover the installed MinGW toolchain when a project uses it.
            "--query-driver=" .. portable.msys("clang.exe") .. "," .. portable.msys("clang++.exe"),
          },
        },
        pyright = {
          before_init = function(_, config)
            local root = config.root_dir or vim.uv.cwd()
            config.settings = config.settings or {}
            config.settings.python = config.settings.python or {}
            config.settings.python.pythonPath = portable.python(root)
          end,
          settings = {
            pyright = { disableOrganizeImports = true },
            python = {
              analysis = {
                autoImportCompletions = true,
                autoSearchPaths = true,
                useLibraryCodeForTypes = true,
                diagnosticMode = "openFilesOnly",
                typeCheckingMode = "basic",
              },
            },
          },
        },
        slangd = {
          filetypes = { "hlsl", "shaderslang" },
          root_markers = { "slangdconfig.json", "CMakePresets.json", "CMakeLists.txt", ".git" },
          settings = {
            slang = {
              inlayHints = { deducedTypes = true, parameterNames = true },
            },
          },
        },
        glsl_analyzer = {
          enabled = false,
        },
        shader_language_server = {
          mason = false,
          cmd = {
            portable.tools("shader-language-server", "shader-language-server.exe"),
            "--stdio",
            "--glsl",
            "--config",
            vim.json.encode({ glsl = { targetClient = "None", spirvVersion = "None" } }),
          },
          filetypes = { "glsl" },
          root_markers = { "CMakePresets.json", "CMakeLists.txt", ".git" },
        },
      },
    },
  },
  {
    "stevearc/conform.nvim",
    opts = {
      formatters_by_ft = {
        c = { "clang-format" },
        cpp = { "clang-format" },
        hlsl = { "clang-format" },
        shaderslang = { "clang-format" },
        glsl = { "clang-format" },
        python = { "ruff_format" },
        cmake = { "cmake_format" },
      },
      formatters = {
        cmake_format = {
          -- cmake-format reads stdin and searches for its config from its working directory.
          cwd = function(_, ctx)
            return ctx.dirname
          end,
          append_args = function(_, ctx)
            if not has_editorconfig_indent(ctx.buf) then
              return {}
            end
            local opt = vim.bo[ctx.buf]
            -- cmake-format uses a single width for indentation and literal tabs.
            local use_tabs = not opt.expandtab and opt.tabstop == ctx.shiftwidth
            return { "--tab-size", tostring(ctx.shiftwidth), "--use-tabchars", tostring(use_tabs) }
          end,
        },
        ["clang-format"] = {
          command = portable.msys("clang-format.exe"),
          prepend_args = function(_, ctx)
            local style = "file"
            if has_editorconfig_indent(ctx.buf) then
              local opt = vim.bo[ctx.buf]
              style = ("{BasedOnStyle: InheritParentConfig, IndentWidth: %d, TabWidth: %d, UseTab: %s}"):format(
                ctx.shiftwidth,
                opt.tabstop,
                opt.expandtab and "Never" or "ForIndentation"
              )
            end
            return { "--style=" .. style, "--fallback-style=Google" }
          end,
        },
      },
    },
  },
  {
    "nvim-treesitter/nvim-treesitter",
    opts = { ensure_installed = { "hlsl", "glsl" } },
  },
  {
    -- blink.cmp already shows signature help; noice would open a second, full-doc popup.
    "folke/noice.nvim",
    opts = {
      lsp = { signature = { auto_open = { enabled = false } } },
      -- Manual hover (K) stays available but should not cover the whole window.
      views = { hover = { size = { max_height = 15, max_width = 80 } } },
    },
  },
  {
    "saghen/blink.cmp",
    opts = {
      -- Compact signature: parameter list only, docs are one hover (K) away. <C-k> toggles it.
      signature = {
        enabled = true,
        window = { show_documentation = false, max_height = 4, max_width = 80 },
      },
      completion = {
        -- <C-space> toggles the docs, <C-b>/<C-f> scroll them.
        documentation = {
          auto_show = true,
          auto_show_delay_ms = 250,
          window = { max_height = 12, max_width = 60, desired_min_height = 6 },
        },
      },
    },
  },
}
