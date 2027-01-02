--[[
    Copyright (c) 2026 Krowi
    Licensed under the terms of the LICENSE file in this repository.
]]

---@diagnostic disable: undefined-global

-- The table element (2.2, docs/work/2026-12-05-table-kind) on the library's real code: its expansion, the page's
-- signature and the search over it, and its rows on recorders: the cells' clicks, the question before a button runs,
-- the titles' sort and the help under the mouse. What only drawing shows (the placing, the art) is the test addon's
-- table step in game.

local h = ...
local LoadCopy, Option, Config, Window = h.LoadCopy, h.Option, h.Config, h.Window
local Recorder, RecordFrames, CallsTo, ScriptOf, Called = h.Recorder, h.RecordFrames, h.CallsTo, h.ScriptOf, h.Called
local Check, Internal = h.Check, h.Internal

-- [[ Stand-ins ]] --
-- What the help pane shows for a column: anything with GetLabel (RowMixins.lua's header)
local function Help(label)
    return { GetLabel = function() return label end, GetDescription = function() return label .. " explained" end }
end

-- A table of three columns (a text, a check box, a button) and two rows; the second row has no button
local function TableElement(fields)
    local deleted = {}
    local element = {
        Kind = "Table",
        Columns = {
            { Title = "Character", Width = 200, Help = Help("Character") },
            { Title = "Earned\nBy", Width = 62, Align = "CENTER", Help = Help("Earned By"), Sorted = "DESC" },
            { Title = "Delete", Width = 40, Help = Help("Delete") },
        },
        Rows = {
            { Key = "krowi", Name = "Krowi", Cells = {
                { Text = "Krowi", Sub = "Frostmane", Color = { 0.96, 0.55, 0.73 }, Atlas = "worldquest-icon-alliance" },
                { Option = Option("Earned By", { Id = "krowi.earned" }) },
                { Option = Option("Delete", { Id = "krowi.delete", Type = "execute", Set = function() deleted.krowi = true end }), Atlas = "communities-icon-redx" },
            } },
            { Key = "wyko", Name = "Wyko", Cells = {
                { Text = "Wyko" },
                { Option = Option("Earned By", { Id = "wyko.earned" }) },
            } },
        },
        Deleted = deleted,
    }
    for key, value in pairs(fields or {}) do element[key] = value end
    return element
end

-- The page's elements as the window draws them (lib.Internal.Flatten with the page's kinds)
local function Expanded(lib, element)
    return Internal(lib).Flatten({ element }, Internal(lib).Kinds)
end

-- The page's signature for a list of elements, as B18's checks read it
local function Signature(lib, elements)
    local window = Window(lib, { Saved = {}, SectionId = "first", Config = Config({ GetElements = function() return elements end }) })
    window:FillPage(ScrollBoxConstants.DiscardScrollPosition)
    return window.Signature
end

-- The builders on recorders, with font strings that measure as real ones do
local function Builders(lib)
    RecordFrames()
    local build = Internal(lib).Build
    local cell, title = build.TableCell, build.TableTitle
    build.TableCell = function(row)
        local made = cell(row)
        made.Text.GetUnboundedStringWidth = function() return 60 end
        made.Sub.GetUnboundedStringWidth = function() return 80 end
        made.Tag.GetUnboundedStringWidth = function() return 20 end
        return made
    end
    build.TableTitle = function(row)
        local made = title(row)
        made.Text.GetStringWidth = function() return 40 end
        return made
    end
    return build
end

