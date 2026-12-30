--[[
    Copyright (c) 2026 Krowi
    Licensed under the terms of the LICENSE file in this repository.
]]

---@diagnostic disable: undefined-global

-- The colour option (2.3, docs/work/2026-12-27-color-option) on the library's real code: its row on recorders, and its
-- pick on a stand-in for the game's colour picker that calls back in the order each family of clients does. The real
-- picker is the test addon's color steps in game.

local h = ...
local LoadCopy, Option, Config, Window = h.LoadCopy, h.Option, h.Config, h.Window
local Recorder, RecordFrames, CallsTo, ScriptOf, Called = h.Recorder, h.RecordFrames, h.CallsTo, h.ScriptOf, h.Called
local Check, Internal, handled = h.Check, h.Internal, h.handled

-- [[ Stand-ins ]] --
local function Text(color)
    return color and ("%g/%g/%g"):format(color[1], color[2], color[3]) or "none"
end

-- A colour option that keeps what Set gives it and counts the calls
local function ColorOption(color, extra)
    local option = Option("Color", { Type = "color", Value = color, Sets = 0 })
    function option:Get() return self.Value end
    function option:Set(value) self.Value, self.Sets = value, self.Sets + 1 end
    for key, value in pairs(extra or {}) do option[key] = value end
    return option
end

-- The game's picker: Mainline's cancels before it hides, Classic's hides first, on Okay too; both call swatchFunc while
-- they open it. rounding: what the picker's own colour is off by.
local function Picker(classic, rounding)
    local picker = { Shown = false, Setups = 0 }
    function picker:IsShown() return self.Shown end
    function picker:Hide() self.Shown = false end
    function picker:GetColorRGB() return self.R, self.G, self.B end
    function picker:Drag(r, g, b)
        self.R, self.G, self.B = r, g, b
        self.swatchFunc()
    end
    function picker:SetupColorPickerAndShow(info)
        self.Setups = self.Setups + 1
        self.swatchFunc, self.cancelFunc = info.swatchFunc, info.cancelFunc
        self:Drag(info.r + (rounding or 0), info.g, info.b)
        self.Shown = true
    end
    function picker:Okay()
        if classic then self:Hide() end
        self.swatchFunc()
        self:Hide()
    end
    function picker:Cancel()
        if classic then self:Hide() end
        self.cancelFunc({})
        self:Hide()
    end
    ColorPickerFrame = picker
    return picker
end

local function PickWindow(lib, fields)
    local window = Window(lib, fields)
    window.Changes = 0
    window.OnOptionChanged = function(self) self.Changes = self.Changes + 1 end
    return window
end

-- The library, a picker, a window and an option whose pick just opened
local function Opened(classic, extra, rounding)
    local lib = LoadCopy()
    local picker, window = Picker(classic, rounding), PickWindow(lib)
    local option = ColorOption({ 0.2, 0.4, 0.6 }, extra)
    Internal(lib).PickColor(option, window)
    return lib, picker, window, option
end

-- The same check on both orders of calling back
local function OnBoth(id, title, check)
    for _, family in ipairs({ "Retail", "Classic" }) do
        Check(id .. " " .. family, title, function() return check(family == "Classic") end)
    end
end

