--[[
    Copyright (c) 2026 Krowi
    Licensed under the terms of the LICENSE file in this repository.
]]

---@diagnostic disable: undefined-global

-- The wide view (2.2, docs/work/2026-12-05-table-kind; Krowi, 2026-12-05) on the library's real code: on by default,
-- off only once the player turned it off; and Overview's cards, as many to a row as the page's width takes (3 on the
-- game's page, 5 on the wide view's), counted once as the rows are made and drawn at that count. The window's widths are
-- Table.lua's T12; what only drawing shows is the test addon's wide-view and overview-cards steps in game.

local h = ...
local LoadCopy, Config, Window = h.LoadCopy, h.Config, h.Window
local Recorder, RecordFrames, CallsTo = h.Recorder, h.RecordFrames, h.CallsTo
local Check, Internal = h.Check, h.Internal

-- [[ On by default ]] --
-- The window made from an addon's saved table, as the first open makes it (lib.Internal.GetFrame: the block read and
-- checked, then Init); hasCheck false: a window from a WindowFrame.lua older than 2.2, without the check box
local function Opened(saved, hasCheck)
    h.Fresh()
    local lib = LoadCopy()
    h.StandInWindows(lib)
    local build = Internal(lib).Build
    local make = build.Window
    build.Window = function()
        local window = make()
        if hasCheck ~= false then window.WideCheck = { SetChecked = function(check, value) check.Checked = value end } end
        return window
    end
    Internal(lib).GetFrame(lib.CreateWindow(Config({ Saved = saved })))
    local frame = Internal(lib).Frame
    local shown = frame.WideView and "wide" or "normal"
    if frame.WideCheck and frame.WideCheck.Checked ~= frame.WideView then shown = shown .. " (its check box disagrees)" end
    return shown
end

Check("W1", "the window opens in the wide view unless the player turned it off", function()
    local cases = {
        ("nothing saved: %s"):format(Opened({})),
        ("a block from before 2.2: %s"):format(Opened({ Window = { PaneCollapsed = true, Changed = 5 } })),
        ("turned off: %s"):format(Opened({ Window = { WideView = false, Changed = 5 } })),
        ("turned on: %s"):format(Opened({ Window = { WideView = true, Changed = 5 } })),
        ("a stray value: %s"):format(Opened({ Window = { WideView = "no", Changed = 5 } })),
        ("without the check box: %s"):format(Opened({}, false)),
    }
    local result = table.concat(cases, "; ")
    return result == "nothing saved: wide; a block from before 2.2: wide; turned off: normal; turned on: wide; "
        .. "a stray value: wide; without the check box: normal", result
end)

-- [[ The cards in a row ]] --
-- The four widths a row has: the game's page and the wide view's, each with and without the navigation's scroll bar
local pages = { { "normal", 635 }, { "normal beside the navigation's scroll bar", 619 }, { "wide", 953 },
    { "wide beside the navigation's scroll bar", 937 } }

