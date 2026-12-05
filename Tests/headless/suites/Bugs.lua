--[[
    Copyright (c) 2026 Krowi
    Licensed under the terms of the LICENSE file in this repository.
]]

---@diagnostic disable: undefined-global

-- The defects left after 2.0 (docs/work/2026-11-05-review-fixes/backlog.md and "Backlog for 2.1" in
-- docs/work/2026-11-05-contract-and-errors/plan.md) as scenarios on the library's real code: Recorded is what the code
-- does now, verified by running it, Target what it should do. Phase 3 of docs/work/2026-11-06-finish-2-0 flips each
-- from Recorded to Target with its fix, by id; phase 4 does the same for B16.

local h = ...
local Noop, NIL, handled = h.Noop, h.NIL, h.handled
local LoadCopy, Option, Config, Window = h.LoadCopy, h.Option, h.Config, h.Window
local Recorder, RecordFrames, CallsTo, ScriptOf = h.Recorder, h.RecordFrames, h.CallsTo, h.ScriptOf
local Scenario = h.Scenario
local Internal = h.Internal -- the library's internals, lib.Internal

-- [[ Stand-ins ]] --
-- An option row as RowFrames.lua builds it, on recorders; its name measures as a real font string does
local function OptionRow(lib)
    RecordFrames()
    CreateMinimalSliderFormatter = function() return Noop end
    local row = Internal(lib).Build.OptionRow(Recorder())
    row.Label.GetStringWidth = function() return 100 end
    row.Label.GetWidth = function() return 200 end
    return row
end

-- The window a row hangs in, out of combat
local function RowWindow(lib, fields)
    local base = { InCombat = function() return false end }
    for key, value in pairs(fields or {}) do base[key] = value end
    return Window(lib, base)
end

-- A region that keeps the last text it was given (rawget(region, "Shown")); every other call does nothing
local function Region()
    return setmetatable({}, { __index = function(_, key)
        if key == "SetText" then return function(region, text) rawset(region, "Shown", text) end end
        return Noop
    end })
end

-- The page's list as the game's draws it: a new data provider hangs a row of the element's kind (the real mixin, on
-- regions that keep their text) on a frame per element and initialises it; ForEachFrame walks those frames
local function DrawingPage(lib, window)
    local page = { Frames = {}, IsMouseOver = function() return false end }
    function page:SetDataProvider(list)
        self.Frames = {}
        for i, element in ipairs(list) do
            local row
            if element.Kind == "Link" then
                row = setmetatable({ Text = Region(), Detail = Region() }, { __index = Internal(lib).Mixins.LinkRow })
            elseif element.Kind == "TabRow" then
                row = setmetatable({ Position = Region(), Label = Region(), Source = Region(), Up = Region(), Down = Region(),
                    ShowCheck = Region() }, { __index = Internal(lib).Mixins.TabRow })
            end
            if row then row:Init(element, window) end
            self.Frames[i] = { Row = row }
        end
    end
    function page:ForEachFrame(each)
        for _, frame in ipairs(self.Frames) do each(frame) end
    end
    return page
end

-- The page's header with the real RefreshFooter; shown[name] keeps what each button was last shown as
local function Footer(lib, shown)
    local function Button(name)
        return { SetShown = function(_, value) shown[name] = value and true or false end, SetText = Noop,
            SetEnabled = function(_, value) shown[name .. "Enabled"] = value and true or false end, SetWidth = Noop,
            GetFontString = function() return { GetStringWidth = function() return 50 end } end }
    end
    return {
        DefaultsButton = Button("Defaults"), CancelButton = Button("Cancel"), PageTitle = { SetShown = Noop, SetText = Noop },
        ChangedText = { ClearAllPoints = Noop, SetPoint = Noop, SetFontObject = Noop, SetText = Noop },
        ReloadBackground = Button("ReloadBackground"), ReloadText = Button("ReloadText"), ReloadButton = Button("Reload"),
        InCombat = function() return false end, RefreshFooter = Internal(lib).Mixins.Window.RefreshFooter,
    }
end

-- The window with its real OnLoad run on recorders, so the search box's hooks are the library's own. The box keeps its
-- text and, as the game's does, runs OnTextChanged without user input when SetText changes it; Type is the player typing.
local function LoadedWindow(lib, fields)
    RecordFrames()
    C_Texture = { GetAtlasInfo = function() return nil end }
    CreateScrollBoxListLinearView = function() return Recorder() end
    ScrollUtil, ManagedScrollBarVisibilityBehaviorMixin = Recorder(), Recorder()
    PlaySound, SOUNDKIT = Noop, {}
    local hooks, text = {}, ""
    local box = {
        HookScript = function(_, script, func) hooks[script] = func end,
        GetText = function() return text end,
        SetText = function(self, new)
            local changed = new ~= text
            text = new
            if changed and hooks.OnTextChanged then hooks.OnTextChanged(self, false) end
        end,
        Type = function(self, new)
            text = new
            hooks.OnTextChanged(self, true)
        end,
    }
    local base = { SearchBox = box, RegisterForDrag = Noop, UnregisterEvent = Noop, CreateFontString = function() return Recorder() end }
    for _, child in ipairs({ "ClosePanelButton", "CloseButton", "NineSlice", "NavScrollBox", "NavScrollBar", "PageScrollBar",
        "HelpScrollBox", "HelpScrollBar", "Lightbox", "SearchAll", "SearchBroad", "CollapseButton", "ExpandButton", "ShowMeButton",
        "DefaultsButton", "CancelButton", "ReloadButton", "ResizeButton" }) do
        base[child] = Recorder()
    end
    for key, value in pairs(fields or {}) do base[key] = value end
    local window = Window(lib, base)
    window:OnLoad()
    return window, box, hooks
end

-- An error's message without the chunk and line it was raised at ([string "Kinds.lua"]:126: )
local function ErrorText(message)
    return (tostring(message):gsub('^%[string ".-"%]:%d+: ', ""))
end

-- [[ B1: the undo arrow and a paired control that needs a reload ]] --
Scenario("B1", "the undo arrow resets the paired control but its reload does not light the reload bar", {
    Observe = function()
        local lib = LoadCopy()
        local row = OptionRow(lib)
        local withReset = false
        local toggle = Option("Show the bar", { Reset = Noop })
        local scale = Option("Scale", { Type = "range", GetRange = function() return 0, 10, 1 end, Get = function() return 5 end,
            GetNeedsReload = function() return true end, Reset = function() withReset = true end })
        local window = RowWindow(lib) -- no section: the change refreshes the rows
        row:Init({ Kind = "Option", Option = toggle, With = scale }, window)
        ScriptOf(row.Reset, "OnClick")()
        return ("Scale reset %s, reload bar %s"):format(withReset and "yes" or "no", window.ReloadPending and "lit" or "not lit")
    end,
    Recorded = "Scale reset yes, reload bar lit",
    Target = "Scale reset yes, reload bar lit",
})

-- [[ B2: a question asked on the Overview ]] --
Scenario("B2", "a question asked on the Overview hides its Yes (the Defaults button)", {
    Observe = function()
        local lib = LoadCopy()
        local shown = {}
        local fields = Footer(lib, shown)
        fields.Saved, fields.Config = {}, Config()
        local window = Window(lib, fields)
        window:ShowSection("overview")
        window:AskConfirm("Delete the profile?", Noop) -- a select on the Overview with Confirm asks this
        return ("Yes %s, No %s"):format(shown.Defaults and "shown" or "hidden", shown.Cancel and "shown" or "hidden")
    end,
    Recorded = "Yes shown, No shown",
    Target = "Yes shown, No shown",
})

-- [[ B3: a slider without a step, and one whose ends are the same ]] --
-- MinimalSliderWithSteppersMixin:Init (Blizzard_SharedXML/Shared/Slider/MinimalSlider.lua) sets the value step to
-- (max - min) / steps
local function SliderStep(min, max, step)
    local lib = LoadCopy()
    local row = OptionRow(lib)
    local option = Option("Scale", { Type = "range", GetRange = function() return min, max, step end, Get = function() return min end })
    row:Init({ Kind = "Option", Option = option }, RowWindow(lib))
    local init = CallsTo(row.Range, "Init")[1]
    if not init then return nil end
    return (max - min) / init[4]
end

Scenario("B3a", "a slider from 0 to 1 without a step reaches only its two ends", {
    Observe = function()
        local size = SliderStep(0, 1, nil)
        if not size then return "no Init call" end
        return size > 0 and size <= 0.5 and "reaches values between its ends" or ("only its ends (step " .. size .. ")")
    end,
    Recorded = "reaches values between its ends",
    Target = "reaches values between its ends",
})

