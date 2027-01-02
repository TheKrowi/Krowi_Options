--[[
    Copyright (c) 2026 Krowi
    Licensed under the terms of the LICENSE file in this repository.
]]

---@diagnostic disable: undefined-global

-- The element kinds of a section's page (what an addon writes in each: RowMixins.lua's header), one entry each in
-- lib.Internal.Kinds:
--   Build         the builder of the kind's row: a name on lib.Internal.Build (RowFrames.lua), looked up for each row
--   Height        the row's height in the list: a number, or function(window, element) for a row as tall as its content
--   Expand        function(element, list, window): a kind drawn as several rows (cards, a grid, a tab list, a profile
--                 set) adds them to list; window is the page's (2.2), nil where the rows are not drawn (the search)
--   Hidden        function(element): true leaves the element out of the page and the search
--   Names         function(element): the texts the search finds the row by (strings; anything else is skipped), as the
--                 game's search tags a setting (Blizzard_SettingControls.lua); a kind without Names is not searched
--   Descriptions  function(element): the texts the broad search finds it by too
--   Options       function(element): the option the row stands for and the one beside it (an option's With), which the
--                 page's signature (WindowPage.lua) and the hovered row's help (WindowHelp.lua) follow
--   Cells         function(element): the options in a grid row's check boxes
--   Search       where a row stands for the search (Search.lua): Heading (1 for a heading that also ends the indents and
--                 the grid above it, 2 for one that does not), Indented (it hangs under its option's parent or the row
--                 above it with a smaller indent), BringsMembers (found, it brings its member options), Columns (a grid's
--                 or a table's column titles) and UnderColumns (a grid's or a table's row, which hangs under the titles
--                 above it)
-- Only this file writes lib.Internal.Kinds, and each entry whole, so the newest copy of this file decides every kind
-- and no entry mixes two copies. A newer copy that adds a kind raises this file, RowFrames.lua and RowMixins.lua
-- together. What the kinds make of a section's elements (lib.Internal.Flatten) and the lists' pooling
-- (lib.Internal.InitList) are here too: they need the kinds, not the window.

-- A standalone install loaded before any Krowi addon has no KROWI_LIBMAN and nothing to serve (Krowi_Options.lua)
if not KROWI_LIBMAN then return end
-- Not "Kinds": LibMan hangs the submodule on lib under its name, where it would read as the table of kinds below
-- (lib.Internal.Kinds)
local sub, lib = KROWI_LIBMAN:NewSubmodule("ElementKinds", 3)
if not sub then return end

-- What is not the public surface lives under lib.Internal (Krowi_Options.lua)
lib.Internal = lib.Internal or {}

-- [[ Geometry ]] --
-- The numbers that a row's builder (RowFrames.lua) and its mixin (RowMixins.lua), or two parts of the window, both use,
-- once. Each entry is a plain value, written by this file only; every other file reads it where it uses it, never into
-- a local at load, so the numbers of the newest copy of this file are the ones every file draws with.
lib.Internal.Geometry = lib.Internal.Geometry or {}
local geometry = lib.Internal.Geometry
-- A card's picture area, under its 1 px border (RowFrames.lua's Card; RowMixins.lua's CardCrop and CardRowHeight)
geometry.CardPictureHeight = 86
-- A card's border and the line under its picture (RowFrames.lua's Card), and the border again when the mouse leaves the
-- card (RowMixins.lua's SetHovered): r, g, b, a
geometry.CardBorderColor = { 1, 1, 1, 0.12 }
-- Where a tab row's Show check box stands from the row's left (RowFrames.lua's TabRow), where its help says the control
-- starts (RowMixins.lua's TabRow OnEnter)
geometry.TabCheckX = 34
-- An option row's slider (RowFrames.lua's OptionRow, RowMixins.lua's Init), and the narrower one after a check box
geometry.SliderWidth = 250
geometry.WithSliderWidth = 214
-- The help pane's width (WindowHelp.lua, WindowLayout.lua) and the window's least height (WindowMixin.lua's Init,
-- WindowLayout.lua's ApplyWidth)
geometry.HelpWidth = 380
geometry.MinHeight = 560
-- The window's width in the wide view with the help pane open (WindowLayout.lua, WindowWidth; 2.2): Retail's talent frame,
-- PlayerSpellsFrame at its maximized width (Blizzard_PlayerSpellsFrame.xml), which Krowi chose (2026-12-05,
-- Krowi_AchievementFilter's docs/work/2026-12-05-data-manager)
geometry.WideWidth = 1618

lib.Internal.Kinds = lib.Internal.Kinds or {}
local kinds = lib.Internal.Kinds

-- [[ Headings and text ]] --
kinds.Header = { Build = "HeaderRow", Height = 34, Search = { Heading = 1 } }
kinds.SubHeading = { Build = "SubHeadingRow", Height = 26, Search = { Heading = 2 } }
-- As tall as its text, wrapped to the page's width
kinds.Note = { Build = "NoteRow", Height = function(window, element)
    return window:MeasureText(element.Text, "GameFontDisable", window:PageWidth() - 32) + 8
end }

-- [[ An option ]] --
-- The With an option row draws (RowMixins.lua's Init): on a toggle any, on a select an execute, nothing else; never a
-- hidden one
local function DrawnWith(element)
    local with, optionType = element.With, element.Option.Type
    if not with or with:IsHidden() then return nil end
    if optionType == "toggle" or optionType == "select" and with.Type == "execute" then return with end
    return nil
end

kinds.Option = {
    Build = "OptionRow",
    Height = 30,
    Hidden = function(element) return element.Option:IsHidden() end,
    -- Its name, and its check box's button text or slider name
    -- A dropdown's button (a select's execute With, 2.1) shows » and is named by its label; a With the row does not draw
    -- (on a select anything but an execute, on other types anything) adds nothing
    Names = function(element)
        local with = DrawnWith(element)
        local withName = with and (with.Type == "execute" and element.Option.Type ~= "select" and with:GetButtonText() or with:GetLabel()) or nil
        return element.Option:GetLabel(), withName
    end,
    Descriptions = function(element)
        local option, with = element.Option, DrawnWith(element)
        local withDescription = with and with.GetDescription and with:GetDescription() or nil
        return option.GetDescription and option:GetDescription(), withDescription
    end,
    Options = function(element) return element.Option, element.With end,
    Search = { Indented = true },
}

-- [[ A family heading or a group's All / None ]] --
kinds.Sub = {
    Build = "SubRow",
    Height = 28,
    Names = function(element) return element.Text end,
    Search = { Indented = true, BringsMembers = true },
}

-- [[ A grid: its column titles, then a row of check boxes per line ]] --
kinds.Grid = { Expand = function(element, list)
    list[#list + 1] = { Kind = "GridHeader", Columns = element.Columns }
    for _, row in ipairs(element.Rows) do
        list[#list + 1] = { Kind = "GridRow", Label = row.Label, Cells = row.Cells }
    end
end }
kinds.GridHeader = { Build = "GridHeaderRow", Height = 34, Search = { Columns = true } }
kinds.GridRow = {
    Build = "GridRow",
    Height = 28,
    Names = function(element) return element.Label end,
    Cells = function(element) return element.Cells end,
    Search = { UnderColumns = true },
}

-- [[ A tab list: a row per tab ]] --
kinds.TabList = { Expand = function(element, list)
    for _, item in ipairs(element.Items) do
        list[#list + 1] = { Kind = "TabRow", Item = item }
    end
end }
kinds.TabRow = {
    Build = "TabRow",
    Height = 28,
    -- The name the row draws: its Show's, or the tab's own Name; an element without Item has none
    Names = function(element)
        local item = element.Item
        if not item then return nil end
        if item.Show then return item.Show:GetLabel() end
        return item.Name
    end,
    -- Its Show check box's option; a tab without one stands for no option
    Options = function(element) return element.Item and element.Item.Show end,
}

-- [[ A table: its column titles, then a row of text, icons, check boxes and buttons per line (2.2) ]] --
-- Each row gets the table's columns. The titles' row is keyed by the titles and the sort, so a new sort draws the page
-- again (WindowPage.lua's Signature reads Key); a data row by its own Key, so a new order draws it again too.
kinds.Table = { Expand = function(element, list)
    local columns = element.Columns or {}
    local key = {}
    for i, column in ipairs(columns) do
        key[i] = tostring(column.Title or "") .. "/" .. tostring(column.Sorted or "")
    end
    -- Without a title anywhere the titles' row is only a small gap (2.3), unless it sorts: its arrow and clicks stay
    local untitled = not element.OnSort
    for _, column in ipairs(columns) do
        if column.Title and column.Title ~= "" or column.Sorted then untitled = false end
    end
    list[#list + 1] = { Kind = "TableHeader", Columns = columns, OnSort = element.OnSort, Key = table.concat(key, "|"), Untitled = untitled }
    for _, row in ipairs(element.Rows or {}) do
        list[#list + 1] = { Kind = "TableRow", Columns = columns, Key = row.Key, Name = row.Name, Cells = row.Cells or {} }
    end
end }
kinds.TableHeader = { Build = "TableHeaderRow", Height = function(_, element) return element.Untitled and 4 or 34 end, Search = { Columns = true } }
kinds.TableRow = {
    Build = "TableRow",
    Height = 28,
    Names = function(element) return element.Name end,
    -- The options among its cells, column by column (a cell may be nil): the page's signature, the hover's refresh and
    -- ScrollToOption follow them, as a grid row's
    Cells = function(element)
        local options = {}
        for i = 1, #element.Columns do
            local cell = element.Cells[i]
            if cell and cell.Option then options[#options + 1] = cell.Option end
        end
        return options
    end,
    Search = { UnderColumns = true },
}

-- [[ A block: rows in a frame of their own, with an icon button that removes them (2.3) ]] --
-- Its rows are the page's own kinds, each a copy marked InBlock, so the addon's elements stay as it gave them; the first
-- carries the block's Remove. An edge above and below them keeps them off the frame, the lower one with the gap to the
-- next block. RowMixins.lua's DrawBlock draws the frame behind each row. The search finds the rows as any other.
geometry.BlockPadding, geometry.BlockGap = 6, 10

kinds.Block = { Expand = function(element, list, window)
    local rows = lib.Internal.Flatten(element.Elements, lib.Internal.Kinds, window)
    if #rows == 0 then return end
    local remove = element.Remove
    list[#list + 1] = { Kind = "BlockEdge", InBlock = true, IsTop = true, Key = remove and remove.Id or "" }
    for i, row in ipairs(rows) do
        local copy = {}
        for key, value in next, row do copy[key] = value end
        copy.InBlock, copy.Remove = true, i == 1 and remove or nil
        list[#list + 1] = copy
    end
    list[#list + 1] = { Kind = "BlockEdge", InBlock = true }
end }
kinds.BlockEdge = { Build = "BlockEdge", Height = function(_, element)
    return geometry.BlockPadding + (element.IsTop and 0 or geometry.BlockGap)
end }

-- [[ A link ]] --
kinds.Link = { Build = "LinkRow", Height = 26 }

-- [[ Cards: as many to a row as the page's width takes, each row as tall as its tallest card ]] --
-- Three on the game's page, more on a wider one (lib.Internal.CardsPerRow, RowMixins.lua; 2.2), counted once here and
-- kept on the row as Columns, which its height and its cards' width read. Without the window, or with an older
-- RowMixins.lua that cannot count them, three (lib.Internal.CardColumns). The count leads the row's Key, so the page's
-- signature (WindowPage.lua) tells rows of another width apart even when they hold the same cards.
local function CardsPerRow(window)
    local count = lib.Internal.CardsPerRow
    local width = window and window.PageWidth and window:PageWidth()
    return count and type(width) == "number" and count(width) or lib.Internal.CardColumns
end

kinds.Cards = { Expand = function(element, list, window)
    local cards, columns = element.Cards, CardsPerRow(window)
    for first = 1, #cards, columns do
        local row, names = { Kind = "CardRow", Cards = {}, Columns = columns }, {}
        for i = first, math.min(first + columns - 1, #cards) do
            row.Cards[#row.Cards + 1] = cards[i]
            names[#names + 1] = cards[i].Name or ""
        end
        row.Key = columns .. ":" .. table.concat(names, ",")
        list[#list + 1] = row
    end
end }
kinds.CardRow = { Build = "CardRow", Height = function(window, element)
    return lib.Internal.CardRowHeight(window, element)
end }

-- [[ A profile set: five option rows (2.2, docs/work/2026-12-05-profiles) ]] --
-- The set and its functions are the addon's (RowMixins.lua's header, Profiles); the library draws the rows and asks
-- before Copy From, Delete a Profile and Reset Profile. The rows are option rows, so the search, the help pane and the
-- reload bar treat them as any option. They are made once per set and kept while the set is: options made again on each
-- read would differ from the page's last signature (WindowPage.lua) and redraw it on every refresh. Their names come
-- from the library's phrases when they are read.
local profileRows = setmetatable({}, { __mode = "k" })

-- A question with the current profile's name for {current} and the chosen one's for {profile}. A table as gsub's
-- replacement puts each name in as it is, a % or a {...} in it included, and leaves a placeholder without a name.
local function Ask(phrase, current, profile)
    return (lib.L[phrase]:gsub("{(%a+)}", { current = current, profile = profile }))
end

-- The set's profiles as a dropdown's choices, sorted, without the one named without. withCurrent adds the current
-- profile when List() leaves it out: a value that is no choice is repaired while its row is drawn (RowMixins.lua,
-- SelectShown), which would switch the player's profile only because the page was drawn.
local function ProfileChoices(set, without, withCurrent)
    local choices, current, listed = {}, withCurrent and set.Current() or nil, false
    for _, name in ipairs(set.List() or {}) do
        if name == current then listed = true end
        if name ~= without then choices[#choices + 1] = { name, name } end
    end
    if current ~= nil and not listed then choices[#choices + 1] = { current, current } end
    table.sort(choices, function(a, b) return tostring(a[1]) < tostring(b[1]) end)
    return choices
end

local ProfileOption = {}
ProfileOption.__index = ProfileOption
function ProfileOption:GetLabel() return lib.L[self.Phrase] end
function ProfileOption:IsHidden() return false end
function ProfileOption:IsDisabled() return false end
function ProfileOption:Get() return nil end -- Reset Profile's; the other rows have their own
function ProfileOption:IsChanged() return false end
function ProfileOption:Reset() end
function ProfileOption:GetNeedsReload() return self.Profiles.NeedsReload == true end

local function ProfileRows(set)
    local function New(key, fields)
        fields.Profiles, fields.Id = set, set.Id and (set.Id .. "." .. key) or nil
        return { Kind = "Option", Option = setmetatable(fields, ProfileOption) }
    end
    return {
        New("current", { Type = "select", Phrase = "Current profile",
            Get = function() return set.Current() end,
            Set = function(_, name) set.Switch(name) end,
            GetValues = function() return ProfileChoices(set, nil, true) end }),
        New("new", { Type = "input", Phrase = "New profile",
            Get = function() return "" end,
            Set = function(_, name) if name and name ~= "" then set.Switch(name) end end }),
        New("copy", { Type = "select", Phrase = "Copy From", Placeholder = lib.L["Choose a profile"],
            Get = function() return nil end,
            Set = function(_, name) set.Copy(name) end,
            GetValues = function() return ProfileChoices(set, set.Current()) end,
            Confirm = function(_, name) return Ask("Overwrite {current} with a copy of {profile}?", set.Current(), name) end }),
        New("delete", { Type = "select", Phrase = "Delete a Profile", Placeholder = lib.L["Choose a profile"],
            Get = function() return nil end,
            Set = function(_, name) set.Delete(name) end,
            GetValues = function() return ProfileChoices(set, set.Current()) end,
            Confirm = function(_, name) return Ask("Delete the {profile} profile?", nil, name) end }),
        New("reset", { Type = "execute", Phrase = "Reset Profile",
            GetButtonText = function() return lib.L["Reset"] end,
            Set = function() set.Reset() end,
            Confirm = function() return Ask("Set every setting of {current} back to its default?", set.Current()) end }),
    }
end

kinds.Profiles = { Expand = function(element, list)
    local set = element.Profiles
    if type(set) ~= "table" then return end
    local rows = profileRows[set]
    if not rows then
        rows = ProfileRows(set)
        profileRows[set] = rows
    end
    for _, row in ipairs(rows) do list[#list + 1] = row end
end }

-- [[ A section's name in the search results ]] --
kinds.SearchHeading = { Build = "SearchHeadingRow", Height = 45 }

-- [[ A section's rows ]] --
-- A section's elements as rows: a kind that expands as several rows, a hidden element left out. known: the kinds the
-- page draws (lib.Internal.Kinds), nil keeps every kind (the search's rows). window: the page that draws them (2.2),
-- whose width a kind's Expand may read (Cards); nil for rows not drawn as they are (the search). A section without
-- elements (GetElements gives nil) has no rows.
function lib.Internal.Flatten(elements, known, window)
    local list = {}
    for _, element in ipairs(elements or {}) do
        local kind = lib.Internal.Kinds[element.Kind]
        if kind and kind.Expand then
            kind.Expand(element, list, window)
        elseif kind and kind.Hidden then
            if not kind.Hidden(element) then list[#list + 1] = element end
        elseif not known or known[element.Kind] then
            list[#list + 1] = element
        end
    end
    return list
end

-- [[ The lists ]] --
-- An element's height in its list: its kind's number, or what its kind's function measures
local function Extent(window, listKinds, element)
    local height = listKinds[element.Kind].Height
    if type(height) == "function" then return height(window, element) end
    return height
end

-- The rows are built in Lua, without a template, and a list pools the frames it hands out by frame type alone, so a
-- header's frame could come back for an option row (Blizzard_SharedXMLBase FrameFactory.lua). So the list hands out a
-- plain frame, and the row of the element's kind hangs on it as frame.Row, from a pool per kind; when the list lets the
-- frame go, its row goes back (docs/work/2026-11-04-krowi-options-library). Code that walks a list's frames reads
-- frame.Row. listKinds: lib.Internal.Kinds for the page, or a table in its shape (Build, Height) for the window's other
-- lists (the navigation's in WindowLayout.lua, the help pane's in WindowHelp.lua); leftPad and spacing as
-- CreateScrollBoxListLinearView takes them. A row has no height of its own (RowFrames.lua, Row): it is set to all of
-- its frame, which the list sizes by listKinds' Height.
function lib.Internal.InitList(window, scrollBox, scrollBar, listKinds, leftPad, spacing)
    local free = {} -- per kind, the rows not hung on a frame
    local function Release(host)
        local row = host.Row
        if not row then return end
        row:Hide()
        row:ClearAllPoints()
        free[row.ListKind] = free[row.ListKind] or {}
        tinsert(free[row.ListKind], row)
        host.Row = nil
    end
    local view = CreateScrollBoxListLinearView(0, 0, leftPad or 0, 0, spacing or 0)
    view:SetElementFactory(function(factory, element)
        local kind = element.Kind
        factory("Frame", function(host, data)
            if host.Row and host.Row.ListKind ~= kind then Release(host) end
            local row = host.Row
            if not row then
                row = free[kind] and tremove(free[kind])
                if not row then
                    row = lib.Internal.Build[listKinds[kind].Build](host)
                    row.ListKind = kind
                end
                row:SetParent(host)
                row:SetAllPoints(host)
                row:Show()
                host.Row = row
            end
            -- First, so a row that errors while it is drawn never keeps the block and the cross its frame had before
            if lib.Internal.DrawBlock then lib.Internal.DrawBlock(host, data, window) end -- not in an older RowMixins.lua
            if row.Init then row:Init(data, window) end
        end)
    end)
    -- A resetter replaces the pool's own, which hides the frame and clears its anchors
    view:SetFrameFactoryResetter(function(_, host)
        Release(host)
        host:Hide()
        host:ClearAllPoints()
    end)
    view:SetElementExtentCalculator(function(_, element) return Extent(window, listKinds, element) end)
    ScrollUtil.InitScrollBoxListWithScrollBar(scrollBox, scrollBar, view)
    return ScrollUtil.AddManagedScrollBarVisibilityBehavior(scrollBox, scrollBar)
end