-- [[ A colour ]] --
Check("C1", "a colour that is none is white, numbers past 0 and 1 are held to them", function()
    local lib = LoadCopy()
    local result = {}
    for i, color in ipairs({ {}, { 1, 0 }, { "1", 0, 0 }, { -1, 2, 0.5 }, { 0.1, 0.2, 0.3, 0.4 } }) do
        result[i] = Text({ Internal(lib).ColorRGB(color) })
    end
    result[#result + 1] = Text({ Internal(lib).ColorRGB(nil) })
    local text = table.concat(result, ", ")
    return text == "1/1/1, 1/1/1, 1/1/1, 0/1/0.5, 0.1/0.2/0.3, 1/1/1" and select("#", Internal(lib).ColorRGB({ 0, 0, 0, 1 })) == 3, text
end)

-- [[ The pick ]] --
OnBoth("C2", "opening the picker and Okay without a change set nothing", function(classic)
    local _, picker, window, option = Opened(classic, nil, 0.002)
    local opened = option.Sets
    picker:Okay()
    return picker.Setups == 1 and opened == 0 and option.Sets == 0 and window.Changes == 0,
        ("%d set(s) after opening, %d after Okay, %d change(s)"):format(opened, option.Sets, window.Changes)
end)

OnBoth("C3", "each change is set once, in a new table; Okay keeps the last and the window's close then leaves it", function(classic)
    local lib, picker, window, option = Opened(classic)
    local before = option.Value
    picker:Drag(0.5, 0.4, 0.6)
    local first = option.Value
    picker:Drag(0.5, 0.4, 0.6)
    picker:Drag(0.7, 0.4, 0.6)
    local second = option.Value
    picker:Okay()
    Internal(lib).EndColorPick()
    local fresh = first ~= second and first ~= before and Text(before) == "0.2/0.4/0.6" and Text(first) == "0.5/0.4/0.6"
    return option.Sets == 2 and window.Changes == 2 and Text(option.Value) == "0.7/0.4/0.6" and fresh,
        ("%d set(s), %d change(s), %s%s"):format(option.Sets, window.Changes, Text(option.Value), fresh and "" or ", a table used twice")
end)

OnBoth("C4", "Cancel puts the first colour back, and sets nothing when nothing was picked", function(classic)
    local lib, picker, window, option = Opened(classic)
    picker:Cancel()
    local quiet = option.Sets
    Internal(lib).PickColor(option, window)
    picker:Drag(0.5, 0.5, 0.5)
    picker:Drag(0.9, 0.5, 0.5)
    picker:Cancel()
    return quiet == 0 and Text(option.Value) == "0.2/0.4/0.6" and option.Sets == 3 and not picker.Shown,
        ("%d set(s) without a pick; after two picks %s"):format(quiet, Text(option.Value))
end)

OnBoth("C5", "the pick's end (the window's close, another section) closes the picker and puts the colour back", function(classic)
    local lib, picker, _, option = Opened(classic)
    picker:Drag(0.5, 0.5, 0.5)
    Internal(lib).EndColorPick()
    local back, hidden = Text(option.Value), not picker.Shown
    picker:Drag(0.1, 0.1, 0.1) -- a late call of the ended pick's
    picker:Cancel()
    return back == "0.2/0.4/0.6" and hidden and Text(option.Value) == back, back .. (hidden and ", picker hidden" or ", picker open")
end)

OnBoth("C6", "a second square ends the first pick, and the same square opens again from its first colour", function(classic)
    local lib, picker, window, option = Opened(classic)
    picker:Drag(0.5, 0.5, 0.5)
    local other = ColorOption({ 0, 0, 0 })
    Internal(lib).PickColor(other, window)
    picker:Drag(0.3, 0.3, 0.3)
    local first, second = Text(option.Value), Text(other.Value)
    Internal(lib).PickColor(other, window)
    return first == "0.2/0.4/0.6" and second == "0.3/0.3/0.3" and Text(other.Value) == "0/0/0" and picker.Shown and picker.Setups == 3,
        ("the first %s, the second %s, then %s"):format(first, second, Text(other.Value))
end)

OnBoth("C7", "a colour set from elsewhere since the last pick stays on Cancel; a pick after it goes back to the first", function(classic)
    local lib, picker, window, option = Opened(classic)
    picker:Drag(0.5, 0.5, 0.5)
    option.Value = { 1, 0, 0 } -- the undo arrow
    picker:Cancel()
    local kept = Text(option.Value)
    option.Value = { 0.2, 0.4, 0.6 }
    Internal(lib).PickColor(option, window)
    picker:Drag(0.5, 0.5, 0.5)
    option.Value = { 1, 0, 0 }
    picker:Drag(0.6, 0.5, 0.5)
    picker:Cancel()
    return kept == "1/0/0" and Text(option.Value) == "0.2/0.4/0.6", ("%s, then %s"):format(kept, Text(option.Value))
end)

OnBoth("C8", "an option that greys out or hides takes no more picks, and Cancel still puts its colour back", function(classic)
    local results = {}
    for i, method in ipairs({ "IsDisabled", "IsHidden" }) do
        local away = false
        local _, picker, _, option = Opened(classic, { [method] = function() return away end })
        picker:Drag(0.5, 0.5, 0.5)
        away = true
        picker:Drag(0.9, 0.9, 0.9)
        local held = Text(option.Value)
        picker:Cancel()
        results[i] = held .. " then " .. Text(option.Value)
    end
    local text = table.concat(results, "; ")
    return text == "0.5/0.5/0.5 then 0.2/0.4/0.6; 0.5/0.5/0.5 then 0.2/0.4/0.6", text
end)

Check("C9", "a picker another addon took over is left open and what was picked stays", function()
    local lib, picker, _, option = Opened(true)
    picker:Drag(0.5, 0.5, 0.5)
    picker:SetupColorPickerAndShow({ r = 0, g = 0, b = 0, swatchFunc = h.Noop, cancelFunc = h.Noop })
    Internal(lib).EndColorPick()
    return picker.Shown and Text(option.Value) == "0.5/0.5/0.5", (picker.Shown and "open, " or "closed, ") .. Text(option.Value)
end)

-- An addon that still opens the picker the old way (GW2_UI, LibUIDropDownMenu) moves its colour before it sets anything,
-- so the functions of the last pick are called once more
OnBoth("C9b", "after Okay, another addon moving the picker's colour the old way does not reach the option", function(classic)
    local _, picker, _, option = Opened(classic)
    picker:Drag(0.5, 0.5, 0.5)
    picker:Okay()
    picker:Drag(0, 0, 1)
    picker.Shown, picker.cancelFunc = true, h.Noop
    picker:Drag(0, 1, 1)
    return Text(option.Value) == "0.5/0.5/0.5", Text(option.Value)
end)

OnBoth("C10", "an error in the addon's Set goes to the error handler and the picker closes", function(classic)
    local lib, picker, window, option = Opened(classic, { Set = function() error("Set's own error") end })
    local dragged = pcall(picker.Drag, picker, 0.5, 0.5, 0.5)
    local closed = pcall(picker.Cancel, picker)
    Internal(lib).PickColor(option, window)
    pcall(picker.Drag, picker, 0.6, 0.5, 0.5)
    local kept = pcall(picker.Okay, picker)
    return dragged and closed and kept and not picker.Shown and #handled >= 1, ("%d error(s) to the handler, picker %s"):format(#handled,
        picker.Shown and "open" or "closed")
end)