Scenario("B3b", "a slider whose min equals its max divides by zero", {
    Observe = function()
        local size = SliderStep(5, 5, 1)
        if not size then return "no Init call" end
        return size == size and size ~= math.huge and size ~= -math.huge and "a finite step" or "0 steps: its step is 0/0"
    end,
    Recorded = "a finite step",
    Target = "a finite step",
})

-- [[ B4: a change that keeps the page's signature keeps the old element data ]] --
Scenario("B4a", "after a change a link keeps its old Detail when the page's rows stay the same", {
    Observe = function()
        local lib = LoadCopy()
        local detail = "1 profile"
        local window = Window(lib, { Saved = {}, SectionId = "first", Config = Config({ GetElements = function()
            return { { Kind = "Link", Text = "Profiles", Detail = detail } }
        end }) })
        window.PageScrollBox = DrawingPage(lib, window)
        window:FillPage(ScrollBoxConstants.DiscardScrollPosition)
        detail = "2 profiles"
        window:OnOptionChanged(Option("Changed"))
        return "the link shows " .. tostring(rawget(window.PageScrollBox.Frames[1].Row.Detail, "Shown"))
    end,
    Recorded = "the link shows 2 profiles",
    Target = "the link shows 2 profiles",
})

Scenario("B4b", "after a change a tab row keeps its old Position when the page's rows stay the same", {
    Observe = function()
        local lib = LoadCopy()
        local position = 1
        local show = Option("Achievements", { Id = "tab" })
        local window = Window(lib, { Saved = {}, SectionId = "first", Config = Config({ GetElements = function()
            return { { Kind = "TabList", Items = { { Position = position, Show = show } } } }
        end }) })
        window.PageScrollBox = DrawingPage(lib, window)
        window:FillPage(ScrollBoxConstants.DiscardScrollPosition)
        position = 2
        window:OnOptionChanged(show)
        return "the tab row shows position " .. tostring(rawget(window.PageScrollBox.Frames[1].Row.Position, "Shown"))
    end,
    Recorded = "the tab row shows position 2",
    Target = "the tab row shows position 2",
})

-- A change made on a section reads that section again: the page must be asked for the open section's id
Scenario("B4c", "after a change the page is read again for the open section", {
    Observe = function()
        local lib = LoadCopy()
        local asked = {}
        local window = Window(lib, { Saved = {}, SectionId = "first", Config = Config({ GetElements = function(id)
            asked[#asked + 1] = tostring(id)
            return id == "first" and { { Kind = "Link", Text = "Profiles", Detail = "1 profile" } } or {}
        end }) })
        window.PageScrollBox = DrawingPage(lib, window)
        window:FillPage(ScrollBoxConstants.DiscardScrollPosition)
        asked = {}
        window:OnOptionChanged(Option("Changed"))
        return "GetElements was asked for " .. table.concat(asked, ", ") .. "; the page keeps " .. #window.PageScrollBox.Frames .. " row(s)"
    end,
    Recorded = "GetElements was asked for first; the page keeps 1 row(s)",
    Target = "GetElements was asked for first; the page keeps 1 row(s)",
})

-- [[ B5: With on an option that is not a toggle ]] --
Scenario("B5a", "a range option with an execute With: its own slider sets the With", {
    Observe = function()
        local lib = LoadCopy()
        local row = OptionRow(lib)
        local set = {}
        local volume = Option("Volume", { Type = "range", GetRange = function() return 0, 10, 1 end, Get = function() return 5 end,
            Set = function() set[#set + 1] = "Volume" end })
        local test = Option("Test", { Type = "execute", GetButtonText = function() return "Test" end,
            Set = function() set[#set + 1] = "Test" end })
        row:Init({ Kind = "Option", Option = volume, With = test }, RowWindow(lib, { OnOptionChanged = Noop }))
        CallsTo(row.Range, "RegisterCallback")[1][2](nil, 7) -- the slider moved to 7
        return "the slider sets " .. table.concat(set, ", ")
    end,
    Recorded = "the slider sets Volume",
    Target = "the slider sets Volume",
})

Scenario("B5b", "an execute option with a range With: its own button sets the With", {
    Observe = function()
        local lib = LoadCopy()
        local row = OptionRow(lib)
        local set = {}
        local run = Option("Run", { Type = "execute", GetButtonText = function() return "Run" end, Set = function() set[#set + 1] = "Run" end })
        local threshold = Option("Threshold", { Type = "range", GetRange = function() return 0, 10, 1 end, Get = function() return 5 end,
            Set = function() set[#set + 1] = "Threshold" end })
        row:Init({ Kind = "Option", Option = run, With = threshold }, RowWindow(lib, { OnOptionChanged = Noop }))
        ScriptOf(row.Execute, "OnClick")()
        return "the button sets " .. table.concat(set, ", ")
    end,
    Recorded = "the button sets Run",
    Target = "the button sets Run",
})

-- [[ B6: closing the window during a search ]] --
-- Which OnHide the game runs first, the window's or its search box's, does not change the outcome: both orders are run
Scenario("B6", "closing the window during a search shows the section again on the hidden window", {
    Observe = function()
        local lib = LoadCopy()
        local lines = {}
        for _, order in ipairs({ "window first", "box first" }) do
            local shown, read, visible = 0, 0, true
            local window, box, hooks = LoadedWindow(lib, { Saved = {}, SectionId = "first", IsShown = function() return visible end,
                Config = Config({ OnSectionShown = function() shown = shown + 1 end, GetElements = function() read = read + 1 return {} end }) })
            box:Type("find")
            shown, read, visible = 0, 0, false
            if order == "window first" then
                window:OnHide()
                hooks.OnHide(box)
            else
                hooks.OnHide(box)
                window:OnHide()
            end
            lines[#lines + 1] = ("%s: OnSectionShown %d, GetElements %d"):format(order, shown, read)
        end
        return table.concat(lines, "; ")
    end,
    Recorded = "window first: OnSectionShown 0, GetElements 0; box first: OnSectionShown 0, GetElements 0",
    Target = "window first: OnSectionShown 0, GetElements 0; box first: OnSectionShown 0, GetElements 0",
})

-- [[ B7: Retail's named colour codes in the search ]] --
Scenario("B7", "the search finds the name inside a named colour code (|cnHIGHLIGHT_FONT_COLOR:...|r)", {
    Observe = function()
        local lib = LoadCopy()
        lib.CreateWindow(Config({ GetElements = function()
            return { { Kind = "Option", Option = Option("|cnHIGHLIGHT_FONT_COLOR:Bright|r") } }
        end }))
        local function Found(text)
            local result = Internal(lib).Search(text, true, nil, false)
            return result[1] and #result[1].Sections[1].Rows or 0
        end
        return ("highlight finds %d row(s), bright %d"):format(Found("highlight"), Found("bright"))
    end,
    Recorded = "highlight finds 0 row(s), bright 1",
    Target = "highlight finds 0 row(s), bright 1",
})

-- [[ B8: what a refresh allocates per row ]] --
-- Counted with the collector stopped, on rows whose Refresh allocates nothing: what is left is the window's own
Scenario("B8", "the window's refresh allocates per row", {
    Observe = function()
        local lib = LoadCopy()
        local frames = {}
        local window = Window(lib, { PageScrollBox = { ForEachFrame = function(_, each)
            for i = 1, #frames do each(frames[i]) end
        end } })
        local function Bytes(rows, refreshes)
            for i = 1, rows do frames[i] = { Row = { Refresh = Noop } } end
            for i = #frames, rows + 1, -1 do frames[i] = nil end
            collectgarbage("collect")
            collectgarbage("stop")
            local before = collectgarbage("count")
            for _ = 1, refreshes do window:Refresh() end
            local after = collectgarbage("count")
            collectgarbage("restart")
            return (after - before) * 1024
        end
        local perRow = (Bytes(10, 100) - Bytes(0, 100)) / (10 * 100)
        return perRow > 0 and "allocates per row on each refresh" or "allocates nothing per row"
    end,
    Recorded = "allocates nothing per row",
    Target = "allocates nothing per row",
})

-- [[ B9: the window's strings applied on every tab switch ]] --
-- Counted from the second switch on, so applying them once on the first open or when the window is made both meet Target
Scenario("B9", "ApplyStrings runs on every tab switch, though the strings are the same on every tab", {
    Observe = function()
        local lib = LoadCopy()
        local a = lib.CreateWindow(Config({ TabName = "A" }))
        local b = lib.CreateWindow(Config({ TabName = "B" }))
        local count = 0
        local window = Window(lib, { Show = Noop, ShowSection = Noop, ApplyStrings = function() count = count + 1 end })
        window:ShowTab(a)
        count = 0
        window:ShowTab(b)
        window:ShowTab(a)
        return ("ApplyStrings ran %d time(s) over two switches after the first open"):format(count)
    end,
    Recorded = "ApplyStrings ran 0 time(s) over two switches after the first open",
    Target = "ApplyStrings ran 0 time(s) over two switches after the first open",
})

-- [[ B10: the last tab unregisters ]] --
Scenario("B10", "a window stays shown after its last tab unregisters", {
    Observe = function()
        local lib = LoadCopy()
        tContains = function(list, value)
            for _, item in ipairs(list) do if item == value then return true end end
            return false
        end
        local tab = lib.CreateWindow(Config())
        local visible = true
        local window = Window(lib, { TabButtons = {}, UpdateSearchAll = Noop, RefreshTabs = Internal(lib).Mixins.Window.RefreshTabs,
            IsShown = function() return visible end, Show = function() visible = true end, Hide = function() visible = false end })
        window.Tab = tab
        Internal(lib).Frame = window
        tab:Unregister()
        return visible and "left shown" or "hidden"
    end,
    Recorded = "hidden",
    Target = "hidden",
})

-- [[ B11: a saved value of the wrong type ]] --
Scenario("B11a", "a range option whose saved value is a string passes it to the slider", {
    Observe = function()
        local lib = LoadCopy()
        local row = OptionRow(lib)
        local option = Option("Scale", { Type = "range", GetRange = function() return 0, 10, 1 end, Get = function() return "big" end })
        row:Init({ Kind = "Option", Option = option }, RowWindow(lib))
        local init, set = CallsTo(row.Range, "Init")[1], CallsTo(row.Range, "SetValue")
        return ("the slider is given a %s, then a %s"):format(type(init[1]), type(set[#set][1]))
    end,
    Recorded = "the slider is given a number, then a number",
    Target = "the slider is given a number, then a number",
})

Scenario("B11b", "an input option whose saved value is a table passes it to the edit box", {
    Observe = function()
        local lib = LoadCopy()
        local row = OptionRow(lib)
        row.Input.HasFocus = function() return false end
        local option = Option("Name", { Type = "input", Get = function() return {} end })
        row:Init({ Kind = "Option", Option = option }, RowWindow(lib))
        local set = CallsTo(row.Input, "SetText")
        return "the edit box is given a " .. (set[#set] and type(set[#set][1]) or "nothing")
    end,
    Recorded = "the edit box is given a string",
    Target = "the edit box is given a string",
})

-- [[ B12: a select whose value is no longer one of its choices ]] --
-- What the dropdown shows: the selected radio's text, or with none selected its default text
local function DropdownText(row)
    local dropdown = row.Select.Dropdown
    local selected
    CallsTo(dropdown, "SetupMenu")[1][1](dropdown, { CreateRadio = function(_, text, isSelected)
        if isSelected() then selected = text end
    end })
    local default = CallsTo(dropdown, "SetDefaultText")
    return selected or (default[#default] and default[#default][1]) or ""
end

-- The option has the Set every option has (RowMixins.lua's header), which the fix saves the shown choice through; this
-- one does not keep it
Scenario("B12", "a select whose value is no longer one of its choices shows blank", {
    Observe = function()
        local lib = LoadCopy()
        local row = OptionRow(lib)
        local option = Option("Profile", { Type = "select", GetValues = function() return { { "a", "Alpha" }, { "b", "Beta" } } end,
            Get = function() return "gone" end, Set = Noop })
        row:Init({ Kind = "Option", Option = option }, RowWindow(lib))
        return DropdownText(row) == "" and "blank" or "not blank"
    end,
    Recorded = "not blank",
    Target = "not blank",
})

-- Krowi (2026-11-07): it shows its default, or its first choice without one, and saves it through its own Set once per
-- stale value, so the changed line and the reload bar follow; a Set that does not keep it is not called again
Scenario("B12b", "a select whose value is no longer one of its choices is set to its default once, and lights the reload bar", {
    Observe = function()
        local lines = {}
        for _, keeps in ipairs({ true, false }) do
            local lib = LoadCopy()
            local row = OptionRow(lib)
            local saved, written = "gone", {}
            local option = Option("Profile", { Type = "select", GetValues = function() return { { "a", "Alpha" }, { "b", "Beta" } } end,
                GetDefault = function() return true, "b" end, GetNeedsReload = function() return true end,
                Get = function() return saved end,
                Set = function(_, value)
                    written[#written + 1] = value
                    if keeps then saved = value end
                end })
            local window = RowWindow(lib)
            row:Init({ Kind = "Option", Option = option }, window)
            for _ = 1, 3 do row:Refresh() end
            lines[#lines + 1] = ("a Set that %s: shows %s, written %s, reload bar %s"):format(keeps and "keeps it" or "does not",
                DropdownText(row), table.concat(written, ", "), window.ReloadPending and "lit" or "not lit")
        end
        return table.concat(lines, "; ")
    end,
    Recorded = "a Set that keeps it: shows Beta, written b, reload bar lit; a Set that does not: shows Beta, written b, reload bar lit",
    Target = "a Set that keeps it: shows Beta, written b, reload bar lit; a Set that does not: shows Beta, written b, reload bar lit",
})

-- Never set (RowMixins.lua, SelectShown): Krowi_AchievementFilter's Copy From and Delete a Profile hold no value, with a
-- Placeholder and (Delete) a Confirm, and setting them to a choice would copy or delete a profile; its calendar's first
-- weekday holds -1, its default (the game's own weekday), until a reload. A select that was never set holds no value,
-- which is not a value that is no longer a choice. Each case but the last has a default and a value that is no choice (9).
Scenario("B12c", "a select whose value is no choice is never set with a Placeholder or a Confirm, when the value is its default or when it has none", {
    Observe = function()
        local lib = LoadCopy()
        local lines = {}
        local cases = {
            { "a Placeholder", { Placeholder = "Choose a profile" } },
            { "a Confirm", { Confirm = function() return "Delete it?" end } },
            { "its default", { Get = function() return -1 end, GetDefault = function() return true, -1 end } },
            { "no value", { Get = function() return nil end } },
        }
        for _, case in ipairs(cases) do
            local row = OptionRow(lib)
            local written = 0
            local fields = { Type = "select", GetValues = function() return { { 1, "Sunday" }, { 2, "Monday" } } end,
                Get = function() return 9 end, GetDefault = function() return true, 2 end, Set = function() written = written + 1 end }
            for key, value in pairs(case[2]) do fields[key] = value end
            row:Init({ Kind = "Option", Option = Option("Select", fields) }, RowWindow(lib))
            row:Refresh()
            lines[#lines + 1] = ("with %s: %d write(s)"):format(case[1], written)
        end
        return table.concat(lines, "; ")
    end,
    Recorded = "with a Placeholder: 0 write(s); with a Confirm: 0 write(s); with its default: 0 write(s); with no value: 0 write(s)",
    Target = "with a Placeholder: 0 write(s); with a Confirm: 0 write(s); with its default: 0 write(s); with no value: 0 write(s)",
})

-- The write runs while the page's list draws the row: an addon's Set that errors must not leave the row half made
Scenario("B12d", "a select whose Set errors as it is set to its default stops the row's Init", {
    Observe = function()
        local lib = LoadCopy()
        local row = OptionRow(lib)
        local option = Option("Profile", { Type = "select", GetValues = function() return { { "a", "Alpha" }, { "b", "Beta" } } end,
            Get = function() return "gone" end, Set = function() error("Set's own error") end })
        local ok = pcall(row.Init, row, { Kind = "Option", Option = option }, RowWindow(lib))
        return ("Init %s, the dropdown %s, the row %s, %d error(s) to the handler"):format(ok and "finished" or "raised",
            #CallsTo(row.Select, "Show") > 0 and "shown" or "not shown",
            #CallsTo(row.Label, "SetFontObject") > 0 and "refreshed" or "not refreshed", #handled)
    end,
    Recorded = "Init finished, the dropdown shown, the row refreshed, 1 error(s) to the handler",
    Target = "Init finished, the dropdown shown, the row refreshed, 1 error(s) to the handler",
})

-- [[ B13: text typed in an input box when it loses focus ]] --
-- Krowi (2026-11-07): the text saves when the box loses focus as well as on Enter; Escape still puts the saved text back
Scenario("B13", "text typed in an input box is dropped when the box loses focus; only Enter saves it", {
    Observe = function()
        local lib = LoadCopy()
        local row = OptionRow(lib)
        local saved = "old"
        row.Input.HasFocus = function() return false end
        row.Input.GetText = function() return "typed" end
        local option = Option("Name", { Type = "input", Get = function() return saved end, Set = function(_, value) saved = value end })
        row:Init({ Kind = "Option", Option = option }, RowWindow(lib, { OnOptionChanged = Noop }))
        local lost = ScriptOf(row.Input, "OnEditFocusLost")
        if lost then lost(row.Input) end
        row:Refresh()
        return "after the box loses focus the option holds " .. tostring(saved)
    end,
    Recorded = "after the box loses focus the option holds typed",
    Target = "after the box loses focus the option holds typed",
})

-- The box still holds the typed text when the focus it loses after Escape comes (the stand-in's text does not change), so
-- only Escape's flag keeps the focus lost from saving it
Scenario("B13b", "Escape in an input box, then the focus it loses, keeps the saved text", {
    Observe = function()
        local lib = LoadCopy()
        local row = OptionRow(lib)
        local saved = "old"
        row.Input.HasFocus = function() return true end
        row.Input.GetText = function() return "typed" end
        local option = Option("Name", { Type = "input", Get = function() return saved end, Set = function(_, value) saved = value end })
        row:Init({ Kind = "Option", Option = option }, RowWindow(lib, { OnOptionChanged = Noop }))
        ScriptOf(row.Input, "OnEscapePressed")(row.Input)
        ScriptOf(row.Input, "OnEditFocusLost")(row.Input)
        return "after Escape and the focus lost the option holds " .. tostring(saved)
    end,
    Recorded = "after Escape and the focus lost the option holds old",
    Target = "after Escape and the focus lost the option holds old",
})

-- Enter saves and then clears the focus: the focus lost that follows does not save again
Scenario("B13c", "Enter in an input box, then the focus it loses, saves once", {
    Observe = function()
        local lib = LoadCopy()
        local row = OptionRow(lib)
        local saved, sets, changes = "old", 0, 0
        row.Input.HasFocus = function() return true end
        row.Input.GetText = function() return "typed" end
        local option = Option("Name", { Type = "input", Get = function() return saved end,
            Set = function(_, value) sets, saved = sets + 1, value .. "!" end }) -- a Set that changes what it keeps
        row:Init({ Kind = "Option", Option = option }, RowWindow(lib, { OnOptionChanged = function() changes = changes + 1 end }))
        ScriptOf(row.Input, "OnEnterPressed")(row.Input)
        ScriptOf(row.Input, "OnEditFocusLost")(row.Input)
        return ("Set %d time(s), OnOptionChanged %d time(s)"):format(sets, changes)
    end,
    Recorded = "Set 1 time(s), OnOptionChanged 1 time(s)",
    Target = "Set 1 time(s), OnOptionChanged 1 time(s)",
})

-- An input row whose box keeps its text and its focus, as the game's does: Focus and Lose are the player clicking into
-- it and away, its Text what it shows (typing sets it)
local function InputRow(lib, option)
    local row = OptionRow(lib)
    local box = { Text = "", Focused = false }
    row.Input.HasFocus = function() return box.Focused end
    row.Input.GetText = function() return box.Text end
    row.Input.SetText = function(_, text) box.Text = text end
    row:Init({ Kind = "Option", Option = option }, RowWindow(lib, { OnOptionChanged = Noop }))
    function box.Focus()
        box.Focused = true
        ScriptOf(row.Input, "OnEditFocusGained")(row.Input)
    end
    function box.Lose()
        box.Focused = false
        ScriptOf(row.Input, "OnEditFocusLost")(row.Input)
    end
    return row, box
end

local function DateFormat(saved)
    local option = Option("Date format", { Type = "input", Get = function() return saved end, Set = function(_, value) saved = value end })
    return option, function() return saved end, function(value) saved = value end
end

-- A focused box is not drawn again, so it holds the text from before a change made elsewhere: Defaults (its page drawn
-- again, the rows hidden, no refresh before the focus is lost) or the undo arrow (a refresh first)
Scenario("B13d", "an input box focused while its option is reset to its default writes its old text back when it loses focus", {
    Observe = function()
        local lines = {}
        for _, refreshed in ipairs({ false, true }) do
            local lib = LoadCopy()
            local option, Saved, Change = DateFormat("yyyy")
            local row, box = InputRow(lib, option)
            box.Focus()
            Change("dd.mm.yyyy") -- reset to its default
            if refreshed then row:Refresh() end
            box.Lose()
            lines[#lines + 1] = ("%s: the option holds %s"):format(refreshed and "the undo arrow" or "Defaults", Saved())
        end
        return table.concat(lines, "; ")
    end,
    Recorded = "Defaults: the option holds dd.mm.yyyy; the undo arrow: the option holds dd.mm.yyyy",
    Target = "Defaults: the option holds dd.mm.yyyy; the undo arrow: the option holds dd.mm.yyyy",
})

Scenario("B13e", "text typed in a focused input box is saved when the box loses focus", {
    Observe = function()
        local lib = LoadCopy()
        local option, Saved = DateFormat("yyyy")
        local _, box = InputRow(lib, option)
        box.Focus()
        box.Text = "dd/mm"
        box.Lose()
        return "the option holds " .. Saved()
    end,
    Recorded = "the option holds dd/mm",
    Target = "the option holds dd/mm",
})

-- After a change elsewhere the box shows the new value; text typed with nothing changed elsewhere stays
Scenario("B13f", "a refresh leaves a focused input box's text alone, also after a change made elsewhere", {
    Observe = function()
        local lines = {}
        for _, case in ipairs({ "a change elsewhere", "typing" }) do
            local lib = LoadCopy()
            local option, _, Change = DateFormat("yyyy")
            local row, box = InputRow(lib, option)
            box.Focus()
            if case == "typing" then box.Text = "dd/mm" else Change("dd.mm.yyyy") end
            row:Refresh()
            lines[#lines + 1] = ("after %s the box shows %s"):format(case, box.Text)
        end
        return table.concat(lines, "; ")
    end,
    Recorded = "after a change elsewhere the box shows dd.mm.yyyy; after typing the box shows dd/mm",
    Target = "after a change elsewhere the box shows dd.mm.yyyy; after typing the box shows dd/mm",
})

-- [[ B14: a section whose GetElements errors (backlog #27) ]] --
local function BrokenSection()
    local lib = LoadCopy()
    local shownFor = {}
    local window = Window(lib, { Saved = {}, EndFill = Internal(lib).Mixins.Window.EndFill, Config = Config({
        OnSectionShown = function(id) shownFor[#shownFor + 1] = id end,
        GetElements = function(id)
            if id == "broken" then error("broken's own error") end
            return {}
        end }) })
    window:ShowSection("first")
    for key in pairs(shownFor) do shownFor[key] = nil end
    window:ShowSection("broken")
    return window, shownFor
end

Scenario("B14a", "a section whose GetElements errors ends its fill (already fixed in 2.0)", {
    Observe = function()
        local window = BrokenSection()
        return window.Filling and "left filling" or "fill ended"
    end,
    Recorded = "fill ended",
    Target = "fill ended",
})

Scenario("B14b", "a section whose GetElements errors becomes the window's SectionId", {
    Observe = function()
        local window = BrokenSection()
        return "SectionId " .. tostring(window.SectionId)
    end,
    Recorded = "SectionId first",
    Target = "SectionId first",
})

Scenario("B14c", "a section whose GetElements errors has had its OnSectionShown", {
    Observe = function()
        local _, shownFor = BrokenSection()
        return #shownFor > 0 and ("OnSectionShown ran for " .. table.concat(shownFor, ", ")) or "OnSectionShown did not run"
    end,
    Recorded = "OnSectionShown did not run",
    Target = "OnSectionShown did not run",
})

-- [[ B15: where tab:GetSaved()'s error points (backlog #29) ]] --
-- The addon's own line is its chunk, MyAddon.lua; the library's files run as chunks named after them
local function ErrorChunk(lib, tab, call)
    local addon = assert(loadstring("local tab = ... " .. call, "MyAddon.lua"))
    local ok, message = pcall(addon, tab)
    if ok then return "no error" end
    return "the error points at " .. (tostring(message):match('^%[string "(.-)"%]:%d+:') or "no line")
end

Scenario("B15a", "a tab without a saved table: tab:Open() before the window exists errors at the library's line", {
    Observe = function()
        local lib = LoadCopy()
        local tab = lib.CreateWindow(Config({ TabName = "Broken", Saved = function() return nil end }))
        return ErrorChunk(lib, tab, "tab:Open()")
    end,
    Recorded = "the error points at MyAddon.lua",
    Target = "the error points at MyAddon.lua",
})

Scenario("B15b", "a tab without a saved table: tab:Open() on a window already made errors at the library's line", {
    Observe = function()
        local lib = LoadCopy()
        local tab = lib.CreateWindow(Config({ TabName = "Broken", Saved = function() return nil end }))
        Internal(lib).Frame = Window(lib, { Show = Noop, ShowSection = Noop })
        return ErrorChunk(lib, tab, "tab:Open()")
    end,
    Recorded = "the error points at MyAddon.lua",
    Target = "the error points at MyAddon.lua",
})

Scenario("B15c", "a tab without a saved table: the addon's own tab:GetSaved() errors at its line (already right)", {
    Observe = function()
        local lib = LoadCopy()
        local tab = lib.CreateWindow(Config({ TabName = "Broken", Saved = function() return nil end }))
        return ErrorChunk(lib, tab, "tab:GetSaved()")
    end,
    Recorded = "the error points at MyAddon.lua",
    Target = "the error points at MyAddon.lua",
})

-- [[ B16: the config contract (phase 4): five required fields, defaults for the other six, unknown keys refused ]] --
-- A config without the field: refused before phase 4; accepted since, the window's real code uses the field the tab
-- ended up with (tab.Config, the window's copy with the default filled in) and must not reach the error handler
local optional = {
    { "B16a", "IsNew", "no section marked New", function(lib, tab)
        local list
        local window = Window(lib, { Config = tab.Config, RefreshNav = Internal(lib).Mixins.Window.RefreshNav,
            NavScrollBox = { SetDataProvider = function(_, given) list = given end } })
        window:RefreshNav()
        local new = 0
        for _, element in ipairs(list or {}) do if element.IsNew then new = new + 1 end end
        return new == 0 and "no section marked New" or (new .. " section(s) marked New")
    end },
    { "B16b", "Landing", "opens on the overview", function(lib, tab)
        local opened
        local window = Window(lib, { Show = Noop, ApplyStrings = Noop, ShowSection = function(_, id) opened = id end })
        window:ShowTab(tab)
        return "opens on the " .. tostring(opened)
    end },
    { "B16c", "OnSectionShown", "the section opens", function(lib, tab)
        local window = Window(lib, { Saved = {}, Config = tab.Config, EndFill = function(w) w.Filled = true end })
        window:ShowSection("first")
        return window.Filled and "the section opens" or "the fill did not end"
    end },
    { "B16d", "GetHelp", "no help", function(lib, tab)
        local window = Window(lib, { Config = tab.Config, SectionId = "first", ShowSectionHelp = Internal(lib).Mixins.Window.ShowSectionHelp })
        window:ShowSectionHelp()
        return window.Help == nil and "no help" or "help"
    end },
    { "B16e", "ResetSection", "Defaults resets nothing and needs no reload", function(lib, tab)
        local window = Window(lib, { Config = tab.Config, ReloadSection = Noop })
        window:ResetSection("first")
        return window.ReloadPending and "the reload bar lit" or "Defaults resets nothing and needs no reload"
    end },
    { "B16f", "ChangedCount", "Defaults greyed out", function(lib, tab)
        local shown = {}
        local fields = Footer(lib, shown)
        fields.Config, fields.SectionId, fields.Strings = tab.Config, "first", lib.GetStrings()
        local window = Window(lib, fields)
        window:RefreshFooter()
        return shown.DefaultsEnabled and "Defaults enabled" or "Defaults greyed out"
    end },
}

for _, case in ipairs(optional) do
    local id, field, target, use = case[1], case[2], case[3], case[4]
    Scenario(id, ("a config without %s is refused"):format(field), {
        Observe = function()
            local lib = LoadCopy()
            -- ResetSection and ChangedCount come as a pair (B30): each is left out together with the other
            local left = { [field] = NIL }
            if field == "ResetSection" then left.ChangedCount = NIL elseif field == "ChangedCount" then left.ResetSection = NIL end
            local ok, tab = pcall(lib.CreateWindow, Config(left))
            if not ok then return "refused: " .. tostring(tab) end
            local used, result = pcall(use, lib, tab)
            if not used then return "accepted, then raised: " .. tostring(result) end
            return ("accepted: %s, %d error(s) to the handler"):format(result, #handled)
        end,
        Recorded = ("accepted: %s, 0 error(s) to the handler"):format(target),
        Target = ("accepted: %s, 0 error(s) to the handler"):format(target),
    })
end

Scenario("B16g", "a config with a misspelled key (OnSectionShow) is accepted silently", {
    Observe = function()
        local lib = LoadCopy()
        local ok, message = pcall(lib.CreateWindow, Config({ OnSectionShow = Noop }))
        local text = not ok and tostring(message) or handled[1] and tostring(handled[1]) or nil
        if text and text:find('"Test"', 1, true) and text:find("OnSectionShow", 1, true) then return "an error naming the tab and the key" end
        return ok and "accepted silently" or ("refused: " .. tostring(message))
    end,
    Recorded = "an error naming the tab and the key",
    Target = "an error naming the tab and the key",
})

-- [[ B17: a select row's menu made again on every refresh ]] --
-- GenerateMenu runs the row's menu generator again, which makes two closures per choice. The game's dropdown shows a new
-- value without it: DropdownButtonMixin:Update (Blizzard_Menu/DropdownButton.lua) reads the selected radio again from the
-- menu already made.
Scenario("B17", "a select row makes its menu again, two closures per choice, on every refresh, also when nothing changed", {
    Observe = function()
        local lib = LoadCopy()
        local row = OptionRow(lib)
        local option = Option("Profile", { Type = "select", GetValues = function() return { { "a", "Alpha" }, { "b", "Beta" } } end,
            Get = function() return "a" end })
        row:Init({ Kind = "Option", Option = option }, RowWindow(lib))
        local dropdown = row.Select.Dropdown
        local setup, generated = #CallsTo(dropdown, "SetupMenu"), #CallsTo(dropdown, "GenerateMenu")
        for _ = 1, 3 do row:Refresh() end
        return ("3 refreshes of an unchanged select: SetupMenu %d time(s), GenerateMenu %d time(s)"):format(
            #CallsTo(dropdown, "SetupMenu") - setup, #CallsTo(dropdown, "GenerateMenu") - generated)
    end,
    Recorded = "3 refreshes of an unchanged select: SetupMenu 0 time(s), GenerateMenu 0 time(s)",
    Target = "3 refreshes of an unchanged select: SetupMenu 0 time(s), GenerateMenu 0 time(s)",
})

-- [[ B18: what the page's signature leaves out (wider than B4) ]] --
-- Two pages that differ in one field only, each signed by the real FillPage. The same signature keeps the rows drawn
-- after a change, and a card row has no Refresh, a grid row refreshes the cells of the element it was drawn with.
local function Signatures(first, second)
    local lib = LoadCopy()
    local function Sign(elements)
        local window = Window(lib, { Saved = {}, SectionId = "first", Config = Config({ GetElements = function() return elements end }) })
        window:FillPage(ScrollBoxConstants.DiscardScrollPosition)
        return window.Signature
    end
    return Sign(first) == Sign(second) and "the same signature" or "different signatures"
end

local function CardPage(text, isNew)
    return { { Kind = "Cards", Cards = { { Name = "Window", Text = text, IsNew = isNew } } } }
end

local function GridPage(cell)
    return { { Kind = "Grid", Columns = { "Spring" }, Rows = { { Label = "Market day", Cells = { cell } } } } }
end

Scenario("B18a", "two pages that differ only in a card's Text have the same signature", {
    Observe = function()
        return Signatures(CardPage("Size and place", false), CardPage("Size, place and look", false))
    end,
    Recorded = "different signatures",
    Target = "different signatures",
})

Scenario("B18b", "two pages that differ only in a card's IsNew have the same signature", {
    Observe = function()
        return Signatures(CardPage("Size and place", false), CardPage("Size and place", true))
    end,
    Recorded = "different signatures",
    Target = "different signatures",
})

Scenario("B18c", "two pages that differ only in a grid row's Cells have the same signature", {
    Observe = function()
        return Signatures(GridPage(Option("Spring market", { Id = "spring" })), GridPage(Option("Summer market", { Id = "summer" })))
    end,
    Recorded = "different signatures",
    Target = "different signatures",
})

-- [[ B19: Escape in an input box whose saved value is a table ]] --
-- The box has the focus, as it has when Escape is pressed, so the row's refresh leaves its text alone (B11b is that path)
Scenario("B19", "Escape in an input box whose saved value is a table passes it to the edit box", {
    Observe = function()
        local lib = LoadCopy()
        local row = OptionRow(lib)
        row.Input.HasFocus = function() return true end
        local option = Option("Name", { Type = "input", Get = function() return {} end })
        row:Init({ Kind = "Option", Option = option }, RowWindow(lib))
        ScriptOf(row.Input, "OnEscapePressed")(row.Input)
        local set = CallsTo(row.Input, "SetText")
        return "Escape gives the edit box a " .. (set[#set] and type(set[#set][1]) or "nothing")
    end,
    Recorded = "Escape gives the edit box a string",
    Target = "Escape gives the edit box a string",
})

-- [[ B20: hyperlinks and |K codes in the search ]] --
-- What the player reads of |Hitem:1:0|h[Name]|h is [Name]; a |Kq1|k shows a name the search cannot read. Neither the
-- link's data nor the code is text the player sees.
Scenario("B20", "the search finds a hyperlink's data and a |K code's letters", {
    Observe = function()
        local lib = LoadCopy()
        lib.CreateWindow(Config({ GetElements = function()
            return { { Kind = "Option", Option = Option("|Hitem:1:0|h[Name]|h |Kq1|k") } }
        end }))
        local function Found(text)
            local result = Internal(lib).Search(text, true, nil, false)
            return result[1] and #result[1].Sections[1].Rows or 0
        end
        return ("item finds %d row(s), kq1 %d, name %d"):format(Found("item"), Found("kq1"), Found("name"))
    end,
    Recorded = "item finds 0 row(s), kq1 0, name 1",
    Target = "item finds 0 row(s), kq1 0, name 1",
})

-- [[ B21: a tab-list item without Show ]] --
-- The contract (RowMixins.lua's header) gives such an item no name; Target assumes an optional Name, the text the row
-- draws, and without one nothing, as every other text of the rows falls back to "" (Text, Detail, Source)
Scenario("B21", "a tab-list item without Show draws ? as its name", {
    Observe = function()
        local lib = LoadCopy()
        local window = Window(lib, { Saved = {}, SectionId = "first", Config = Config({ GetElements = function()
            return { { Kind = "TabList", Items = { { Position = 1, Name = "Achievements", Source = "Blizzard" }, { Position = 2 } } } }
        end }) })
        window.PageScrollBox = DrawingPage(lib, window)
        window:FillPage(ScrollBoxConstants.DiscardScrollPosition)
        local frames = window.PageScrollBox.Frames
        return ('with a Name "%s", without "%s"'):format(tostring(rawget(frames[1].Row.Label, "Shown")),
            tostring(rawget(frames[2].Row.Label, "Shown")))
    end,
    Recorded = 'with a Name "Achievements", without ""',
    Target = 'with a Name "Achievements", without ""',
})

-- [[ B22: ScrollToOption and the options that are not an option row's ]] --
-- RowMixins.lua's header calls a grid's check boxes and a tab list's Show options too, each with its Id
Scenario("B22", "ScrollToOption finds neither a tab's Show nor a grid cell", {
    Observe = function()
        local lib = LoadCopy()
        local scrolled
        local window = Window(lib, { Saved = {}, SectionId = "first", ScrollToOption = Internal(lib).Mixins.Window.ScrollToOption,
            PageScrollBox = { SetDataProvider = Noop, ScrollToElementData = function(_, element) scrolled = element end },
            Config = Config({ GetElements = function()
                return {
                    { Kind = "Option", Option = Option("Scale", { Id = "scale" }) },
                    { Kind = "TabList", Items = { { Position = 1, Show = Option("Achievements", { Id = "tab" }) } } },
                    { Kind = "Grid", Columns = { "Spring" }, Rows = { { Label = "Market day", Cells = { Option("Spring market", { Id = "cell" }) } } } },
                }
            end }) })
        window:FillPage(ScrollBoxConstants.DiscardScrollPosition)
        local function Find(id)
            scrolled = nil
            window:ScrollToOption(id)
            return scrolled and scrolled.Kind or "none"
        end
        return ("an option row's option: %s, a tab's Show: %s, a grid cell: %s"):format(Find("scale"), Find("tab"), Find("cell"))
    end,
    Recorded = "an option row's option: Option, a tab's Show: TabRow, a grid cell: GridRow",
    Target = "an option row's option: Option, a tab's Show: TabRow, a grid cell: GridRow",
})

-- [[ B23: a TabRow element without Item in the search ]] --
-- The TabRow kind's Options guards a missing Item (Kinds.lua), its Names does not; the search leaves the section out
Scenario("B23", "a section with a TabRow element without Item errors in the search and is left out", {
    Observe = function()
        local lib = LoadCopy()
        lib.CreateWindow(Config({ GetElements = function()
            return { { Kind = "TabRow" }, { Kind = "Option", Option = Option("Bright") } }
        end }))
        local result = Internal(lib).Search("bright", true, nil, false)
        local rows = result[1] and #result[1].Sections[1].Rows or 0
        return ("the search finds %d row(s), %d error(s) to the handler%s"):format(rows, #handled,
            handled[1] and (": " .. ErrorText(handled[1])) or "")
    end,
    Recorded = "the search finds 1 row(s), 0 error(s) to the handler",
    Target = "the search finds 1 row(s), 0 error(s) to the handler",
})

-- [[ B24: a key button's scripts on a row that is not a key option's ]] --
-- Unreachable in game, where the key buttons of such a row are hidden: a click starts a capture, the next key sets it
Scenario("B24", "a hidden key button fired on a toggle's row errors on Slots", {
    Observe = function()
        local lib = LoadCopy()
        local row = OptionRow(lib)
        InCombatLockdown = function() return false end
        IsAltKeyDown, IsControlKeyDown, IsShiftKeyDown = Noop, Noop, Noop
        row:Init({ Kind = "Option", Option = Option("Show the bar") }, RowWindow(lib, { OnOptionChanged = Noop }))
        ScriptOf(row.Key1, "OnClick")()
        local ok, message = pcall(ScriptOf(row.Key1, "OnKeyDown"), row.Key1, "A")
        return ok and "no error" or ("error: " .. ErrorText(message))
    end,
    Recorded = "no error",
    Target = "no error",
})

-- [[ B25 to B29: the config contract (phase 4), beside B16 ]] --
-- The five fields a config must have; Config() gives them with the other six
local required = { "TabName", "Saved", "Groups", "SectionName", "GetElements" }

-- Through the window's real code: the tab opens where Landing says, a section shows (OnSectionShown, IsNew in the
-- navigation, ChangedCount in the header, GetHelp in the pane) and Defaults asks and is answered Yes (ResetSection)
Scenario("B25", "a config of only the five required fields is refused", {
    Observe = function()
        local lib = LoadCopy()
        local full, config = Config(), {}
        for _, key in ipairs(required) do config[key] = full[key] end
        local ok, tab = pcall(lib.CreateWindow, config)
        if not ok then return "refused: " .. tostring(tab) end
        local mixin, shown, nav = Internal(lib).Mixins.Window, {}, nil
        local fields = Footer(lib, shown)
        fields.Show, fields.ApplyStrings, fields.RefreshNav, fields.ShowSectionHelp = Noop, Noop, mixin.RefreshNav, mixin.ShowSectionHelp
        fields.NavScrollBox = { SetDataProvider = function(_, list) nav = list end }
        local window = Window(lib, fields)
        window:ShowTab(tab)
        local landed = window.SectionId
        window:ShowSection("first")
        local new = 0
        for _, element in ipairs(nav or {}) do if element.IsNew then new = new + 1 end end
        local enabled, help = shown.DefaultsEnabled, window.Help
        window:OnDefaultsClick()
        window:OnDefaultsClick() -- Yes
        return ("opens on the %s; %s: %d marked New, Defaults %s, %s; after Defaults the reload bar %s; %d error(s) to the handler"):format(
            tostring(landed), tostring(window.SectionId), new, enabled and "enabled" or "greyed out", help and "help" or "no help",
            window.ReloadPending and "lit" or "not lit", #handled)
    end,
    Recorded = "opens on the overview; first: 0 marked New, Defaults greyed out, no help; after Defaults the reload bar not lit; 0 error(s) to the handler",
    Target = "opens on the overview; first: 0 marked New, Defaults greyed out, no help; after Defaults the reload bar not lit; 0 error(s) to the handler",
})

Scenario("B26", "a config whose IsNew is a string is refused, naming the tab and the field", {
    Observe = function()
        local lib = LoadCopy()
        local ok, message = pcall(lib.CreateWindow, Config({ IsNew = "x" }))
        return ok and "accepted" or ("refused: " .. tostring(message))
    end,
    Recorded = 'refused: Krowi_Options: tab "Test": config.IsNew must be a function or nil, not string',
    Target = 'refused: Krowi_Options: tab "Test": config.IsNew must be a function or nil, not string',
})

Scenario("B27", "a config with two keys the window does not know is accepted silently", {
    Observe = function()
        local lib = LoadCopy()
        local ok, message = pcall(lib.CreateWindow, Config({ Colour = "red", OnSectionShow = Noop }))
        local registered = (", %d tab(s) registered"):format(#Internal(lib).Tabs)
        if ok then return "accepted silently" .. registered end
        local text = tostring(message)
        local named = text:find('"Test"', 1, true) and (text:find("config.Colour ", 1, true) or text:find("config.OnSectionShow ", 1, true))
        return (named and "refused, naming the tab and one of the keys" or ("refused: " .. text)) .. registered
    end,
    Recorded = "refused, naming the tab and one of the keys, 0 tab(s) registered",
    Target = "refused, naming the tab and one of the keys, 0 tab(s) registered",
})

-- Krowi_Options 1 took the window's texts per tab; 2.0's are the library's own (lib.GetStrings)
Scenario("B28", "a config with 1.0's Strings key is accepted silently", {
    Observe = function()
        local lib = LoadCopy()
        local ok, message = pcall(lib.CreateWindow, Config({ Strings = { Overview = "Overview" } }))
        return ok and "accepted silently" or ("refused: " .. tostring(message))
    end,
    Recorded = 'refused: Krowi_Options: tab "Test": config.Strings is not a key the window knows',
    Target = 'refused: Krowi_Options: tab "Test": config.Strings is not a key the window knows',
})

-- The window keeps its own copy with the defaults filled in, so an addon that reads its config back sees what it gave
Scenario("B29", "a config without IsNew: the addon's own table stays as the addon gave it", {
    Observe = function()
        local lib = LoadCopy()
        local config = Config({ IsNew = NIL })
        local before = 0
        for _ in next, config do before = before + 1 end
        local ok, tab = pcall(lib.CreateWindow, config)
        if not ok then return "refused: " .. tostring(tab) end
        local after = 0
        for _ in next, config do after = after + 1 end
        return ("the addon's table: %d key(s) before, %d after, IsNew %s; the tab's IsNew a %s"):format(before, after,
            rawget(config, "IsNew") and "added" or "not added", type(tab.Config.IsNew))
    end,
    Recorded = "the addon's table: 10 key(s) before, 10 after, IsNew not added; the tab's IsNew a function",
    Target = "the addon's table: 10 key(s) before, 10 after, IsNew not added; the tab's IsNew a function",
})

-- Defaults is enabled by ChangedCount and its Yes runs ResetSection, so one without the other is a Defaults button that
-- does nothing or never runs (Krowi, 2026-11-07): refused, naming the one that is missing
Scenario("B30", "a config with ResetSection or ChangedCount but not both", {
    Observe = function()
        local lib = LoadCopy()
        local function Try(left)
            local ok, message = pcall(lib.CreateWindow, Config(left))
            return ok and "accepted" or tostring(message):gsub("^Krowi_Options: tab \"Test\": ", "")
        end
        return ("without ResetSection: %s; without ChangedCount: %s; without both: %s; with both: %s"):format(
            Try({ ResetSection = NIL }), Try({ ChangedCount = NIL }), Try({ ResetSection = NIL, ChangedCount = NIL }), Try({}))
    end,
    Recorded = "without ResetSection: config.ResetSection is missing: it comes with ChangedCount; without ChangedCount: config.ChangedCount is missing: it comes with ResetSection; without both: accepted; with both: accepted",
    Target = "without ResetSection: config.ResetSection is missing: it comes with ChangedCount; without ChangedCount: config.ChangedCount is missing: it comes with ResetSection; without both: accepted; with both: accepted",
})

-- [[ B31: a button beside a dropdown (docs/work/2026-11-09-select-with-button) ]] --
-- A select row with an execute With, its dropdown greyed out: what stands after the dropdown's right arrow, whether it is
-- shown and enabled, and what a click on it runs. The row's frames are recorders, which make any field asked for, so
-- the button is read with rawget.
Scenario("B31", "a select option with an execute With: a button after the dropdown that runs the With", {
    Observe = function()
        local lib = LoadCopy()
        local row = OptionRow(lib)
        local set = {}
        local modifier = Option("Modifier", { Type = "select", GetValues = function() return { { 1, "Shift" }, { 2, "Ctrl" } } end,
            Get = function() return 2 end, IsDisabled = function() return true end, Set = function() set[#set + 1] = "Modifier" end })
        local go = Option("Go to Pop Out", { Type = "execute", GetButtonText = function() return "Go to Pop Out" end,
            Set = function() set[#set + 1] = "Go to Pop Out" end })
        row:Init({ Kind = "Option", Option = modifier, With = go }, RowWindow(lib, { OnOptionChanged = Noop, Strings = {} }))
        local button = rawget(row, "Go")
        if not button then return "nothing beside the dropdown" end
        local after = false
        for _, args in ipairs(CallsTo(button, "SetPoint")) do
            if args[1] == "LEFT" and args[2] == row.Select.IncrementButton and args[3] == "RIGHT" and args[4] == 5 then after = true end
        end
        local shown = #CallsTo(button, "Show") > 0
        local enabled = CallsTo(button, "SetEnabled")
        enabled = enabled[#enabled] and enabled[#enabled][1]
        local click = ScriptOf(button, "OnClick")
        if click then click() end
        return ("a button %s the dropdown, %s, %s, a click runs %s"):format(after and "after" or "not after",
            shown and "shown" or "hidden", enabled and "enabled" or "greyed", #set > 0 and table.concat(set, ", ") or "nothing")
    end,
    Recorded = "a button after the dropdown, shown, enabled, a click runs Go to Pop Out",
    Target = "a button after the dropdown, shown, enabled, a click runs Go to Pop Out",
})

-- Two copies: a newer RowMixins.lua on a row an older RowFrames.lua built, which has no dropdown button (a real frame
-- reads the missing field as nil; the recorder would make one, so it is set false here)
Scenario("B31b", "a select option with an execute With on a row built without the dropdown button", {
    Observe = function()
        local lib = LoadCopy()
        local row = OptionRow(lib)
        rawset(row, "Go", false)
        local modifier = Option("Modifier", { Type = "select", GetValues = function() return { { 1, "Shift" } } end, Get = function() return 1 end })
        local go = Option("Go to Pop Out", { Type = "execute", GetButtonText = function() return "Go to Pop Out" end, Set = Noop })
        local ok, err = pcall(row.Init, row, { Kind = "Option", Option = modifier, With = go }, RowWindow(lib, { OnOptionChanged = Noop, Strings = {} }))
        if not ok then return "error: " .. tostring(err) end
        local refreshed = pcall(row.Refresh, row)
        return ("drawn without error, With %s, refresh %s"):format(row.With and "kept" or "dropped", refreshed and "fine" or "errors")
    end,
    Recorded = "drawn without error, With dropped, refresh fine",
    Target = "drawn without error, With dropped, refresh fine",
})

-- The search names a dropdown's button by its label (it shows », not its button text), and a With the row does not
-- draw names nothing
Scenario("B31c", "the search's names for a select option with an execute With, and with a range With", {
    Observe = function()
        local lib = LoadCopy()
        local names = Internal(lib).Kinds.Option.Names
        local modifier = Option("Modifier", { Type = "select" })
        local go = Option("Go to Pop Out", { Type = "execute", GetButtonText = function() return "Open" end })
        local scale = Option("Scale", { Type = "range" })
        local _, withButton = names({ Option = modifier, With = go })
        local _, withRange = names({ Option = modifier, With = scale })
        return ("button: %s; range: %s"):format(tostring(withButton), tostring(withRange))
    end,
    Recorded = "button: Go to Pop Out; range: nil",
    Target = "button: Go to Pop Out; range: nil",
})

-- [[ B32: an execute that asks first (docs/work/2026-12-05-profiles) ]] --
-- A click on the button of an execute option with Confirm: the question the window is asked, what runs before the
-- answer and what Yes runs. In the three places an execute is drawn: a button row, a check box's button (a toggle's
-- With) and a dropdown's button (a select's With); and an execute without Confirm, which runs at once.
local function ClickExecute(lib, element, buttonName, ran)
    local row = OptionRow(lib)
    local asked, yes
    row:Init(element, RowWindow(lib, { OnOptionChanged = Noop, Strings = {},
        AskConfirm = function(_, text, onYes) asked, yes = text, onYes end }))
    local button = rawget(row, buttonName)
    local click = button and ScriptOf(button, "OnClick")
    if not click then return "no button" end
    click()
    if not asked then return "asks nothing, runs " .. (#ran > 0 and table.concat(ran, ", ") or "nothing") end
    local before = #ran > 0 and table.concat(ran, ", ") or "nothing"
    yes()
    return ("asks %q, runs %s before Yes, %s after"):format(asked, before, #ran > 0 and table.concat(ran, ", ") or "nothing")
end

local function ExecuteOption(ran, confirm)
    return Option("Reset", { Type = "execute", GetButtonText = function() return "Reset" end,
        Set = function() ran[#ran + 1] = "Reset" end, Confirm = confirm and function() return "Reset it?" end or nil })
end

Scenario("B32", "an execute option with Confirm on a button row, a check box's button and a dropdown's button", {
    Observe = function()
        local lib = LoadCopy()
        local out = {}
        local ran = {}
        out[#out + 1] = "button row: " .. ClickExecute(lib, { Kind = "Option", Option = ExecuteOption(ran, true) }, "Execute", ran)
        ran = {}
        local toggle = Option("Enable", { Type = "toggle" })
        out[#out + 1] = "check box's button: " .. ClickExecute(lib, { Kind = "Option", Option = toggle, With = ExecuteOption(ran, true) }, "Execute", ran)
        ran = {}
        local select = Option("Profile", { Type = "select", GetValues = function() return { { 1, "One" } } end, Get = function() return 1 end })
        out[#out + 1] = "dropdown's button: " .. ClickExecute(lib, { Kind = "Option", Option = select, With = ExecuteOption(ran, true) }, "Go", ran)
        ran = {}
        out[#out + 1] = "without Confirm: " .. ClickExecute(lib, { Kind = "Option", Option = ExecuteOption(ran, false) }, "Execute", ran)
        return table.concat(out, "; ")
    end,
    Recorded = 'button row: asks "Reset it?", runs nothing before Yes, Reset after; check box\'s button: asks "Reset it?", runs nothing before Yes, Reset after; dropdown\'s button: asks "Reset it?", runs nothing before Yes, Reset after; without Confirm: asks nothing, runs Reset',
    Target = 'button row: asks "Reset it?", runs nothing before Yes, Reset after; check box\'s button: asks "Reset it?", runs nothing before Yes, Reset after; dropdown\'s button: asks "Reset it?", runs nothing before Yes, Reset after; without Confirm: asks nothing, runs Reset',
})

-- [[ B33: a Profiles element (docs/work/2026-12-05-profiles) ]] --
-- A profile set kept in a table, its calls recorded in calls
local function ProfileSet(calls, current)
    local profiles = { "Alt", "Default", "Main" }
    current = current or "Main"
    return {
        Id = "test.profiles", NeedsReload = true,
        List = function() return profiles end,
        Current = function() return current end,
        Switch = function(name) calls[#calls + 1] = "Switch " .. name; current = name end,
        Copy = function(name) calls[#calls + 1] = "Copy " .. name end,
        Delete = function(name) calls[#calls + 1] = "Delete " .. name end,
        Reset = function() calls[#calls + 1] = "Reset" end,
    }
end

local function ProfileRows(lib, set)
    return Internal(lib).Flatten({ { Kind = "Profiles", Profiles = set } }, Internal(lib).Kinds)
end

Scenario("B33", "a Profiles element's rows: their types, names, values, placeholders and which ask", {
    Observe = function()
        local lib = LoadCopy()
        local rows = ProfileRows(lib, ProfileSet({}))
        if #rows == 0 then return "no rows" end
        local out = {}
        for _, element in ipairs(rows) do
            local option = element.Option
            local text = ("%s %s"):format(option.Type, option:GetLabel())
            if option.Type == "select" then
                local names = {}
                for _, value in ipairs(option:GetValues()) do names[#names + 1] = value[2] end
                text = ("%s [%s] = %s"):format(text, table.concat(names, ","), tostring(option:Get()))
                if option.Placeholder then text = text .. ", placeholder " .. option.Placeholder end
            elseif option.Type == "execute" then
                text = ("%s (%s)"):format(text, option:GetButtonText())
            end
            if option.Confirm then text = text .. ", asks" end
            out[#out + 1] = text
        end
        return table.concat(out, "; ")
    end,
    Recorded = "select Current profile [Alt,Default,Main] = Main; input New profile; select Copy From [Alt,Default] = nil, placeholder Choose a profile, asks; select Delete a Profile [Alt,Default] = nil, placeholder Choose a profile, asks; execute Reset Profile (Reset), asks",
    Target = "select Current profile [Alt,Default,Main] = Main; input New profile; select Copy From [Alt,Default] = nil, placeholder Choose a profile, asks; select Delete a Profile [Alt,Default] = nil, placeholder Choose a profile, asks; execute Reset Profile (Reset), asks",
})

Scenario("B33b", "a Profiles element's questions, what each row calls, the reload bar and the same options on every read", {
    Observe = function()
        local lib = LoadCopy()
        local calls = {}
        local set = ProfileSet(calls)
        local first, second = ProfileRows(lib, set), ProfileRows(lib, set)
        if #first == 0 then return "no rows" end
        local same = #first == #second
        for i = 1, #first do if first[i].Option ~= (second[i] and second[i].Option) then same = false end end
        local current, new, copy, delete, reset = first[1].Option, first[2].Option, first[3].Option, first[4].Option, first[5].Option
        local questions = ("%s | %s | %s"):format(copy:Confirm("Alt"), delete:Confirm("Alt"), reset:Confirm())
        current:Set("Alt")
        new:Set("")
        new:Set("Fresh")
        copy:Set("Default")
        delete:Set("Main")
        reset:Set()
        return ("%s; calls: %s; reload: %s; same options: %s"):format(questions, table.concat(calls, ", "),
            tostring(reset:GetNeedsReload()), tostring(same))
    end,
    Recorded = "Overwrite Main with a copy of Alt? | Delete the Alt profile? | Set every setting of Main back to its default?; calls: Switch Alt, Switch Fresh, Copy Default, Delete Main, Reset; reload: true; same options: true",
    Target = "Overwrite Main with a copy of Alt? | Delete the Alt profile? | Set every setting of Main back to its default?; calls: Switch Alt, Switch Fresh, Copy Default, Delete Main, Reset; reload: true; same options: true",
})

-- The taint review of 2026-12-05: a current profile the set's List() leaves out is no choice of the Current profile
-- dropdown, and a select repairs such a value while its row is drawn (RowMixins.lua, SelectShown), which would switch the
-- player's profile only because the page was drawn
Scenario("B33d", "drawing Current profile when List() leaves the current profile out", {
    Observe = function()
        local lib = LoadCopy()
        local calls = {}
        local set = ProfileSet(calls, "Gone")
        local rows = ProfileRows(lib, set)
        if #rows == 0 then return "no rows" end
        local row = OptionRow(lib)
        row:Init(rows[1], RowWindow(lib, { OnOptionChanged = Noop, Strings = {} }))
        return #calls > 0 and ("calls " .. table.concat(calls, ", ")) or "no call"
    end,
    Recorded = "no call",
    Target = "no call",
})

-- Every profile row answers the whole option interface (RowMixins.lua's header, every option); the in-game page walk
-- calls Get on each (Retail run of 2026-12-05: Reset Profile had none)
Scenario("B33e", "the profile rows' options answer every method of the option interface", {
    Observe = function()
        local lib = LoadCopy()
        local rows = ProfileRows(lib, ProfileSet({}))
        if #rows == 0 then return "no rows" end
        local missing = {}
        for _, element in ipairs(rows) do
            local option = element.Option
            for _, method in ipairs({ "GetLabel", "IsHidden", "IsDisabled", "Get", "Set", "IsChanged", "Reset", "GetNeedsReload" }) do
                if type(option[method]) ~= "function" then missing[#missing + 1] = option:GetLabel() .. " lacks " .. method end
            end
        end
        return #missing > 0 and table.concat(missing, "; ") or "every method"
    end,
    Recorded = "Reset Profile lacks Get",
    Target = "every method",
})

-- A profile name with a % or a {placeholder} of its own goes into the question as it is
Scenario("B33c", "a question about a profile named 50% {profile}", {
    Observe = function()
        local lib = LoadCopy()
        local rows = ProfileRows(lib, ProfileSet({}, "50% {profile}"))
        if #rows == 0 then return "no rows" end
        return rows[5].Option:Confirm()
    end,
    Recorded = "Set every setting of 50% {profile} back to its default?",
    Target = "Set every setting of 50% {profile} back to its default?",
})