Check("W2", "three cards to a row on the game's page and five on the wide view's, each about the game's card width", function()
    local internal = Internal(LoadCopy())
    local normal = internal.CardWidth(635)
    local parts, ok = {}, true
    for _, page in ipairs(pages) do
        local count = internal.CardsPerRow(page[2])
        local width = internal.CardWidth(page[2], count)
        parts[#parts + 1] = ("%s %d: %d of %.1f"):format(page[1], page[2], count, width)
        local expected = page[2] > 900 and 5 or 3
        if count ~= expected or math.abs(width - normal) > 0.15 * normal then ok = false end
    end
    return ok, table.concat(parts, "; ") .. (" (the game's card %.1f)"):format(normal)
end)

-- A window stand-in whose page is width wide, with what the card rows ask of it: their text measured (each width it was
-- measured at kept in measured)
local function PageWindow(lib, wide, navScrollShown, measured)
    return Window(lib, {
        GetWidth = function() return Internal(lib).WindowWidth(false, wide) end,
        WideView = wide, NavScrollShown = navScrollShown,
        MeasureText = function(_, _, _, width)
            if measured then measured[#measured + 1] = width end
            return 12
        end,
    })
end

-- Seven cards with an icon each, as an Overview's group has them
local function CardsElement()
    local cards = {}
    for i = 1, 7 do cards[i] = { Name = "Card " .. i, Text = "What it covers", Icon = 134400 } end
    return { Kind = "Cards", Cards = cards }
end

local function Rows(list)
    local rows = {}
    for i, row in ipairs(list) do rows[i] = ("%s %d/%s"):format(row.Kind, #row.Cards, tostring(row.Columns)) end
    return table.concat(rows, ", ")
end

Check("W3", "the cards expand into rows of the page's count, which each row keeps and leads its key with", function()
    local lib = LoadCopy()
    local internal = Internal(lib)
    local normal = internal.Flatten({ CardsElement() }, internal.Kinds, PageWindow(lib, false))
    local wide = internal.Flatten({ CardsElement() }, internal.Kinds, PageWindow(lib, true, true))
    local search = internal.Flatten({ CardsElement() }) -- the search's rows: no window
    local result = ("normal: %s; wide: %s; without a window: %s; keys %s, %s"):format(Rows(normal), Rows(wide), Rows(search),
        normal[1].Key, wide[1].Key)
    return result == "normal: CardRow 3/3, CardRow 3/3, CardRow 1/3; wide: CardRow 5/5, CardRow 2/5; without a window: "
        .. "CardRow 3/3, CardRow 3/3, CardRow 1/3; keys 3:Card 1,Card 2,Card 3, 5:Card 1,Card 2,Card 3,Card 4,Card 5", result
end)

Check("W4", "the signature tells a row of the wide view from the normal view's, even with the same cards", function()
    local lib = LoadCopy()
    local elements = { { Kind = "Cards", Cards = { { Name = "Window" }, { Name = "Tooltips" } } } }
    local function Sign(wide)
        local window = PageWindow(lib, wide)
        window.Saved, window.SectionId = {}, "first"
        window.Config = Config({ GetElements = function() return elements end })
        window:FillPage(ScrollBoxConstants.DiscardScrollPosition)
        return window.Signature
    end
    local normal, wide = Sign(false), Sign(true)
    return normal ~= wide, ("normal %q, wide %q"):format(normal, wide)
end)

-- A card row drawn on recorders, as the page's list hangs it on its frame
local function CardRow(lib)
    RecordFrames()
    local row = Internal(lib).Build.CardRow(Recorder())
    return row
end

local function Widths(row)
    local widths = {}
    for i, card in ipairs(row.Cards) do
        local set, shown = CallsTo(card, "SetWidth"), CallsTo(card, "SetShown")
        local last = shown[#shown] and shown[#shown][1]
        widths[i] = last and ("%.2f"):format(set[#set][1]) or "hidden"
    end
    return table.concat(widths, " ")
end

Check("W5", "a pooled card row draws five wide cards, then three normal ones with the other two hidden", function()
    local lib = LoadCopy()
    local internal = Internal(lib)
    local row = CardRow(lib)
    local wideWindow, normalWindow = PageWindow(lib, true), PageWindow(lib, false)
    row:Init(internal.Flatten({ CardsElement() }, internal.Kinds, wideWindow)[1], wideWindow)
    local wide = Widths(row)
    row:Init(internal.Flatten({ CardsElement() }, internal.Kinds, normalWindow)[1], normalWindow)
    local normal = Widths(row)
    local result = ("wide: %s; normal: %s"):format(wide, normal)
    return result == "wide: 178.60 178.60 178.60 178.60 178.60; normal: 199.67 199.67 199.67 hidden hidden", result
end)

-- Krowi at the look gate (2026-12-05): "right side is rly close to the scrollbar, also with the original 3"
Check("W9", "the last card of a full row ends one gap (12) before the page's edge, where its scroll bar stands", function()
    local internal = Internal(LoadCopy())
    local parts, ok = {}, true
    for _, page in ipairs(pages) do
        local count = internal.CardsPerRow(page[2])
        local width = internal.CardWidth(page[2], count)
        local right = count * width + (count - 1) * 12 -- the last card's right edge, from the row's left
        parts[#parts + 1] = ("%d: %.1f free"):format(page[2], page[2] - right)
        if math.abs(page[2] - right - 12) > 0.01 then ok = false end
    end
    return ok, table.concat(parts, "; ")
end)

Check("W6", "a card row's height measures the cards' lines at their own width", function()
    local lib = LoadCopy()
    local internal = Internal(lib)
    local measured = {}
    local window = PageWindow(lib, true, false, measured)
    internal.CardRowHeight(window, internal.Flatten({ CardsElement() }, internal.Kinds, window)[1])
    local lines = {}
    for _, width in ipairs(measured) do
        if width < 1000 then lines[#lines + 1] = ("%g"):format(width) end -- the names are measured unwrapped (1000)
    end
    local result = table.concat(lines, " ")
    return result == "158.6 158.6 158.6 158.6 158.6", "lines measured at " .. result
end)

-- [[ The reload bar beside the Wide view check box ]] --
-- The code review of 2026-12-05: the check box takes room from the reload bar, and a long translation no longer fit in
-- the narrowest window. Krowi: wrap it on a second line only when it is too long, and keep it as it is otherwise.
local function ReloadFooter(lib, textWidth)
    RecordFrames()
    local text = Recorder()
    rawset(text, "GetUnboundedStringWidth", function() return textWidth end)
    -- The narrowest window (950): the body from 18, the Wide view check box's left at 450, Reload now 110 wide, so the
    -- text has 450 - 12 - 18 - 12 - 12 - 110 - 8 = 278
    local window = Window(lib, {
        ReloadText = text,
        WideCheck = { GetLeft = function() return 450 end },
        Body = { GetLeft = function() return 18 end },
        ReloadButton = { GetWidth = function() return 110 end },
    })
    window:FitReloadText()
    local width, wrap = CallsTo(text, "SetWidth"), CallsTo(text, "SetWordWrap")
    return ("width %g, %s"):format(width[#width][1], wrap[#wrap][1] and "wrapped" or "one line")
end

Check("W10", "the reload text stays on one line where it fits and wraps on two before Reload now where it does not", function()
    local lib = LoadCopy()
    local short, long = ReloadFooter(lib, 240), ReloadFooter(lib, 330)
    local result = ("240 px of text: %s; 330 px: %s"):format(short, long)
    return result == "240 px of text: width 241, one line; 330 px: width 278, wrapped", result
end)

-- [[ Two copies ]] --
Check("W7", "a newer Kinds.lua with a RowMixins.lua that cannot count the cards keeps three to a row", function()
    local lib = LoadCopy(nil, { ["RowMixins.lua"] = function(source)
        return (source:gsub("function lib%.Internal%.CardsPerRow%(", "local function CardsPerRowNotYet("))
    end })
    local internal = Internal(lib)
    local rows = internal.Flatten({ CardsElement() }, internal.Kinds, PageWindow(lib, true))
    local result = Rows(rows)
    return result == "CardRow 3/3, CardRow 3/3, CardRow 1/3", "wide: " .. result
end)

Check("W8", "a row from a Kinds.lua older than 2.2 (no count on it) draws three cards to a row", function()
    local lib = LoadCopy()
    local row = CardRow(lib)
    local element = { Kind = "CardRow", Cards = { { Name = "Window" }, { Name = "Tooltips" }, { Name = "Debug" } } }
    row:Init(element, PageWindow(lib, true))
    local result = Widths(row)
    return result == "305.67 305.67 305.67", "on the wide page: " .. result
end)
