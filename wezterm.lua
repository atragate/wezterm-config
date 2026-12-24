-- Adobe Spectrum-inspired dark neutrals with restrained blue interaction accents.
local wezterm = require 'wezterm'
local act = wezterm.action
local config = wezterm.config_builder()
local C = {
  bg = '#1d1d1d', surface = '#252525', raised = '#323232', active = '#3e3e3e',
  text = '#e3e3e3', muted = '#b0b0b0', accent = '#5eaaf7',
  secondary = '#b0b0b0', danger = '#f76d74', success = '#54c790', warning = '#f8bc73',
}

config.font = wezterm.font_with_fallback {
  { family = 'JetBrains Mono', weight = 'Regular' },
  'Symbols Nerd Font Mono',
}
-- Raw request logs can contain arbitrary private-use characters with no glyph.
-- Keep replacement glyphs without interrupting the session with warning popups.
config.warn_about_missing_glyphs = false
config.font_size = 12.0
config.line_height = 1.08
config.initial_cols = 140
config.initial_rows = 34
config.window_padding = { left = 16, right = 16, top = 14, bottom = 12 }
config.window_decorations = 'INTEGRATED_BUTTONS|RESIZE'
config.window_close_confirmation = 'NeverPrompt'
config.integrated_title_button_style = 'Windows'
config.use_fancy_tab_bar = true
config.tab_bar_at_bottom = false
config.hide_tab_bar_if_only_one_tab = false
config.show_new_tab_button_in_tab_bar = true
config.show_tab_index_in_tab_bar = false
config.tab_max_width = 200
config.enable_scroll_bar = true
config.scrollback_lines = 50000
config.default_cursor_style = 'BlinkingBar'
config.cursor_blink_rate = 650
config.cursor_blink_ease_in = 'Constant'
config.cursor_blink_ease_out = 'Constant'
config.audible_bell = 'Disabled'
config.visual_bell = { fade_in_duration_ms = 60, fade_out_duration_ms = 120 }
config.adjust_window_size_when_changing_font_size = false
config.automatically_reload_config = true
config.status_update_interval = 1000
config.animation_fps = 30
config.max_fps = 60
config.inactive_pane_hsb = { saturation = 0.90, brightness = 0.85 }
config.window_background_opacity = 0.95
config.colors = {
  foreground = C.text, background = C.bg,
  cursor_bg = C.accent, cursor_fg = C.bg, cursor_border = C.accent,
  selection_bg = '#214f7a', selection_fg = '#ffffff',
  split = '#555555', scrollbar_thumb = '#666666', visual_bell = '#3e3e3e',
  compose_cursor = C.warning,
  ansi = { '#424242', '#ef767b', '#76bf95', '#e4c47c', '#78aee8', '#b59bd8', '#79bbc4', '#d0d0d0' },
  brights = { '#909090', '#f7969a', '#97d5b0', '#f2d797', '#a0c8f2', '#cbb4e8', '#9ad4db', '#f2f2f2' },
  tab_bar = {
    background = C.surface, inactive_tab_edge = C.surface,
    active_tab = { bg_color = C.active, fg_color = C.accent, intensity = 'Bold' },
    inactive_tab = { bg_color = C.surface, fg_color = C.muted },
    inactive_tab_hover = { bg_color = C.raised, fg_color = C.text },
    new_tab = { bg_color = C.bg, fg_color = C.accent },
    new_tab_hover = { bg_color = C.raised, fg_color = C.accent },
  },
}
config.window_frame = {
  font = wezterm.font { family = 'JetBrains Mono', weight = 'Bold' },
  font_size = 10.5,
  active_titlebar_bg = C.surface, inactive_titlebar_bg = C.surface,
  active_titlebar_fg = C.text, inactive_titlebar_fg = C.muted,
  button_fg = C.muted, button_bg = C.surface,
  button_hover_fg = C.text, button_hover_bg = C.raised,
}
config.command_palette_bg_color = C.surface
config.command_palette_fg_color = C.text
config.command_palette_font_size = 12.0
config.command_palette_rows = 16
config.char_select_bg_color = C.surface
config.char_select_fg_color = C.text
config.pane_select_bg_color = C.surface
config.pane_select_fg_color = C.accent