-- A window stand-in that keeps what the rows tell it; its page is as wide as the columns' widths add up to (302) and the
-- table's margins (24), so the columns keep their own widths unless a check gives another pageWidth
local function RowWindow(lib, pageWidth)
    local told = { Changed = {}, Entered = {}, Asked = {}, Reloads = 0 }
    local window = Window(lib, {
        PageWidth = function() return pageWidth or 326 end,
        OnOptionChanged = function(_, option) told.Changed[#told.Changed + 1] = option end,
        OnRowEnter = function(_, option) told.Entered[#told.Entered + 1] = option end,
        OnRowLeave = function() end,
        AskConfirm = function(_, text, onYes) told.Asked[#told.Asked + 1] = { Text = text, OnYes = onYes } end,
        ReloadSection = function() told.Reloads = told.Reloads + 1 end,
    })
    return window, told
end

-- [[ The kind ]] --
Check("T1", "a table expands into its titles and a row per line, each row with the table's columns", function()
    local lib = LoadCopy()
    local list = Expanded(lib, TableElement())
    local kinds = {}
    for i, element in ipairs(list) do kinds[i] = element.Kind .. (element.Name and (" " .. element.Name) or "") end
    local shared = list[2].Columns == list[1].Columns and list[3].Columns == list[1].Columns
    local text = table.concat(kinds, ", ")
    return text == "TableHeader, TableRow Krowi, TableRow Wyko" and shared, text .. (shared and "" or "; columns not shared")
end)

Check("T2", "a row's options, column by column, for the signature and the hover, skipping empty and text cells", function()
    local lib = LoadCopy()
    local list = Expanded(lib, TableElement())
    local ids = {}
    for _, row in ipairs({ list[2], list[3] }) do
        for _, option in ipairs(Internal(lib).Kinds.TableRow.Cells(row)) do ids[#ids + 1] = option.Id end
    end
    local text = table.concat(ids, ", ")
    return text == "krowi.earned, krowi.delete, wyko.earned", text
end)

Check("T3", "a new sort or row order draws the page again, a ticked check box only refreshes it", function()
    local lib = LoadCopy()
    local base = Signature(lib, { TableElement() })
    local sorted = TableElement()
    sorted.Columns[2].Sorted, sorted.Columns[1].Sorted = nil, "ASC"
    local reordered = TableElement()
    reordered.Rows[1], reordered.Rows[2] = reordered.Rows[2], reordered.Rows[1]
    local ticked = TableElement()
    ticked.Rows[1].Cells[2].Option.Get = function() return true end
    local result = ("sort %s, order %s, check box %s"):format(
        Signature(lib, { sorted }) ~= base and "redraws" or "keeps",
        Signature(lib, { reordered }) ~= base and "redraws" or "keeps",
        Signature(lib, { ticked }) ~= base and "redraws" or "keeps")
    return result == "sort redraws, order redraws, check box keeps", result
end)

Check("T4", "the search finds a row by its Name and brings the titles above it", function()
    local lib = LoadCopy()
    lib.CreateWindow(Config({ GetElements = function() return { TableElement() } end }))
    local result = Internal(lib).Search("wyko", true, nil, false)
    local rows = result[1] and result[1].Sections[1].Rows or {}
    local kinds = {}
    for i, row in ipairs(rows) do kinds[i] = row.Kind .. (row.Name and (" " .. row.Name) or "") end
    local text = table.concat(kinds, ", ")
    return text == "TableHeader, TableRow Wyko", text == "" and "nothing found" or text
end)

-- [[ The rows ]] --
Check("T5", "a check box sets its option to the other value and reports it", function()
    local lib = LoadCopy()
    local build = Builders(lib)
    local window, told = RowWindow(lib)
    local row = build.TableRow(Recorder())
    local list = Expanded(lib, TableElement())
    local option = list[2].Cells[2].Option
    local set
    option.Set = function(_, value) set = value end
    row:Init(list[2], window)
    ScriptOf(row.Slots[2].Check, "OnClick")()
    return set == true and told.Changed[1] == option, ("set %s, reported %s"):format(tostring(set), told.Changed[1] == option and "yes" or "no")
end)

Check("T6", "a button runs its option, and asks first when the option has Confirm", function()
    local lib = LoadCopy()
    local build = Builders(lib)
    local element = TableElement()
    local list = Expanded(lib, element)
    -- without Confirm: runs at once
    local window, told = RowWindow(lib)
    local row = build.TableRow(Recorder())
    row:Init(list[2], window)
    ScriptOf(row.Slots[3].Button, "OnClick")()
    local plain = element.Deleted.krowi and #told.Asked == 0 and told.Changed[1] == list[2].Cells[3].Option
    -- with Confirm: asks, runs only on yes
    element.Deleted.krowi = nil
    list[2].Cells[3].Option.Confirm = function() return "Delete Krowi?" end
    local asking, toldAsking = RowWindow(lib)
    row:Init(list[2], asking)
    ScriptOf(row.Slots[3].Button, "OnClick")()
    local before = element.Deleted.krowi
    local question = toldAsking.Asked[1] and toldAsking.Asked[1].Text
    if toldAsking.Asked[1] then toldAsking.Asked[1].OnYes() end
    local after = element.Deleted.krowi
    local result = ("without Confirm %s; with Confirm asked %q, ran before yes %s, after %s"):format(plain and "ran" or "did not run",
        tostring(question), tostring(before == true), tostring(after == true))
    return plain and question == "Delete Krowi?" and not before and after, result
end)

Check("T7", "a title's click tells OnSort its column and reads the section again; without OnSort nothing happens", function()
    local lib = LoadCopy()
    local build = Builders(lib)
    local sortedBy
    local list = Expanded(lib, TableElement({ OnSort = function(column) sortedBy = column end }))
    local window, told = RowWindow(lib)
    local header = build.TableHeaderRow(Recorder())
    header:Init(list[1], window)
    ScriptOf(header.Titles[2], "OnClick")()
    local plain = Expanded(lib, TableElement())
    local quiet, toldQuiet = RowWindow(lib)
    header:Init(plain[1], quiet)
    ScriptOf(header.Titles[2], "OnClick")()
    local result = ("sorted by %s, %d reload(s); without OnSort %d reload(s)"):format(tostring(sortedBy), told.Reloads, toldQuiet.Reloads)
    return sortedBy == 2 and told.Reloads == 1 and toldQuiet.Reloads == 0, result
end)

Check("T8", "under the mouse a title and a text cell explain their column, an option cell its option", function()
    local lib = LoadCopy()
    local build = Builders(lib)
    local list = Expanded(lib, TableElement())
    local window, told = RowWindow(lib)
    local header, row = build.TableHeaderRow(Recorder()), build.TableRow(Recorder())
    header:Init(list[1], window)
    row:Init(list[2], window)
    header:OnEnter(2)
    row:OnEnter(1)
    row:OnEnter(2)
    local labels = {}
    for i, option in ipairs(told.Entered) do labels[i] = option:GetLabel() .. (option.Id and (" (" .. option.Id .. ")") or "") end
    local text = table.concat(labels, ", ")
    return text == "Earned By, Character, Earned By (krowi.earned)", text
end)

Check("T9", "a row drawn for a narrower table hides the cells it no longer has", function()
    local lib = LoadCopy()
    local build = Builders(lib)
    local window = RowWindow(lib)
    local row = build.TableRow(Recorder())
    row:Init(Expanded(lib, TableElement())[2], window)
    local narrow = TableElement()
    narrow.Columns[3] = nil
    row:Init(Expanded(lib, narrow)[2], window)
    local slot = row.Slots[3]
    local hidden = Called(slot.Button, "Hide") and Called(slot.Text, "Hide") and Called(slot.Hit, "Hide")
    local hides = #CallsTo(slot.Button, "Hide")
    return hidden and hides >= 2, ("the third cell hidden %d time(s) over two draws"):format(hides)
end)

Check("T11", "on a wider page the columns grow in proportion to fill it, on a narrower one they keep their widths", function()
    local lib = LoadCopy()
    local build = Builders(lib)
    local list = Expanded(lib, TableElement())
    local function Widths(pageWidth)
        local header = build.TableHeaderRow(Recorder())
        header:Init(list[1], RowWindow(lib, pageWidth))
        local widths = {}
        for i, width in ipairs(header.Widths) do widths[i] = ("%g"):format(width) end
        return table.concat(widths, "/") .. " from " .. ("%g"):format(header.Xs[1])
    end
    local wide, narrow = Widths(628), Widths(200)
    local result = ("on 628: %s; on 200: %s"):format(wide, narrow)
    return wide == "400/124/80 from 16" and narrow == "200/62/40 from 16", result
end)

Check("T12", "the wide view makes the window as wide as the talent frame with the pane open, the strip taking the pane's place", function()
    local lib = LoadCopy()
    local width = Internal(lib).WindowWidth
    local result = ("open %g, collapsed %g; wide open %g, wide collapsed %g"):format(width(false), width(true), width(false, true), width(true, true))
    return result == "open 1300, collapsed 950; wide open 1618, wide collapsed 1268", result
end)

Check("T13", "the column under the mouse lights on its titles (white) and its lines, and goes out as the mouse leaves", function()
    local lib = LoadCopy()
    local build = Builders(lib)
    local list = Expanded(lib, TableElement())
    local window = RowWindow(lib)
    local header, row = build.TableHeaderRow(Recorder()), build.TableRow(Recorder())
    row.ListKind = "TableRow" -- as the page's list sets it (Kinds.lua, InitList)
    window.PageScrollBox = { ForEachFrame = function(_, func) func({ Row = row }) end }
    header:Init(list[1], window)
    row:Init(list[2], window)
    local function Green(title)
        local calls = CallsTo(title.Text, "SetTextColor")
        return calls[#calls] and calls[#calls][2]
    end
    local function Last(frame)
        local shown, hidden = #CallsTo(frame, "Show"), #CallsTo(frame, "Hide")
        return shown, hidden
    end
    local shownBefore = Last(row.ColumnHover)
    row:OnEnter(2)
    local lit = Green(header.Titles[2]) == 1 and Green(header.Titles[1]) == 0.82
    local shownAfter = Last(row.ColumnHover)
    row:OnLeave()
    local out = Green(header.Titles[2]) == 0.82
    local result = ("title 2 %s, title 1 %s, the line's band %s; after leaving title 2 %s"):format(lit and "white" or "not white",
        Green(header.Titles[1]) == 0.82 and "gold" or "not gold", shownAfter > shownBefore and "shown" or "not shown", out and "gold" or "not gold")
    return lit and shownAfter > shownBefore and out, result
end)

Check("T14", "a text cell's Tag shows in its frame after the grey text", function()
    local lib = LoadCopy()
    local build = Builders(lib)
    local element = TableElement()
    element.Rows[1].Cells[1].Tag = "you"
    local row = build.TableRow(Recorder())
    row:Init(Expanded(lib, element)[2], RowWindow(lib))
    local slot = row.Slots[1]
    local text = CallsTo(slot.Tag, "SetText")
    local shown = Called(slot.Tag, "Show") and Called(slot.TagBorder[1], "Show") and Called(slot.TagBorder[4], "Show")
    local result = ("tag %q, %s"):format(tostring(text[#text] and text[#text][1]), shown and "shown with its frame" or "not shown")
    return shown and text[#text][1] == "you", result
end)

Check("T15", "on the row's own part the light and the help follow the mouse from column to column, and stop as it leaves", function()
    local lib = LoadCopy()
    local build = Builders(lib)
    local window, told = RowWindow(lib)
    local row = build.TableRow(Recorder())
    row:Init(Expanded(lib, TableElement())[2], window)
    -- The row 100 from the screen's left at scale 1: its columns start at 116 (Xs, 16 on), 316 and 378
    local cursor = 120
    row.GetLeft = function() return 100 end
    row.GetEffectiveScale = function() return 1 end
    GetCursorPosition = function() return cursor end
    row:OnEnter(true) -- the row's script passes the motion flag
    local follow = ScriptOf(row, "OnUpdate")
    cursor = 330 -- on the check boxes' column, beside the check box
    if follow then follow(row) end
    follow = ScriptOf(row, "OnUpdate")
    if follow then follow(row) end -- the same column again: nothing new
    local labels = {}
    for i, option in ipairs(told.Entered) do labels[i] = option:GetLabel() end
    row:OnLeave()
    local stopped = ScriptOf(row, "OnUpdate") == nil
    local result = ("help %s; %s"):format(table.concat(labels, ", "), stopped and "stops on leaving" or "still following")
    return table.concat(labels, ", ") == "Character, Earned By" and stopped, result
end)

-- The code review of 2026-12-05: a pooled button kept the art another table gave it
Check("T16", "an execute cell without an atlas or a texture draws no button, also on a row that drew one before", function()
    local lib = LoadCopy()
    local build = Builders(lib)
    local window = RowWindow(lib)
    local row = build.TableRow(Recorder())
    row:Init(Expanded(lib, TableElement())[2], window)
    local function Shown()
        local calls = CallsTo(row.Slots[3].Button, "SetShown")
        return calls[#calls] and calls[#calls][1]
    end
    local before = Shown()
    local bare = TableElement()
    bare.Rows[1].Cells[3].Atlas = nil
    row:Init(Expanded(lib, bare)[2], window)
    local after = Shown()
    local result = ("with an atlas %s, without %s"):format(before and "shown" or "hidden", after and "shown" or "hidden")
    return before == true and after == false, result
end)

Check("T10", "a greyed-out check box or button still passes the mouse to its row", function()
    local lib = LoadCopy()
    local build = Builders(lib)
    local slot = build.TableCell(Recorder())
    local check, button = Called(slot.Check, "SetMotionScriptsWhileDisabled", true), Called(slot.Button, "SetMotionScriptsWhileDisabled", true)
    return check and button, ("check box %s, button %s"):format(tostring(check), tostring(button))
end)

Check("T11", "a table whose titles are all empty keeps only a small gap for them, and hides them", function()
    local lib = LoadCopy()
    local build = Builders(lib)
    local element = TableElement()
    element.OnSort = nil
    for _, column in ipairs(element.Columns) do column.Title, column.Sorted = "", nil end
    local list = Expanded(lib, element)
    local height = Internal(lib).Kinds.TableHeader.Height
    local header = build.TableHeaderRow(Recorder())
    header:Init(list[1], (RowWindow(lib)))
    local hidden = #CallsTo(header.Titles[1], "Hide") > 0 and #CallsTo(header.Titles[1], "Show") == 0
    local result = ("height %d, with titles %d, titles %s"):format(height(nil, list[1]), height(nil, Expanded(lib, TableElement())[1]), hidden and "hidden" or "shown")
    return result == "height 4, with titles 34, titles hidden", result
end)

Check("T12", "one that sorts keeps its titles' row, with the arrow and the clicks", function()
    local lib = LoadCopy()
    local function Height(change)
        local element = TableElement()
        element.OnSort = nil
        for _, column in ipairs(element.Columns) do column.Title, column.Sorted = "", nil end
        change(element)
        return Internal(lib).Kinds.TableHeader.Height(nil, Expanded(lib, element)[1])
    end
    local result = ("sorted %d, sortable %d, neither %d"):format(Height(function(element) element.Columns[1].Sorted = "ASC" end),
        Height(function(element) element.OnSort = function() end end), Height(function() end))
    return result == "sorted 34, sortable 34, neither 4", result
end)

-- [[ A block (2.3) ]] --
local function BlockElement(lib)
    local removed = {}
    local first, second = { Kind = "Option", Option = Option("Kind", { Id = "part.kind" }) }, { Kind = "Note", Text = "More" }
    local remove = Option("Remove", { Id = "part.remove", Type = "execute", Set = function() removed.Done = true end })
    return { Kind = "Block", Elements = { first, second }, Remove = remove }, first, removed
end

Check("BL1", "a block expands into its rows between two edges, its Remove on the first; the addon's elements stay as they were", function()
    local lib = LoadCopy()
    local element, first = BlockElement(lib)
    local list = Expanded(lib, element)
    local parts = {}
    for i, row in ipairs(list) do parts[i] = row.Kind .. (row.InBlock and " in" or "") .. (row.Remove and " remove" or "") end
    local text = table.concat(parts, ", ") .. (first.InBlock == nil and "" or "; the element was changed")
    return text == "BlockEdge in, Option in remove, Note in, BlockEdge in" and #Expanded(lib, { Kind = "Block", Elements = {} }) == 0, text
end)

Check("BL2", "the cross runs Remove on the row it is drawn on; a row outside a block, or found by the search, has no frame", function()
    local lib = LoadCopy()
    Builders(lib)
    local element, _, removed = BlockElement(lib)
    local list = Expanded(lib, element)
    local window, told = RowWindow(lib)
    local host = Recorder()
    rawset(host, "Row", {})
    rawset(host, "Block", false)
    rawset(host, "GetFrameLevel", function() return 1 end)
    Internal(lib).DrawBlock(host, { Kind = "Note", Text = "Alone" }, window)
    local none = host.Block == false
    Internal(lib).DrawBlock(host, { Kind = "Note", InBlock = true, Tab = {} }, window)
    none = none and host.Block == false
    Internal(lib).DrawBlock(host, list[2], window)
    ScriptOf(host.Block.Remove, "OnClick")(host.Block.Remove)
    local result = ("alone and found %s; removed %s, reported %s"):format(none and "without" or "with a frame", tostring(removed.Done == true),
        tostring(told.Changed[1] == element.Remove))
    return result == "alone and found without; removed true, reported true", result
end)

Check("BL3", "the cross follows its option: hidden, greyed out, and back at a refresh; a frame that leaves the block forgets it", function()
    local lib = LoadCopy()
    Builders(lib)
    local element = BlockElement(lib)
    local hidden, disabled = true, false
    element.Remove.IsHidden, element.Remove.IsDisabled = function() return hidden end, function() return disabled end
    local host, window = Recorder(), (RowWindow(lib))
    rawset(host, "Row", {})
    rawset(host, "Block", false)
    rawset(host, "GetFrameLevel", function() return 1 end)
    Internal(lib).DrawBlock(host, Expanded(lib, element)[2], window)
    local cross = host.Block.Remove
    local result = tostring(Called(cross, "SetShown", false))
    hidden, disabled = false, true
    Internal(lib).RefreshBlock(host)
    result = result .. tostring(Called(cross, "SetShown", true)) .. tostring(Called(cross, "SetEnabled", false))
    Internal(lib).DrawBlock(host, { Kind = "Note", Text = "Alone" }, window)
    result = result .. tostring(cross.Option == nil or rawget(cross, "Option") == nil)
    return result == "truetruetruetrue", result
end)