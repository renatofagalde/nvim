-- AI commit messages via the local `claude` CLI (Claude Code).
-- Pipes the staged diff to `claude -p` and opens a prefilled gitcommit buffer
-- so you review/edit before committing. No API key required.
--
-- Usage:  :AICommit   or   <leader>gm  (after `git add`).
--   In the message buffer:  <CR> = commit, q = cancel.

local M = {}

local PROMPT = table.concat({
  "You generate a git commit message from the staged diff piped on stdin.",
  "Rules:",
  "- Use Conventional Commits: `type(scope): summary`",
  "  (feat, fix, chore, refactor, docs, test, perf, build, ci).",
  "- Subject in ENGLISH, imperative mood, <= 72 characters, no trailing period.",
  "- Optionally add a blank line then a short body (wrapped ~72 cols)",
  "  explaining what changed and why.",
  "- Output ONLY the raw commit message: no markdown, no code fences,",
  "  no quotes, no preamble, no explanation.",
  "- Do NOT add Co-authored-by or any attribution/footer lines.",
}, "\n")

local function notify(msg, level)
  vim.notify(msg, level or vim.log.levels.INFO, { title = "AI Commit" })
end

local function strip_fences(s)
  s = vim.trim(s or "")
  s = s:gsub("^```%w*%s*\n", ""):gsub("\n```%s*$", "")
  return vim.trim(s)
end

local function do_commit(message)
  vim.system(
    { "git", "commit", "-F", "-" },
    { stdin = message, text = true },
    function(res)
      vim.schedule(function()
        if res.code ~= 0 then
          notify("git commit failed:\n" .. vim.trim((res.stderr or "") .. (res.stdout or "")), vim.log.levels.ERROR)
          return
        end
        local subject = vim.split(message, "\n", { plain = true })[1] or ""
        notify("Committed: " .. subject)
      end)
    end
  )
end

local function open_commit_buffer(message)
  local header = {
    "# <CR> = commit   |   q = cancel   |   lines starting with # are ignored",
    "",
  }
  local body = vim.split(message, "\n", { plain = true })
  local lines = vim.list_extend(vim.deepcopy(header), body)

  vim.cmd("botright new")
  local buf = vim.api.nvim_get_current_buf()
  vim.bo[buf].buftype = "nofile"
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].swapfile = false
  vim.bo[buf].filetype = "gitcommit"
  pcall(vim.api.nvim_buf_set_name, buf, "AI-Commit-Message")
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.api.nvim_win_set_height(0, math.min(#lines + 2, 22))
  -- put cursor on the subject line
  pcall(vim.api.nvim_win_set_cursor, 0, { #header + 1, 0 })

  local function finish()
    local content = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
    local kept = {}
    for _, l in ipairs(content) do
      if not l:match("^#") then
        kept[#kept + 1] = l
      end
    end
    local final = vim.trim(table.concat(kept, "\n"))
    if final == "" then
      notify("Empty message — commit aborted", vim.log.levels.WARN)
      return
    end
    vim.cmd("bwipeout!")
    do_commit(final)
  end

  vim.keymap.set("n", "<CR>", finish, { buffer = buf, desc = "Confirm commit" })
  vim.keymap.set("n", "q", "<cmd>bwipeout!<cr>", { buffer = buf, desc = "Cancel commit" })
end

function M.generate()
  local inside = vim.fn.system({ "git", "rev-parse", "--is-inside-work-tree" })
  if vim.v.shell_error ~= 0 then
    notify("Not inside a git repository", vim.log.levels.ERROR)
    return
  end

  local diff = vim.fn.system({ "git", "diff", "--staged" })
  if vim.trim(diff) == "" then
    notify("No staged changes. Run `git add` first.", vim.log.levels.WARN)
    return
  end

  if vim.fn.executable("claude") == 0 then
    notify("`claude` CLI not found in PATH", vim.log.levels.ERROR)
    return
  end

  notify("Generating commit message with Claude…")
  vim.system(
    { "claude", "-p", PROMPT, "--permission-mode", "plan" },
    { stdin = diff, text = true },
    function(res)
      vim.schedule(function()
        if res.code ~= 0 then
          notify("claude failed:\n" .. vim.trim(res.stderr or ""), vim.log.levels.ERROR)
          return
        end
        local msg = strip_fences(res.stdout)
        if msg == "" then
          notify("Claude returned an empty message", vim.log.levels.ERROR)
          return
        end
        open_commit_buffer(msg)
      end)
    end
  )
end

function M.setup()
  vim.api.nvim_create_user_command("AICommit", M.generate, { desc = "Generate commit message with Claude" })
  vim.keymap.set("n", "<leader>gm", M.generate, { desc = "AI commit message (Claude)" })
end

return M