local function basename(path)
  return tostring(path or ''):gsub('[/\\]+$', ''):match('([^/\\]+)$') or ''
end
local function clean(text)
  return tostring(text or ''):gsub('[%c]', '')
end
local function cwd_path(pane)
  local cwd = pane:get_current_working_dir()
  if not cwd then return nil end
  if type(cwd) == 'userdata' or type(cwd) == 'table' then
    -- Don't pass remote/SSH paths into local apps.
    local host = cwd.host
    if host and host ~= '' and host ~= 'localhost' and host ~= wezterm.hostname() then return nil end
    return cwd.file_path
  end
  return tostring(cwd):match('^file://[^/]*(/.*)$')
end
local function is_home(path)
  return path == wezterm.home_dir or path == '/var' .. wezterm.home_dir
end
local function short_cwd(pane)
  local path = cwd_path(pane)
  if not path then return 'remote' end
  if is_home(path) then return '~' end
  return basename(path)
end
local function segment(text, color, bg)
  return {
    { Background = { Color = bg or C.surface } },
    { Foreground = { Color = color } },
    { Text = ' ' .. wezterm.truncate_right(clean(text), 24) .. ' ' },
  }
end
local function append(target, items)
  for _, item in ipairs(items) do table.insert(target, item) end
end

-- Soft tab colours, assigned automatically in the order tabs are opened.
-- Neighbouring hues are far apart so tabs are easy to tell apart.
local TAB_COLORS = { '#7fb0ff', '#ffab66', '#8edb7f', '#ff8fb8', '#f2d75c', '#bd98ff', '#5fd6d0' }
local RESIZE_DELAY = 5 -- seconds after the last closed tab before the rest widen
local SHELLS = { bash = true, zsh = true, fish = true, sh = true }

local function program_name(path)
  path = tostring(path or '')
  -- Some tools name their program file after a version number; show a readable name.
  if path:find('/claude/versions/', 1, true) then return 'claude' end
  return basename(path)
end

-- A see-through look: mix the tab colour into the tab bar background.
local function tint(color, amount)
  local out = '#'
  for i = 2, 6, 2 do
    local top, base = tonumber(color:sub(i, i + 1), 16), tonumber(C.surface:sub(i, i + 1), 16)
    out = out .. string.format('%02x', math.floor(base + (top - base) * amount + 0.5))
  end
  return out
end

-- Each tab gets its own random icon (Nerd Font glyphs built into WezTerm).
-- Hardware only: nothing that looks like a button, a status or a particular app.
local ICONS = {
  'md_laptop', 'md_desktop_tower', 'md_monitor', 'md_server', 'md_harddisk', 'md_memory',
  'md_chip', 'md_cpu_64_bit', 'md_expansion_card', 'md_usb_flash_drive', 'md_sd', 'md_sim',
  'md_keyboard', 'md_mouse', 'md_headphones', 'md_webcam', 'md_fan', 'md_tablet',
}

