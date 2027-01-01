-- ==== MONITOR TOGGLE ====
-- Set to true for 3440x1440, false for 1920x1080
local is_ultrawide = false

-- ==== WAYWALL GENERIC CONFIG ====
local main = require("main")
local remaps = require("remaps")

-- == Loading pywal colors from cache ==
local ok, wal = pcall(dofile, os.getenv("HOME") .. "/.cache/wal/colors.lua")
wal = ok and wal or {} -- Fallback in case pywal cache isn't found

-- == Resolution & Coordinate Helpers ==
local res_w = is_ultrawide and 3440 or 1920
local res_h = is_ultrawide and 1440 or 1080

-- Centers 16:9 HUD elements horizontally on a 21:9 (3440px) screen (+440px offset)
local uw_offset = is_ultrawide and math.floor((3440 - 2560) / 2) or 0

-- == Auto-generate tinted background ==
local bg_hex = string.sub(wal.background or "#000000", 1, 7)
local wall_dir = os.getenv("HOME") .. "/.config/waywall/resources"
local wall_out = wall_dir .. "/background.png"

if wal.wallpaper then
    os.execute(string.format(
        'mkdir -p "%s" && magick "%s" -resize %dx%d^ -gravity center -extent %dx%d -fill "%s" -colorize 75%% "%s"',
        wall_dir, wal.wallpaper, res_w, res_h, res_w, res_h, bg_hex, wall_out
    ))
end

local cfg = {
    debug_text = false,

    -- ==== LOOKS ====
    resolution = { res_w, res_h },

    bg_col = (wal.background or "#000000") .. "bf",
    toggle_bg_picture = false,
    text_col = wal.color6 or "#FFFFFF",
    pie_chart_1 = "#EC6E4E",
    pie_chart_2 = "#46CE66",
    pie_chart_3 = "#E446C4",

    ninbot_anchor = {
        position = "topright",
        x = is_ultrawide and 0 or -10,
        y = is_ultrawide and 130 or 304,
    },
    ninbot_opacity = 1,


    -- ==== ALTERNATIVE RESOLUTIONS ====
    thin_res = { is_ultrawide and 400 or 340, res_h },
    wide_res = { res_w, is_ultrawide and 400 or 300 },
    tall_res = { 384, 16384 },


    -- ==== MIRRORS ====
    e_count = {
        enabled = true,
        x = is_ultrawide and (1500 + uw_offset) or 1340,
        y = is_ultrawide and 400 or 300,
        size = 5,
        colorkey = true,
        show_c = false
    },

    thin_pie = {
        enabled = true,
        x = is_ultrawide and (1495 + uw_offset) or 1200,
        y = is_ultrawide and 645 or 400,
        size = 4,
        colorkey = true
    },
    tall_pie = {
        enabled = true,
        x = is_ultrawide and (1495 + uw_offset) or 1200,
        y = is_ultrawide and 645 or 400,
        size = 4,
        colorkey = true
    },

    thin_percent = {
        enabled = true,
        x = is_ultrawide and (1568 + uw_offset) or 1300,
        y = is_ultrawide and 1050 or 850,
        size = 6
    },
    tall_percent = {
        enabled = true,
        x = is_ultrawide and (1568 + uw_offset) or 1300,
        y = is_ultrawide and 1050 or 850,
        size = 6
    },
    percentages_match_text = false,


    measuring_window = {
        x = 30,
        y = 340,
        size = is_ultrawide and 14 or 10
    },
    stretched_measure = true,

    use_shaders = false,


    -- ==== MACROS ====
    -- resolution changes
    thin = { key = "*-U", f3_safe = false, ingame_only = false },
    wide = { key = "*-Y", f3_safe = true, ingame_only = false },
    tall = { key = "*-H", f3_safe = false, ingame_only = false },

    -- startup actions
    toggle_fullscreen_key = "Shift-O",
    launch_paceman_key = "Shift-P",

    -- during game actions
    toggle_ninbot_key = "*-apostrophe",
    toggle_remaps_key = "Insert",


    -- ==== KEYBOARD ====
    xkb_config = {
        enabled = false,
        layout = "mc",
        rules = nil,
        variant = "basic",
        options = "caps:none",
    },
    remaps_text_config = {
        text = "chat mode",
        x = 100,
        y = 100,
        size = 2,
        color = wal.background or "#FFFFFF"
    },


    -- ==== MISC ====
    sens_change = { enabled = true, normal = 12.8000006, tall = 0.8634038 },
    enable_resize_animations = false,
}

return main(cfg, remaps)