Check("C11", "a window that closes keeps its page as it is while the colour goes back", function()
    local _, picker, window, option = Opened(true)
    picker:Drag(0.5, 0.5, 0.5)
    window.IsShown = function() return false end
    picker:Cancel()
    return window.Changes == 1 and Text(option.Value) == "0.2/0.4/0.6", ("%d change(s), %s"):format(window.Changes, Text(option.Value))
end)

-- [[ The window ]] --
Check("C12", "the window ends the pick on its close and on a section or a tab, not with the whole interface hidden", function()
    local lib = LoadCopy()
    local ended, order = 0, nil
    Internal(lib).EndColorPick = function() ended = ended + 1 end
    PlaySound, SOUNDKIT = h.Noop, {}
    local shown = true
    local window = Window(lib, { IsShown = function() return shown end, UnregisterEvent = h.Noop, HideTooltip = h.Noop,
        ReleaseShowMe = h.Noop, Show = h.Noop, Saved = {}, Config = Config() })
    window:OnHide()
    local withInterface = ended
    shown = false
    window:OnHide()
    local closed = ended
    shown = true
    window:ShowSection("first")
    local section = ended
    local tab = lib.CreateWindow(Config({ TabName = "B" }))
    Internal(lib).EndColorPick = function() order = order or window.Tab ~= tab and "before the tab" or "after the tab" end
    window.ApplyStrings = h.Noop
    window:ShowTab(tab)
    local result = ("interface hidden %d, closed %d, section %d; %s"):format(withInterface, closed, section, tostring(order))
    return result == "interface hidden 0, closed 1, section 2; before the tab", result
end)

Check("C13", "a pick in the search results refreshes the rows without searching again", function()
    local lib = LoadCopy()
    local searched, refreshed = 0, 0
    local window = Window(lib, { SectionId = "first", Searching = true, SearchElements = function() searched = searched + 1 return {} end,
        Refresh = function() refreshed = refreshed + 1 end })
    window:OnOptionChanged(ColorOption({ 0, 0, 0 }))
    return searched == 0 and refreshed == 1, ("searched %d time(s), refreshed %d"):format(searched, refreshed)
end)

