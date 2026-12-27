--[[
    Copyright (c) 2026 Krowi
    Licensed under the terms of the LICENSE file in this repository.
]]

---@diagnostic disable: undefined-global
-- A colour option's pick in the game's own colour picker (2.3, docs/work/2026-12-27-color-option), and a colour as the
-- rows and the help pane read it. The picker is one frame the whole interface shares: the library opens it through
-- SetupColorPickerAndShow, on every client, and never sets anything on it. One pick runs at a time. It keeps its option
-- and its window, never the row, which the list may give to another option meanwhile.

-- A standalone install loaded before any Krowi addon has no KROWI_LIBMAN and nothing to serve (Krowi_Options.lua)
if not KROWI_LIBMAN then return end
local sub, lib = KROWI_LIBMAN:NewSubmodule("ColorPicker", 0)
if not sub then return end

-- What is not the public surface lives under lib.Internal (Krowi_Options.lua)
lib.Internal = lib.Internal or {}

-- A call into the addon whose option is picked: its error goes to the game's error handler. The picker calls back before
-- it hides, so an error let through would leave it open (Krowi_Options.lua, Protected; each file that needs it has its own)
local function Protected(func, ...)
    local args, count = { ... }, select("#", ...)
    return xpcall(function() return func(unpack(args, 1, count)) end, CallErrorHandler)
end

-- [[ A colour ]] --
-- An option's { r, g, b } as three numbers from 0 to 1; anything else is white
function lib.Internal.ColorRGB(color)
    if type(color) ~= "table" then return 1, 1, 1 end
    local r, g, b = color[1], color[2], color[3]
    if type(r) ~= "number" or type(g) ~= "number" or type(b) ~= "number" then return 1, 1, 1 end
    return math.min(math.max(r, 0), 1), math.min(math.max(g, 0), 1), math.min(math.max(b, 0), 1)
end

-- A colour in a text: a small square in it and its hex code, as the game's picker writes one
function lib.Internal.ColorText(color)
    local r, g, b = lib.Internal.ColorRGB(color)
    r, g, b = math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5)
    return ("|TInterface\\Buttons\\WHITE8X8:12:12:0:0:8:8:0:8:0:8:%d:%d:%d|t #%02X%02X%02X"):format(r, g, b, r, g, b)
end

-- The picker gives back what it was given a rounding away
local function Same(a, r, g, b)
    return math.abs(a[1] - r) < 0.0005 and math.abs(a[2] - g) < 0.0005 and math.abs(a[3] - b) < 0.0005
end

-- [[ A pick ]] --
-- The pick that runs: Option, Window, Original (the colour before the picker opened), Last (the picker's colour when last
-- read), Held (what the option held right after the last pick; nil while nothing was picked) and Cancel (the function the
-- picker holds, which tells whether the picker is still this pick's)
local current

local function Apply(pick, r, g, b)
    local option, window = pick.Option, pick.Window
    Protected(option.Set, option, { r, g, b })
    Protected(function() pick.Held = { lib.Internal.ColorRGB(option:Get()) } end)
    -- A window that closed draws its page again when it opens
    if window:IsShown() then Protected(window.OnOptionChanged, window, option) end
end

-- Puts the colour from before the picker opened back, unless nothing was picked or something else changed the option since
-- the last pick (its undo arrow, Defaults, the addon)
local function Restore(pick)
    if not pick.Held then return end
    Protected(function()
        if Same(pick.Held, lib.Internal.ColorRGB(pick.Option:Get())) then Apply(pick, unpack(pick.Original)) end
    end)
end

-- Ends the pick that runs as the picker's Cancel does. A picker already closed (Okay) or taken over by another addon is
-- left alone, and what was picked stays.
function lib.Internal.EndColorPick()
    local pick = current
    if not pick then return end
    current = nil
    if not ColorPickerFrame:IsShown() or ColorPickerFrame.cancelFunc ~= pick.Cancel then return end
    ColorPickerFrame:Hide()
    Restore(pick)
end

-- Not in the game's gamepad interface (Retail and WoW Forever): there the picker's show and hide switch the gamepad's
-- bindings, which from addon code taints them until a reload, so that in combat the game blocks its own
-- (docs/work/2026-12-27-color-option, the taint review). Asked each time: the interface changes without a reload.
function lib.Internal.CanPickColor()
    return not (InputUtil and InputUtil.IsGamepadUIEnabled and InputUtil.IsGamepadUIEnabled())
end

-- Opens the picker on an option. Every client calls swatchFunc on each change, on Okay, and while it opens the picker,
-- before the pick runs; a colour read already sets nothing. Cancel, Escape and on Retail a click outside call cancelFunc,
-- before the picker hides on Retail and after it on Classic.
function lib.Internal.PickColor(option, window)
    lib.Internal.EndColorPick()
    if not lib.Internal.CanPickColor() then return end
    local r, g, b = lib.Internal.ColorRGB(option:Get())
    local pick = { Option = option, Window = window, Original = { r, g, b } }
    function pick.Cancel()
        if current ~= pick then return end
        current = nil
        Restore(pick)
    end
    ColorPickerFrame:SetupColorPickerAndShow({
        r = r, g = g, b = b,
        swatchFunc = function()
            if current ~= pick then return end
            -- The picker closed with Okay (Classic hides it before this call, whose colour is set already) or is another
            -- addon's now, one that moves its colour before it gives it functions of its own: the pick is over
            if not ColorPickerFrame:IsShown() or ColorPickerFrame.cancelFunc ~= pick.Cancel then
                current = nil
                return
            end
            local newR, newG, newB = ColorPickerFrame:GetColorRGB()
            if Same(pick.Last, newR, newG, newB) then return end
            pick.Last = { newR, newG, newB }
            Protected(function()
                if option:IsHidden() or option:IsDisabled() then return end
                Apply(pick, newR, newG, newB)
            end)
        end,
        cancelFunc = pick.Cancel,
    })
    pick.Last = { ColorPickerFrame:GetColorRGB() }
    current = pick
end