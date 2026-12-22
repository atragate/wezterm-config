-- Reopen the previous tabs, splits and folders when WezTerm starts.
-- Running programs and scrollback are not restored.
local wezterm = require 'wezterm'
local mux = wezterm.mux

local M = {}

local file = os.getenv 'WEZTERM_SESSION_FILE'
  or (wezterm.home_dir .. '/.local/state/wezterm/session.json')
local layouts = {} -- last unzoomed layout of each tab
local last_saved

-- Turn pane rectangles back into the tree of splits that produced them.
local function tree(panes, cwd_of)
  if #panes == 1 then
    return { cwd = cwd_of(panes[1].pane), active = panes[1].is_active }
  end
  for _, axis in ipairs { { 'left', 'width', 'Right' }, { 'top', 'height', 'Bottom' } } do
    local pos, len = axis[1], axis[2]
    local lo, hi = math.huge, 0
    for _, p in ipairs(panes) do
      lo, hi = math.min(lo, p[pos]), math.max(hi, p[pos] + p[len])
    end
    for _, candidate in ipairs(panes) do
      local cut = candidate[pos] + candidate[len]
      local first, second, clean = {}, {}, true
      for _, p in ipairs(panes) do
        if p[pos] + p[len] <= cut then table.insert(first, p)
        elseif p[pos] > cut then table.insert(second, p)
        else clean = false end
      end
      if clean and #first > 0 and #second > 0 then
        return {
          dir = axis[3], size = (hi - cut - 1) / (hi - lo),
          a = tree(first, cwd_of), b = tree(second, cwd_of),
        }
      end
    end
  end
  return { cwd = cwd_of(panes[1].pane), active = true }
end

local function snapshot(cwd_of)
  local windows = {}
  for _, window in ipairs(mux.all_windows()) do
    local saved = { workspace = window:get_workspace(), tabs = {} }
    for _, info in ipairs(window:tabs_with_info()) do
      local id = tostring(info.tab:tab_id())
      local panes = info.tab:panes_with_info()
      local zoomed = false
      for _, p in ipairs(panes) do zoomed = zoomed or p.is_zoomed end
      if not zoomed then layouts[id] = tree(panes, cwd_of) end
      table.insert(saved.tabs, {
        title = info.tab:get_title(), active = info.is_active,
        layout = layouts[id] or tree(panes, cwd_of),
      })
    end
    if #saved.tabs > 0 then table.insert(windows, saved) end
  end
  return windows
end

local function save(cwd_of)
  local windows = snapshot(cwd_of)
  if #windows == 0 then return end
  local text = wezterm.json_encode { windows = windows }
  if text == last_saved then return end
  local out = io.open(file .. '.tmp', 'w')
  if not out then return end
  out:write(text)
  out:close()
  if os.rename(file .. '.tmp', file) then last_saved = text end
end

local function load()
  local input = io.open(file, 'r')
  if not input then return nil end
  local text = input:read '*a'
  input:close()
  local ok, data = pcall(wezterm.json_parse, text)
  if ok and data and data.windows and #data.windows > 0 then return data.windows end
end

-- A saved folder may have been deleted since.
local function existing(dir)
  local handle = dir and io.open(dir, 'r')
  if handle then handle:close() return dir end
  return wezterm.home_dir
end

local function first_cwd(node)
  while node.dir do node = node.a end
  return existing(node.cwd)
end

local function build(pane, node, focus)
  if not node.dir then
    if node.active then focus.pane = pane end
    return
  end
  local other = pane:split { direction = node.dir, size = node.size, cwd = first_cwd(node.b) }
  build(pane, node.a, focus)
  build(other, node.b, focus)
end

local function restore(windows)
  -- Saved windows are merged: one window per workspace, holding all its tabs.
  local first_window, by_workspace = nil, {}
  for _, saved in ipairs(windows) do
    local window, active_tab = by_workspace[saved.workspace], nil
    for _, saved_tab in ipairs(saved.tabs) do
      local args = { cwd = first_cwd(saved_tab.layout) }
      local tab, pane
      if window then
        tab, pane = window:spawn_tab(args)
      else
        args.workspace = saved.workspace
        tab, pane, window = mux.spawn_window(args)
        first_window = first_window or window
        by_workspace[saved.workspace] = window
      end
      if saved_tab.title and saved_tab.title ~= '' then tab:set_title(saved_tab.title) end
      local focus = { pane = pane }
      build(pane, saved_tab.layout, focus)
      focus.pane:activate()
      if saved_tab.active then active_tab = tab end
    end
    if active_tab then active_tab:activate() end
  end
  return first_window
end

-- cwd_of(pane) must return the pane's local folder, or nil.
function M.setup(cwd_of)
  wezterm.on('gui-startup', function(cmd)
    -- Launched to run a specific program: leave the saved session alone.
    if cmd and cmd.args then
      wezterm.GLOBAL.session_off = true
      return
    end
    local windows = load()
    if not windows then return end
    wezterm.GLOBAL.session_off = true -- don't save a half-restored session
    local window = restore(windows)
    -- "Open in Terminal" on a closed WezTerm: add the requested folder too.
    if window and cmd and cmd.cwd then window:spawn_tab { cwd = cmd.cwd } end
    wezterm.GLOBAL.session_off = false
  end)

  wezterm.on('update-status', function()
    if not wezterm.GLOBAL.session_off then save(cwd_of) end
  end)
end

return M
