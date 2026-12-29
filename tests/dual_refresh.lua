-- Run from the plugin root: nvim --headless -u NONE -i NONE -n -l tests/dual_refresh.lua
vim.opt.runtimepath:prepend(vim.fn.getcwd())
local gitgraph = require('gitgraph')
local dual = require('gitgraph.draw_dual')
local selected, range
gitgraph.setup({
  hooks = {
    on_select_commit = function(commit)
      selected = commit.hash
    end,
    on_select_range_commit = function(from, to)
      range = { from.hash, to.hash }
    end,
  },
})

local function press(keys)
  vim.api.nvim_feedkeys(vim.keycode(keys), 'mx', false)
end

local function check_selection(first, second)
  local lines = vim.api.nvim_buf_get_lines(dual.text_buf, 0, 3, false)
  assert(lines[1]:find(first, 1, true) and lines[3]:find(second, 1, true), 'unexpected displayed history')
  for _, win in ipairs({ dual.graph_win, dual.text_win }) do
    vim.api.nvim_set_current_win(win)
    selected, range = nil, nil
    press('gg<CR>')
    assert(selected == first, ('expected %s, selected %s'):format(first, tostring(selected)))
    press('ggV2j<CR>')
    assert(vim.deep_equal(range, { second, first }), 'wrong range: ' .. vim.inspect(range))
  end
end

-- Reveal the newest commit on refresh without changing the repository.
local hashes = vim.fn.systemlist('git log --date-order -3 --format=%h')
assert(#hashes == 3, 'test requires three commits')
local args = { skip = 1, max_count = 3 }
gitgraph.draw_dual({}, args)
check_selection(hashes[2], hashes[3])
args.skip = nil
press('<C-l>')
check_selection(hashes[1], hashes[2])