Check("C14", "the help's Default line shows the colour's square and hex code, or the option's own text", function()
    local lib = LoadCopy()
    Krowi_Tooltip = nil
    local function Line(extra)
        local option = ColorOption({ 0, 0, 0 }, { GetDefault = function() return true, { 1, 0.5, 0 } end })
        for key, value in pairs(extra or {}) do option[key] = value end
        local shown = {}
        local window = Window(lib, { PaneCollapsed = true, SectionId = "first" })
        Krowi_Tooltip = setmetatable({ AddLine = function(_, text) shown[#shown + 1] = tostring(text) end }, { __index = function() return h.Noop end })
        window:OnRowEnter(option, {}, 0)
        return table.concat(shown, "\n")
    end
    local own, given = Line(), Line({ FormatValue = function() return "Orange" end })
    local ok = own:find("8:255:128:0|t #FF8000", 1, true) and given:find("Orange", 1, true) and not given:find("#FF8000", 1, true)
    return ok and true or false, ok and "both" or (own .. " / " .. given)
end)

-- [[ The row ]] --
local function Row(lib)
    RecordFrames()
    return Internal(lib).Build.OptionRow(Recorder())
end

local function LastArg(frame, method)
    local calls = CallsTo(frame, method)
    return calls[#calls] and calls[#calls][1]
end

Check("C15", "the row's square shows the colour, greys out, explains itself while greyed and opens the picker", function()
    local lib = LoadCopy()
    local row, window = Row(lib), PickWindow(lib)
    local picker = Picker(false)
    local disabled = false
    local option = ColorOption({ 0.2, 0.4, 0.6 }, { IsDisabled = function() return disabled end })
    row:Init({ Kind = "Option", Option = option }, window)
    local calls = CallsTo(row.Swatch.Color, "SetColorTexture")
    local color, enabled = Text(calls[#calls]), LastArg(row.Swatch, "SetEnabled")
    ScriptOf(row.Swatch, "OnClick")()
    local opened = picker.Shown
    disabled = true
    row:Refresh()
    local greyed = LastArg(row.Swatch, "SetEnabled") == false and LastArg(row.Swatch, "SetAlpha") < 1
    local hover = Called(row.Swatch, "SetMotionScriptsWhileDisabled", true)
    return color == "0.2/0.4/0.6" and enabled == true and opened and greyed and hover and #CallsTo(row.Swatch, "Show") == 1,
        ("%s, %s, %s, %s"):format(color, opened and "opens" or "does not open", greyed and "greys" or "does not grey", hover and "explains" or "silent")
end)

Check("C15b", "in the game's gamepad interface the square greys out and a click opens nothing", function()
    local lib = LoadCopy()
    local row, window, picker = Row(lib), PickWindow(lib), Picker(false)
    local gamepad = true
    InputUtil = { IsGamepadUIEnabled = function() return gamepad end }
    local option = ColorOption({ 0.2, 0.4, 0.6 })
    row:Init({ Kind = "Option", Option = option }, window)
    local greyed = LastArg(row.Swatch, "SetEnabled") == false
    ScriptOf(row.Swatch, "OnClick")()
    local opened = picker.Setups
    gamepad = false
    row:Refresh()
    ScriptOf(row.Swatch, "OnClick")()
    return greyed and opened == 0 and LastArg(row.Swatch, "SetEnabled") == true and picker.Setups == 1 and option.Sets == 0,
        ("%s, opened %d time(s); without it %d"):format(greyed and "greyed" or "enabled", opened, picker.Setups)
end)

Check("C16", "a recycled row of another type hides the square", function()
    local lib = LoadCopy()
    local row, window = Row(lib), PickWindow(lib)
    row:Init({ Kind = "Option", Option = ColorOption({ 0, 0, 0 }) }, window)
    local hides = #CallsTo(row.Swatch, "Hide")
    row:Init({ Kind = "Option", Option = Option("Plain") }, window)
    return #CallsTo(row.Swatch, "Hide") == hides + 1 and #CallsTo(row.Swatch, "Show") == 1, "hidden again"
end)

Check("C17", "a row an older RowFrames.lua built, without the square, draws no control and raises nothing", function()
    local lib = LoadCopy(nil, { ["RowFrames.lua"] = function(source)
        source = h.Replace(source, "row.Swatch = build.ColorSwatch(row)", "")
        return (source:gsub("row%.Swatch:Hide%(%)", ""))
    end })
    RecordFrames()
    -- A real frame has no such field: the recorder makes one on the first read, so it reads as nil here
    local parent = CreateFrame
    CreateFrame = function(...)
        local frame = parent(...)
        rawset(frame, "Swatch", false)
        return frame
    end
    local row = Internal(lib).Build.OptionRow(Recorder())
    local ok, message = pcall(row.Init, row, { Kind = "Option", Option = ColorOption({ 0, 0, 0 }) }, PickWindow(lib))
    return ok and row.Swatch == false, ok and "drawn" or tostring(message)
end)
