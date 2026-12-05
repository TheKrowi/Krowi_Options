--[[
    Copyright (c) 2026 Krowi
    Licensed under the terms of the LICENSE file in this repository.
]]

---@diagnostic disable: undefined-global

if not KROWI_LIBMAN then return end -- a standalone install loaded before any Krowi addon (Krowi_Options.lua)
local lib = KROWI_LIBMAN:GetCurrentLibrary(true)
if not lib then return end

-- true: every copy of the library adds its phrases, so a newer copy's code finds the ones it added; where two copies
-- have the same phrase, the last-loaded copy's translation stays (CLAUDE.md, known debt)
local L = lib.Localization.NewLocale("ruRU", true)
if not L then return end

-- [[ Everything after this line is automatically generated from CurseForge and is not meant for manual edit - SOURCETOKEN - AUTOGENTOKEN ]] --

L["All"] = "Все"
L["Choose a profile"] = "Выберите профиль"
L["Copy From"] = "Скопировать из"
L["Current profile"] = "Текущий профиль"
L["Default: {value}"] = "По умолчанию: {value}"
L["Defaults"] = "По умолчанию"
L["Delete a Profile"] = "Удалить профиль"
L["Delete the {profile} profile?"] = "Удалить профиль {profile}?"
L["Help Search Broad"] = "Отметьте «Искать в описаниях», чтобы находить также настройки по тому, что они делают."
L["Help Search Names"] = "Находит настройки по названию. Меняйте их прямо здесь или нажмите на название раздела, чтобы открыть его."
L["How it works"] = "Как это работает"
L["New profile"] = "Новый профиль"
L["None"] = "Нету"
L["Not bound"] = "Не назначено"
L["Not in combat"] = "Не в бою"
L["Nothing found."] = "Ничего не найдено."
L["Overview"] = "Обзор"
L["Overwrite {current} with a copy of {profile}?"] = "Перезаписать профиль {current} копией профиля {profile}?"
L["Press a key"] = "Нажмите клавишу"
L["Reload now"] = "Перезагрузить сейчас"
L["Reset"] = "Сбросить"
L["Reset Profile"] = "Сбросить профиль"
L["Search"] = "Поиск"
L["Search all tabs"] = "Искать во всех вкладках"
L["Search descriptions"] = "Искать в описаниях"
L["Wide view"] = "Широкий вид"
L["Search results"] = "Результаты Поиска"
L["Set every option of {section} back to its default?"] = "Вернуть все настройки раздела {section} к значениям по умолчанию?"
L["Set every setting of {current} back to its default?"] = "Вернуть все настройки профиля {current} к значениям по умолчанию?"
L["Show me"] = "Показать"
L["Some changes take effect after a reload."] = "Некоторые изменения вступят в силу после перезагрузки."
L["{count} changed"] = "Изменено: {count}"