wezterm.on('format-tab-title', function(tab, tabs, _, _, hover, max_width)
  local pane = tab.active_pane
  local title = tab.tab_title
  if not title or title == '' then
    local process = program_name(pane.foreground_process_name)
    local folder = ''
    local cwd = pane.current_working_dir
    if cwd then
      local ok, path = pcall(function() return cwd.file_path end)
      if ok and path then
        path = path:gsub('(.)/$', '%1')
        folder = is_home(path) and '~' or basename(path)
        if path == '/' then folder = '/' end
      end
    end
    -- Folder first; name the program only when it isn't just the shell.
    if folder == '' then
      title = process ~= '' and process or 'shell'
    elseif process == '' or SHELLS[process] then
      title = folder
    else
      title = folder .. ' · ' .. process
    end
  end
  local color = TAB_COLORS[tab.tab_id % #TAB_COLORS + 1]
  -- Active: solid colour with dark text. Others: a dimmer fill of their colour.
  local bg = tab.is_active and color or tint(color, hover and 0.55 or 0.38)
  local fg = tab.is_active and '#111111' or '#ffffff'
  -- Stepping by 1 from a random start keeps open tabs from sharing an icon.
  local icon = ICONS[((wezterm.GLOBAL.icon_seed or 0) + tab.tab_id) % #ICONS + 1]
  local label = (wezterm.nerdfonts[icon] or '•') .. '  ' .. clean(title)

  -- Give every tab an equal share of the bar. update-status records its size;
  -- each tab's close button and margins take about 4.15 cells on top. All tabs
  -- get the same width, so the next close button lands under the mouse. Only the
  -- last one takes the leftover cells, which keeps + in the same place.
  local cells = wezterm.GLOBAL['tab_cells_' .. tab.window_id]
  local width = wezterm.column_width(label) + 2
  if cells then
    local count = math.max(#tabs, wezterm.GLOBAL['tab_count_' .. tab.window_id] or 0)
    local text = math.floor(cells - 4.15 * count)
    width = math.floor(text / count) + (tab.tab_index == count - 1 and text % count or 0)
    -- WezTerm cuts a tab off at window / (tabs + 1), less 1.5 cells. Wider text
    -- would be clipped on the right and look off-centre.
    local limit = wezterm.GLOBAL['tab_limit_' .. tab.window_id]
    if limit then width = math.min(width, math.floor(limit / (count + 1) - 4)) end
  end
  width = math.max(6, math.min(width, max_width))
  local room = width - 2
  if wezterm.column_width(label) > room then
    label = wezterm.truncate_right(label, room - 1) .. '…'
  end
  local space = math.max(0, width - wezterm.column_width(label))
  local left = math.floor(space / 2)
  return {
    { Background = { Color = bg } }, { Foreground = { Color = fg } },
    { Attribute = { Intensity = tab.is_active and 'Bold' or 'Normal' } },
    { Text = string.rep(' ', left) .. label .. string.rep(' ', space - left) },
  }
end)

wezterm.on('window-config-reloaded', function(window)
  local overrides = window:get_config_overrides() or {}
  if overrides.window_background_gradient then
    overrides.window_background_gradient = nil
    window:set_config_overrides(overrides)
  end
end)

wezterm.on('update-status', function(window, pane)
  local mode = window:active_key_table()
  if window:leader_is_active() then mode = 'LEADER' end
  -- Left status only shows while a leader/key-table mode is active.
  if not wezterm.GLOBAL.icon_seed then wezterm.GLOBAL.icon_seed = os.time() % 997 end
  local id = window:window_id()
  local open_tabs = #window:mux_window():tabs()
  local held = wezterm.GLOBAL['tab_count_' .. id] or open_tabs
  local before = wezterm.GLOBAL['tab_last_' .. id] or open_tabs
  if open_tabs < before then
    wezterm.GLOBAL['tab_closed_' .. id] = os.time()
  elseif open_tabs > before then
    wezterm.GLOBAL['tab_closed_' .. id] = 0
  end
  wezterm.GLOBAL['tab_last_' .. id] = open_tabs
  local nudge = wezterm.GLOBAL['tab_nudge_' .. id] or 0
  if open_tabs >= held or os.time() - (wezterm.GLOBAL['tab_closed_' .. id] or 0) >= RESIZE_DELAY then
    -- WezTerm redraws the tabs only when a status string changes, so switch
    -- between two invisible ones when tabs are due to widen.
    if open_tabs < held then
      nudge = 1 - nudge
      wezterm.GLOBAL['tab_nudge_' .. id] = nudge
    end
    held = open_tabs
  end
  wezterm.GLOBAL['tab_count_' .. id] = held
  local idle = nudge == 0 and '' or '\x1b[0m'
  window:set_left_status(mode and wezterm.format(segment(string.upper(mode), C.warning, C.bg)) or idle)
  -- Like Windows Terminal: nothing beside the tabs. A workspace name appears
  -- only when you're outside the default one.
  local right = {}
  local workspace = window:active_workspace()
  if workspace ~= 'default' then append(right, segment(workspace, C.secondary)) end
  window:set_right_status(wezterm.format(right))

  -- Room left for tabs, counted in tab-bar font cells.
  local used = 0
  for _, item in ipairs(right) do
    if item.Text then used = used + wezterm.column_width(item.Text) end
  end
  local size = pane:get_dimensions()
  local cell = math.floor(size.pixel_width / size.cols * config.window_frame.font_size / config.font_size)
  -- 185 pixels cover the window buttons and the new-tab button.
  local cells = math.floor((window:get_dimensions().pixel_width - 185) / cell) - used
  local key = 'tab_cells_' .. window:window_id()
  if wezterm.GLOBAL[key] ~= cells then wezterm.GLOBAL[key] = cells end
  -- the whole window, in tab-bar cells
  wezterm.GLOBAL['tab_limit_' .. window:window_id()] = math.floor(window:get_dimensions().pixel_width / cell)
end)

local rename_tab = act.PromptInputLine {
  description = 'Rename this tab (leave blank to restore its automatic title)',
  action = wezterm.action_callback(function(window, _, line)
    if line ~= nil then window:active_tab():set_title(clean(line)) end
  end),
}
local new_workspace = act.PromptInputLine {
  description = 'New workspace name',
  action = wezterm.action_callback(function(window, pane, line)
    if line and line:match('%S') then
      window:perform_action(act.SwitchToWorkspace {
        name = clean(line), spawn = { cwd = cwd_path(pane) },
      }, pane)
    end
  end),
}
local show_workspaces = act.ShowLauncherArgs { flags = 'FUZZY|WORKSPACES' }
local function toggle_focus(window, _)
  local overrides = window:get_config_overrides() or {}
  local focused = not overrides.hide_tab_bar_if_only_one_tab
  overrides.hide_tab_bar_if_only_one_tab = focused
  overrides.enable_scroll_bar = not focused
  overrides.window_background_gradient = nil
  window:set_config_overrides(overrides)
end
local function open_folder(_, pane)
  local path = cwd_path(pane)
  if path then wezterm.open_with(path) end
end
local function export_scrollback(window, pane)
  local text = pane:get_lines_as_text(pane:get_dimensions().scrollback_rows)
  local file = os.tmpname()
  local handle, err = io.open(file, 'w')
  if not handle then
    window:toast_notification('WezTerm', 'Unable to export scrollback: ' .. tostring(err), nil, 4000)
    return
  end
  handle:write(text); handle:close()
  wezterm.open_with(file)
end
local function dev_layout(window, pane)
  -- Always create a fresh tab; don't rearrange running jobs.
  local tab, editor = window:mux_window():spawn_tab { cwd = cwd_path(pane) }
  tab:set_title('DEV')
  local side = editor:split { direction = 'Right', size = 0.32 }
  side:split { direction = 'Bottom', size = 0.5 }
  editor:activate()
end

config.launch_menu = {
  { label = 'BASH // login shell', args = { '/bin/bash', '-l' } },
  { label = 'FISH // interactive shell', args = { '/bin/fish', '-l' } },
  { label = 'SYSTEM // btop monitor', args = { '/usr/bin/btop' } },
  { label = 'EDIT // WezTerm configuration', args = { '/usr/bin/vim', wezterm.config_file } },
}

local copy_or_paste = wezterm.action_callback(function(window, pane)
  if window:get_selection_text_for_pane(pane) ~= '' then
    window:perform_action(act.CopyTo 'Clipboard', pane)
    window:perform_action(act.ClearSelection, pane)
  else
    window:perform_action(act.PasteFrom 'Clipboard', pane)
  end
end)
-- Ctrl+V: when the clipboard holds only an image, hand the keypress to the program
-- (Claude Code and similar read the image themselves); otherwise paste text.
local smart_paste = wezterm.action_callback(function(window, pane)
  local ok, out = wezterm.run_child_process { 'wl-paste', '--list-types' }
  if ok and out:find('image/', 1, true) and not out:find('text/plain', 1, true) then
    -- Clipboard-manager entries advertise many image formats; offer plain PNG only,
    -- exactly like a fresh screenshot copy, so the program picks a format it can read.
    wezterm.run_child_process { 'sh', '-c',
      'wl-paste --type image/png | wl-copy --type image/png >/dev/null 2>&1' }
    window:perform_action(act.SendKey { key = 'v', mods = 'CTRL' }, pane)
  else
    window:perform_action(act.PasteFrom 'Clipboard', pane)
  end
end)
local copy_or_interrupt = wezterm.action_callback(function(window, pane)
  if window:get_selection_text_for_pane(pane) ~= '' then
    window:perform_action(act.CopyTo 'Clipboard', pane)
    window:perform_action(act.ClearSelection, pane)
  else
    window:perform_action(act.SendKey { key = 'c', mods = 'CTRL' }, pane)
  end
end)

config.leader = { key = 'Space', mods = 'CTRL', timeout_milliseconds = 1500 }
config.keys = {
  { key = 'F1', mods = 'NONE', action = wezterm.action_callback(function()
      wezterm.open_with(wezterm.home_dir .. '/.config/wezterm/SHORTCUTS.md')
    end) },
  { key = 't', mods = 'CTRL|SHIFT', action = act.SpawnTab 'CurrentPaneDomain' },
  { key = 'n', mods = 'CTRL|SHIFT', action = act.SpawnWindow },
  { key = 'w', mods = 'CTRL|SHIFT', action = act.CloseCurrentPane { confirm = true } },
  { key = 'c', mods = 'CTRL|SHIFT', action = act.CopyTo 'Clipboard' },
  { key = 'c', mods = 'CTRL', action = copy_or_interrupt },
  { key = 'v', mods = 'CTRL|SHIFT', action = act.PasteFrom 'Clipboard' },
  { key = 'v', mods = 'CTRL', action = smart_paste },
  -- Leave Super+V free for the GPaste clipboard history (Win+V style).
  { key = 'v', mods = 'SUPER', action = act.Nop },
  { key = 'f', mods = 'CTRL|SHIFT', action = act.Search 'CurrentSelectionOrEmptyString' },
  { key = 'p', mods = 'CTRL|SHIFT', action = act.ActivateCommandPalette },
  { key = 'Space', mods = 'CTRL|SHIFT', action = act.ShowLauncherArgs { flags = 'FUZZY|LAUNCH_MENU_ITEMS|TABS|DOMAINS' } },
  { key = ',', mods = 'CTRL', action = wezterm.action_callback(function() wezterm.open_with(wezterm.config_file) end) },
  { key = 'Tab', mods = 'CTRL', action = act.ActivateTabRelative(1) },
  { key = 'Tab', mods = 'CTRL|SHIFT', action = act.ActivateTabRelative(-1) },
  { key = 'Enter', mods = 'ALT', action = act.ToggleFullScreen },
  { key = 'Enter', mods = 'ALT|SHIFT', action = act.TogglePaneZoomState },
  { key = '+', mods = 'CTRL', action = act.IncreaseFontSize },
  { key = '=', mods = 'CTRL', action = act.IncreaseFontSize },
  { key = '-', mods = 'CTRL', action = act.DecreaseFontSize },
  { key = '0', mods = 'CTRL', action = act.ResetFontSize },
  { key = 'd', mods = 'CTRL|SHIFT', action = act.SplitHorizontal { domain = 'CurrentPaneDomain' } },
  { key = '+', mods = 'ALT|SHIFT', action = act.SplitHorizontal { domain = 'CurrentPaneDomain' } },
  { key = '_', mods = 'ALT|SHIFT', action = act.SplitVertical { domain = 'CurrentPaneDomain' } },
  -- Ctrl+Space followed by one key; no need to hold the prefix.
  { key = 'Space', mods = 'LEADER|CTRL', action = act.SendKey { key = 'Space', mods = 'CTRL' } },
  { key = 'v', mods = 'LEADER', action = act.SplitHorizontal { domain = 'CurrentPaneDomain' } },
  { key = 's', mods = 'LEADER', action = act.SplitVertical { domain = 'CurrentPaneDomain' } },
  { key = 'z', mods = 'LEADER', action = act.TogglePaneZoomState },
  { key = 'x', mods = 'LEADER', action = act.CloseCurrentPane { confirm = true } },
  { key = 'p', mods = 'LEADER', action = act.PaneSelect { alphabet = '1234567890' } },
  { key = 'r', mods = 'LEADER', action = act.ActivateKeyTable { name = 'resize', one_shot = false, timeout_milliseconds = 5000 } },
  { key = 'w', mods = 'LEADER', action = show_workspaces },
  { key = 'w', mods = 'LEADER|SHIFT', action = new_workspace },
  { key = ',', mods = 'LEADER', action = rename_tab },
  { key = 'c', mods = 'LEADER', action = act.ActivateCopyMode },
  { key = 'q', mods = 'LEADER', action = act.QuickSelect },
  { key = 'f', mods = 'LEADER', action = wezterm.action_callback(toggle_focus) },
  { key = 'o', mods = 'LEADER', action = wezterm.action_callback(open_folder) },
  { key = 'e', mods = 'LEADER', action = wezterm.action_callback(export_scrollback) },
  { key = 'd', mods = 'LEADER', action = wezterm.action_callback(dev_layout) },
  { key = 'b', mods = 'LEADER', action = act.SpawnCommandInNewTab { args = { '/usr/bin/btop' } } },
  { key = 't', mods = 'LEADER', action = act.ShowTabNavigator },
  { key = 'h', mods = 'LEADER', action = act.ActivatePaneDirection 'Left' },
  { key = 'j', mods = 'LEADER', action = act.ActivatePaneDirection 'Down' },
  { key = 'k', mods = 'LEADER', action = act.ActivatePaneDirection 'Up' },
  { key = 'l', mods = 'LEADER', action = act.ActivatePaneDirection 'Right' },
  { key = '?', mods = 'LEADER|SHIFT', action = wezterm.action_callback(function()
      wezterm.open_with(wezterm.home_dir .. '/.config/wezterm/SHORTCUTS.md')
    end) },
}
config.key_tables = { resize = {
  { key = 'h', action = act.AdjustPaneSize { 'Left', 3 } },
  { key = 'j', action = act.AdjustPaneSize { 'Down', 3 } },
  { key = 'k', action = act.AdjustPaneSize { 'Up', 3 } },
  { key = 'l', action = act.AdjustPaneSize { 'Right', 3 } },
  { key = 'LeftArrow', action = act.AdjustPaneSize { 'Left', 3 } },
  { key = 'DownArrow', action = act.AdjustPaneSize { 'Down', 3 } },
  { key = 'UpArrow', action = act.AdjustPaneSize { 'Up', 3 } },
  { key = 'RightArrow', action = act.AdjustPaneSize { 'Right', 3 } },
  { key = 'Escape', action = act.PopKeyTable },
  { key = 'Enter', action = act.PopKeyTable },
} }
for i = 1, 9 do
  table.insert(config.keys, { key = tostring(i), mods = 'CTRL|ALT', action = act.ActivateTab(i - 1) })
end
for _, direction in ipairs { 'Left', 'Right', 'Up', 'Down' } do
  table.insert(config.keys, { key = direction .. 'Arrow', mods = 'ALT', action = act.ActivatePaneDirection(direction) })
  table.insert(config.keys, { key = direction .. 'Arrow', mods = 'ALT|SHIFT', action = act.AdjustPaneSize { direction, 3 } })
end
config.mouse_bindings = {
  { event = { Down = { streak = 1, button = 'Right' } }, mods = 'NONE', action = copy_or_paste },
  { event = { Up = { streak = 1, button = 'Left' } }, mods = 'CTRL', action = act.OpenLinkAtMouseCursor },
}
wezterm.on('augment-command-palette', function()
  return {
    { brief = 'WezTerm: Create development layout (three panes)', action = wezterm.action_callback(dev_layout) },
    { brief = 'WezTerm: Switch workspace', action = show_workspaces },
    { brief = 'WezTerm: Create workspace', action = new_workspace },
    { brief = 'WezTerm: Rename tab', action = rename_tab },
    { brief = 'WezTerm: Toggle focus mode', action = wezterm.action_callback(toggle_focus) },
    { brief = 'WezTerm: Open current folder in Files', action = wezterm.action_callback(open_folder) },
    { brief = 'WezTerm: Export scrollback to text editor', action = wezterm.action_callback(export_scrollback) },
    { brief = 'WezTerm: Shortcut reference', action = wezterm.action_callback(function()
        wezterm.open_with(wezterm.home_dir .. '/.config/wezterm/SHORTCUTS.md')
      end) },
  }
end)
require('session').setup(cwd_path)

return config
