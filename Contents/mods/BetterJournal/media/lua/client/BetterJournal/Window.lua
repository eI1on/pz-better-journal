require "ISUI/ISUIWriteJournal"
require "ISUI/ISInventoryPaneContextMenu"
require "ISUI/ISComboBox"

BetterJournal = BetterJournal or {}

local FONT_SMALL = getTextManager():getFontFromEnum(UIFont.Small):getLineHeight()
local FONT_HAND = getTextManager():getFontFromEnum(UIFont.Handwritten):getLineHeight()
local EXPORT_PREFIX = "BetterJournal_"
local PAGE_TEX_W = 1485
local PAGE_TEX_H = 1014
local COVER_TEX_W = 796
local COVER_TEX_H = 1018
local PAGE_TEXT_TOP_PAD = 30
local PAGE_TEXT_BOTTOM_PAD = 75
local PAGE_NUMBER_OFFSET = 35
local PAGE_ARROW_SIDE_PAD = 55
local PAGE_ARROW_BOTTOM_PAD = 55
local CONTROL_BAR_HEIGHT = 100
local CONTROL_BAR_TOP_PAD = 10
local CONTROL_ROW_GAP = 10
local CONTROL_GAP = 10
local CONTROL_PANEL_PAD = 15
local JOURNAL_BUTTON_HEIGHT = 30
local SWATCH_SIZE = 15
local SWATCH_GAP = 5
local FONT_COMBO_WIDTH = 110
local BUTTON_SMALL_WIDTH = 75
local BUTTON_MEDIUM_WIDTH = 85
local CONTROL_TEXT_COLOR = {r=0.94, g=0.92, b=0.86, a=1}

local JOURNAL_FONT_LIST = {
    "Handwritten",
    "Small",
    "Medium",
    "Large",
    "NewSmall",
    "NewMedium",
    "NewLarge",
    "Dialogue",
    "Code",
}

BetterJournal.itemStyles = {
    ["BetterJournal.JournalBlack"] = {
        pages = "media/ui/BetterJournal/ui_journal_pages_black.png",
        cover = "media/ui/BetterJournal/ui_journal_cover_black.png",
        left = {x=70, y=30, w=635, h=930},
        right = {x=743, y=30, w=635, h=930},
    },
    ["BetterJournal.JournalBrown"] = {
        pages = "media/ui/BetterJournal/ui_journal_pages_brown.png",
        cover = "media/ui/BetterJournal/ui_journal_cover_brown.png",
        left = {x=70, y=30, w=635, h=930},
        right = {x=743, y=30, w=635, h=930},
    },
    ["BetterJournal.SpringJournalBlack"] = {
        pages = "media/ui/BetterJournal/ui_journal_spring_pages_black.png",
        cover = "media/ui/BetterJournal/ui_journal_spring_cover_black.png",
        left = {x=40, y=30, w=620, h=930},
        right = {x=777, y=30, w=620, h=930},
    },
    ["BetterJournal.SpringJournalBrown"] = {
        pages = "media/ui/BetterJournal/ui_journal_spring_pages_brown.png",
        cover = "media/ui/BetterJournal/ui_journal_spring_cover_brown.png",
        left = {x=40, y=30, w=620, h=930},
        right = {x=777, y=30, w=620, h=930},
    },
}

local function getFullType(item)
    if item and item.getFullType then
        return item:getFullType()
    end
    return nil
end

function BetterJournal.isBetterJournal(item)
    return BetterJournal.itemStyles[getFullType(item)] ~= nil
end

local function getJournalExportFileName(journal)
    return EXPORT_PREFIX .. "Export.txt"
end

local function readTextFile(fileName)
    local reader = getFileReader(fileName, true)
    if not reader then
        return nil
    end
    local lines = {}
    local line = reader:readLine()
    while line do
        table.insert(lines, line)
        line = reader:readLine()
    end
    reader:close()
    return table.concat(lines, "\n")
end

local function writeTextFile(fileName, text)
    local writer = getFileWriter(fileName, true, false)
    if not writer then
        return false
    end
    writer:write(text or "")
    writer:close()
    return true
end

local function notify(character, text)
    if character and character.Say then
        character:Say(text)
    end
end

local function colorInfoFromName(colorName)
    if colorName == "pencil" then return ColorInfo.new(0.18, 0.18, 0.18, 1) end
    if colorName == "red" then return ColorInfo.new(0.58, 0.05, 0.04, 1) end
    if colorName == "blue" then return ColorInfo.new(0.04, 0.12, 0.48, 1) end
    return ColorInfo.new(0.05, 0.04, 0.035, 1)
end

local function getUIFont(fontName)
    return UIFont[fontName or "Handwritten"] or UIFont.Handwritten
end

local function getFontLineHeight(fontName)
    return getTextManager():getFontFromEnum(getUIFont(fontName)):getLineHeight()
end

local function trimText(text)
    return tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", "")
end

local function buildJournalExportText(pages, numberOfPages)
    local lines = {
        "# Better Journal Export",
        "# Edit text between [Page N] and [/Page]. Only pages with text are exported.",
        "",
    }
    local populated = 0
    for page = 1, numberOfPages do
        local text = trimText(pages[page])
        if text ~= "" then
            populated = populated + 1
            table.insert(lines, "[Page " .. tostring(page) .. "]")
            table.insert(lines, text)
            table.insert(lines, "[/Page]")
            table.insert(lines, "")
        end
    end
    if populated == 0 then
        table.insert(lines, "# This journal has no written pages yet.")
    end
    return table.concat(lines, "\n")
end

local function parseJournalExportText(text, numberOfPages)
    local pages = {}
    local currentPage = nil
    for line in string.gmatch((text or "") .. "\n", "(.-)\n") do
        local page = tonumber(string.match(line, "^%[Page%s+(%d+)%]$"))
        if page then
            currentPage = page
            pages[currentPage] = ""
        elseif string.match(line, "^%[/Page%]$") then
            currentPage = nil
        elseif currentPage and currentPage >= 1 and currentPage <= numberOfPages then
            if pages[currentPage] ~= "" then
                pages[currentPage] = pages[currentPage] .. "\n"
            end
            pages[currentPage] = pages[currentPage] .. line
        end
    end
    return pages
end

local BetterJournalWindow = ISUIWriteJournal:derive("BetterJournalWindow")

function BetterJournalWindow:hideWindowChrome()
    if self.pinButton then self.pinButton:setVisible(false) end
    if self.collapseButton then self.collapseButton:setVisible(false) end
    if self.closeButton then self.closeButton:setVisible(false) end
end

function BetterJournalWindow:getPageColorName(page)
    local modData = self.notebook:getModData()
    modData.BetterJournalPageColors = modData.BetterJournalPageColors or {}
    return modData.BetterJournalPageColors[page] or "black"
end

function BetterJournalWindow:setPageColorName(page, colorName)
    local modData = self.notebook:getModData()
    modData.BetterJournalPageColors = modData.BetterJournalPageColors or {}
    modData.BetterJournalPageColors[page] = colorName
    if self.notebook.transmitModData then
        self.notebook:transmitModData()
    end
end

function BetterJournalWindow:getJournalFontName()
    local modData = self.notebook:getModData()
    return modData.BetterJournalFont or "Handwritten"
end

function BetterJournalWindow:setJournalFontName(fontName)
    local modData = self.notebook:getModData()
    modData.BetterJournalFont = fontName or "Handwritten"
    if self.notebook.transmitModData then
        self.notebook:transmitModData()
    end
end

function BetterJournalWindow:getSpreadPages()
    local leftPage = (self.spread - 1) * 2 + 1
    return leftPage, leftPage + 1
end

function BetterJournalWindow:scaleRect(rect)
    local sx = self.width / PAGE_TEX_W
    local sy = self.pageHeight / PAGE_TEX_H
    return rect.x * sx, rect.y * sy, rect.w * sx, rect.h * sy
end

function BetterJournalWindow:getPageRects()
    local lx, ly, lw, lh = self:scaleRect(self.style.left)
    local rx, ry, rw, rh = self:scaleRect(self.style.right)
    return lx, ly, lw, lh, rx, ry, rw, rh
end

function BetterJournalWindow:getCoverDrawRect()
    local scale = math.min(self.pageHeight / COVER_TEX_H, self.width / COVER_TEX_W)
    local w = COVER_TEX_W * scale
    local h = COVER_TEX_H * scale
    return (self.width - w) / 2, (self.pageHeight - h) / 2, w, h
end

function BetterJournalWindow:pageForSide(side)
    local leftPage, rightPage = self:getSpreadPages()
    if side == "right" then
        return rightPage
    end
    return leftPage
end

function BetterJournalWindow:entryForSide(side)
    if side == "right" then
        return self.rightEntry
    end
    return self.leftEntry
end

function BetterJournalWindow:saveVisiblePages()
    if self.showCover then
        return
    end
    local leftPage, rightPage = self:getSpreadPages()
    self.newPage[leftPage] = self.leftEntry:getText()
    if rightPage <= self.numberOfPages then
        self.newPage[rightPage] = self.rightEntry:getText()
    end
end

function BetterJournalWindow:loadVisiblePages()
    local leftPage, rightPage = self:getSpreadPages()
    self.leftEntry:setText(self.newPage[leftPage] or "")
    self.leftEntry.javaObject:setCursorLine(0)
    self.leftEntry.javaObject:setTextColor(colorInfoFromName(self:getPageColorName(leftPage)))

    if rightPage <= self.numberOfPages then
        self.rightEntry:setText(self.newPage[rightPage] or "")
        self.rightEntry.javaObject:setCursorLine(0)
        self.rightEntry.javaObject:setTextColor(colorInfoFromName(self:getPageColorName(rightPage)))
    else
        self.rightEntry:setText("")
    end
    self:setEditingVisible(not self.showCover)
    self:updatePageControls()
end

function BetterJournalWindow:setEditingVisible(visible)
    if self.leftEntry then self.leftEntry:setVisible(visible) end
    local rightVisible = visible and self:pageForSide("right") <= self.numberOfPages
    if self.rightEntry then self.rightEntry:setVisible(rightVisible) end
    if self.leftPageLabel then self.leftPageLabel:setVisible(visible) end
    if self.rightPageLabel then self.rightPageLabel:setVisible(rightVisible) end
    if self.leftInkLabel then self.leftInkLabel:setVisible(visible) end
    if self.rightInkLabel then self.rightInkLabel:setVisible(rightVisible) end
    if self.fontLabel then self.fontLabel:setVisible(visible) end
    if self.leftColorButtons then
        for i = 1, #self.leftColorButtons do
            local button = self.leftColorButtons[i]
            button:setVisible(visible)
        end
    end
    if self.rightColorButtons then
        for i = 1, #self.rightColorButtons do
            local button = self.rightColorButtons[i]
            button:setVisible(rightVisible)
        end
    end
    if self.lockButton then self.lockButton:setVisible(visible) end
    if self.fontComboBox then self.fontComboBox:setVisible(visible) end
end

function BetterJournalWindow:getColorButtonsWidth(buttons)
    if not buttons or #buttons == 0 then
        return 0
    end
    return #buttons * SWATCH_SIZE + (#buttons - 1) * SWATCH_GAP
end

function BetterJournalWindow:layoutColorButtons(buttons, x, y)
    local currentX = x
    if buttons then
        for i = 1, #buttons do
            local button = buttons[i]
            button:setX(currentX)
            button:setY(y + math.floor((JOURNAL_BUTTON_HEIGHT - SWATCH_SIZE) / 2))
            currentX = currentX + SWATCH_SIZE + SWATCH_GAP
        end
    end
    return currentX
end

function BetterJournalWindow:getInkGroupWidth(label, buttons)
    if not label or not buttons then
        return 0
    end
    return getTextManager():MeasureStringX(label.font or self.journalFont, label.name) + SWATCH_GAP + self:getColorButtonsWidth(buttons)
end

function BetterJournalWindow:layoutInkGroup(label, buttons, x, y)
    if not label or not buttons then
        return x
    end
    local fontHgt = getTextManager():getFontFromEnum(label.font or self.journalFont):getLineHeight()
    local labelY = y + math.floor((JOURNAL_BUTTON_HEIGHT - fontHgt) / 2)
    label:setX(x)
    label:setY(labelY)
    x = x + getTextManager():MeasureStringX(label.font or self.journalFont, label.name) + SWATCH_GAP
    self:layoutColorButtons(buttons, x, y)
    return x + self:getColorButtonsWidth(buttons)
end

function BetterJournalWindow:layoutControlBar()
    local rowOneY = self.pageHeight + CONTROL_BAR_TOP_PAD
    local rowTwoY = rowOneY + JOURNAL_BUTTON_HEIGHT + CONTROL_ROW_GAP
    if self.showCover then
        if self.no then
            local panelW = BUTTON_SMALL_WIDTH + CONTROL_PANEL_PAD * 2
            local panelH = JOURNAL_BUTTON_HEIGHT + CONTROL_BAR_TOP_PAD * 2
            self.controlPanelX = (self.width - panelW) / 2
            self.controlPanelW = panelW
            self.controlPanelY = self.pageHeight
            self.controlPanelH = panelH
            self.no:setX(self.controlPanelX + CONTROL_PANEL_PAD)
            self.no:setY(rowOneY)
        end
        return
    end

    local hasInkControls = self.leftInkLabel and self.leftColorButtons and self.rightInkLabel and self.rightColorButtons
    local showRightInk = self.rightEntry and self.rightEntry:getIsVisible()
    local leftInkW = 0
    local rightInkW = 0
    if hasInkControls then
        leftInkW = self:getInkGroupWidth(self.leftInkLabel, self.leftColorButtons)
        if showRightInk then
            rightInkW = self:getInkGroupWidth(self.rightInkLabel, self.rightColorButtons)
        end
    end

    local rowOneW = 0
    if leftInkW > 0 then
        rowOneW = rowOneW + leftInkW + CONTROL_GAP
    end
    if rightInkW > 0 then
        rowOneW = rowOneW + rightInkW + CONTROL_GAP
    end
    if self.fontLabel then
        rowOneW = rowOneW + getTextManager():MeasureStringX(self.fontLabel.font or self.journalFont, self.fontLabel.name) + SWATCH_GAP
    end
    if self.fontComboBox then
        rowOneW = rowOneW + FONT_COMBO_WIDTH
    elseif rowOneW > 0 then
        rowOneW = rowOneW - CONTROL_GAP
    end

    local rowTwoW = BUTTON_MEDIUM_WIDTH + CONTROL_GAP + BUTTON_MEDIUM_WIDTH + CONTROL_GAP
    if self.lockButton then
        rowTwoW = rowTwoW + BUTTON_SMALL_WIDTH + CONTROL_GAP
    end
    rowTwoW = rowTwoW + BUTTON_SMALL_WIDTH + CONTROL_GAP + BUTTON_SMALL_WIDTH

    local panelW = math.max(rowOneW, rowTwoW) + CONTROL_PANEL_PAD * 2
    self.controlPanelX = (self.width - panelW) / 2
    self.controlPanelW = panelW
    self.controlPanelY = self.pageHeight
    self.controlPanelH = CONTROL_BAR_HEIGHT

    local rowOneX = self.controlPanelX + CONTROL_PANEL_PAD + (panelW - CONTROL_PANEL_PAD * 2 - rowOneW) / 2
    if leftInkW > 0 then
        rowOneX = self:layoutInkGroup(self.leftInkLabel, self.leftColorButtons, rowOneX, rowOneY)
        rowOneX = rowOneX + CONTROL_GAP
    end
    if rightInkW > 0 then
        rowOneX = self:layoutInkGroup(self.rightInkLabel, self.rightColorButtons, rowOneX, rowOneY)
        rowOneX = rowOneX + CONTROL_GAP
    end
    if self.fontLabel then
        local fontHgt = getTextManager():getFontFromEnum(self.fontLabel.font or self.journalFont):getLineHeight()
        self.fontLabel:setX(rowOneX)
        self.fontLabel:setY(rowOneY + math.floor((JOURNAL_BUTTON_HEIGHT - fontHgt) / 2))
        rowOneX = rowOneX + getTextManager():MeasureStringX(self.fontLabel.font or self.journalFont, self.fontLabel.name) + SWATCH_GAP
    end
    if self.fontComboBox then
        self.fontComboBox:setX(rowOneX)
        self.fontComboBox:setY(rowOneY)
    end

    local rowTwoX = self.controlPanelX + CONTROL_PANEL_PAD + (panelW - CONTROL_PANEL_PAD * 2 - rowTwoW) / 2
    self.importButton:setX(rowTwoX)
    self.importButton:setY(rowTwoY)
    rowTwoX = rowTwoX + BUTTON_MEDIUM_WIDTH + CONTROL_GAP
    self.exportButton:setX(rowTwoX)
    self.exportButton:setY(rowTwoY)
    rowTwoX = rowTwoX + BUTTON_MEDIUM_WIDTH + CONTROL_GAP
    if self.lockButton then
        self.lockButton:setX(rowTwoX)
        self.lockButton:setY(rowTwoY)
        rowTwoX = rowTwoX + BUTTON_SMALL_WIDTH + CONTROL_GAP
    end
    self.yes:setX(rowTwoX)
    self.yes:setY(rowTwoY)
    rowTwoX = rowTwoX + BUTTON_SMALL_WIDTH + CONTROL_GAP
    self.no:setX(rowTwoX)
    self.no:setY(rowTwoY)
end

function BetterJournalWindow:applyJournalUIFont()
    local font = self.journalFont or UIFont.Handwritten
    self:updateLabelFont(self.leftInkLabel, font)
    self:updateLabelFont(self.rightInkLabel, font)
    self:updateLabelFont(self.fontLabel, font)
    self:updateLabelFont(self.leftPageLabel, font)
    self:updateLabelFont(self.rightPageLabel, font)
    if self.fontComboBox then self.fontComboBox.font = font end
    if self.exportButton then self.exportButton:setFont(font) end
    if self.importButton then self.importButton:setFont(font) end
    if self.previousPage then self.previousPage:setFont(font) end
    if self.nextPage then self.nextPage:setFont(font) end
    if self.yes then self.yes:setFont(font) end
    if self.no then self.no:setFont(font) end
    if self.lockButton then self.lockButton:setFont(font) end
end

function BetterJournalWindow:updateLabelFont(label, font)
    if label then
        local fontHgt = getTextManager():getFontFromEnum(font):getLineHeight()
        label.font = font
        label:setHeight(fontHgt)
        label:setWidth(getTextManager():MeasureStringX(font, label.name))
    end
end

function BetterJournalWindow:updatePageControls()
    local pageTextColor = {r=0.03, g=0.025, b=0.02, a=1}
    local coverTextColor = {r=0.92, g=0.86, b=0.72, a=1}
    local activeTextColor = self.showCover and coverTextColor or pageTextColor
    local coverX, coverY, coverW, coverH = self:getCoverDrawRect()
    self:layoutControlBar()

    if self.previousPage then
        self.previousPage:setVisible(not self.showCover)
        self.previousPage:setEnable(true)
        self.previousPage.textColor = pageTextColor
    end
    if self.nextPage then
        self.nextPage:setVisible(self.showCover or self.spread < self.spreadCount)
        self.nextPage:setEnable(true)
        self.nextPage.textColor = activeTextColor
        if self.showCover then
            self.nextPage:setX(coverX + coverW - 90)
            self.nextPage:setY(coverY + coverH - 85)
        end
    end
    if self.exportButton then
        self.exportButton.textColor = CONTROL_TEXT_COLOR
        self.importButton.textColor = CONTROL_TEXT_COLOR
        self.yes.textColor = CONTROL_TEXT_COLOR
        self.no.textColor = CONTROL_TEXT_COLOR
        if self.lockButton then self.lockButton.textColor = CONTROL_TEXT_COLOR end
        if self.showCover then
            self.exportButton:setVisible(false)
            self.importButton:setVisible(false)
            self.yes:setVisible(false)
            self.no:setVisible(true)
        else
            self.exportButton:setVisible(true)
            self.importButton:setVisible(true)
            self.yes:setVisible(true)
            self.no:setVisible(true)
            if self.previousPage then
                self.previousPage:setX(PAGE_ARROW_SIDE_PAD)
                self.previousPage:setY(self.pageHeight - PAGE_ARROW_BOTTOM_PAD)
            end
            if self.nextPage then
                self.nextPage:setX(self.width - PAGE_ARROW_SIDE_PAD - 35)
                self.nextPage:setY(self.pageHeight - PAGE_ARROW_BOTTOM_PAD)
            end
        end
    end
    if self.leftPageLabel and not self.showCover then
        local leftPage, rightPage = self:getSpreadPages()
        local lx, ly, lw, lh, rx, ry, rw, rh = self:getPageRects()
        self.leftPageLabel.name = tostring(leftPage)
        self.leftPageLabel:setX(lx + (lw - getTextManager():MeasureStringX(self.leftPageLabel.font or self.journalFont, self.leftPageLabel.name)) / 2)
        self.leftPageLabel:setY(ly + lh - PAGE_NUMBER_OFFSET)
        if rightPage <= self.numberOfPages then
            self.rightPageLabel.name = tostring(rightPage)
            self.rightPageLabel:setX(rx + (rw - getTextManager():MeasureStringX(self.rightPageLabel.font or self.journalFont, self.rightPageLabel.name)) / 2)
            self.rightPageLabel:setY(ry + rh - PAGE_NUMBER_OFFSET)
        end
    end
end

function BetterJournalWindow:makeButton(x, y, w, h, title, internal, tooltip, side)
    local button = ISButton:new(x, y, w, h, title, self, BetterJournalWindow.onClick)
    button.internal = internal
    button.side = side
    button:initialise()
    button:instantiate()
    button:setFont(self.journalFont or UIFont.Handwritten)
    button.textColor = {r=0.03, g=0.025, b=0.02, a=1}
    button.borderColor = {r=0, g=0, b=0, a=0}
    button.backgroundColor = {r=0, g=0, b=0, a=0}
    button.backgroundColorMouseOver = {r=0, g=0, b=0, a=0}
    if tooltip then
        button:setTooltip(tooltip)
    end
    self:addChild(button)
    return button
end

function BetterJournalWindow:makeColorButtons(side)
    local colors = {
        {name="black", tag="Pen", r=0.05, g=0.04, b=0.035, tooltip=getText("Tooltip_Map_NeedBlackPen")},
        {name="pencil", tag="Pencil", r=0.18, g=0.18, b=0.18, tooltip=getText("Tooltip_Map_NeedPencil")},
        {name="red", tag="RedPen", r=0.58, g=0.05, b=0.04, tooltip=getText("Tooltip_Map_NeedRedPen")},
        {name="blue", tag="BluePen", r=0.04, g=0.12, b=0.48, tooltip=getText("Tooltip_Map_NeedBluePen")},
    }
    local inv = self.character:getInventory()
    local buttons = {}
    for i = 1, #colors do
        local info = colors[i]
        local button = self:makeButton(0, 0, SWATCH_SIZE, SWATCH_SIZE, "", "COLOR", info.tooltip, side)
        button.colorName = info.name
        button.backgroundColor = {r=info.r, g=info.g, b=info.b, a=0.9}
        button.backgroundColorMouseOver = {r=info.r, g=info.g, b=info.b, a=1}
        button.borderColor = {r=0.92, g=0.9, b=0.84, a=0.95}
        button.enable = inv:containsTagRecurse(info.tag) or inv:containsTypeRecurse(info.tag)
        table.insert(buttons, button)
    end
    if side == "right" then
        self.rightColorButtons = buttons
    else
        self.leftColorButtons = buttons
    end
end

function BetterJournalWindow:makeFontComboBox()
    local comboBox = ISComboBox:new(0, 0, FONT_COMBO_WIDTH, JOURNAL_BUTTON_HEIGHT, self, BetterJournalWindow.onFontChanged)
    comboBox.font = self.journalFont or UIFont.Handwritten
    comboBox.backgroundColor = {r=0.02, g=0.018, b=0.015, a=0.85}
    comboBox.backgroundColorMouseOver = {r=0.04, g=0.035, b=0.03, a=0.95}
    comboBox.borderColor = {r=0.2, g=0.17, b=0.14, a=0.85}
    comboBox.textColor = CONTROL_TEXT_COLOR
    comboBox:initialise()
    comboBox:instantiate()
    for i = 1, #JOURNAL_FONT_LIST do
        comboBox:addOption(JOURNAL_FONT_LIST[i])
    end
    comboBox:select(self:getJournalFontName())
    comboBox:setToolTipMap({defaultTooltip=getText("Tooltip_BetterJournal_Font")})
    self:addChild(comboBox)
    return comboBox
end

function BetterJournalWindow:makeEntry(rect)
    local x, y, w, h = self:scaleRect(rect)
    local topPad = PAGE_TEXT_TOP_PAD * (self.pageHeight / PAGE_TEX_H)
    local bottomPad = PAGE_TEXT_BOTTOM_PAD * (self.pageHeight / PAGE_TEX_H)
    y = y + topPad
    h = h - topPad - bottomPad
    local entry = ISTextEntryBox:new("", x, y, w, h)
    entry.font = self.journalFont
    entry:initialise()
    entry:instantiate()
    entry:setMultipleLine(true)
    entry.javaObject:setMaxLines(math.floor(h / self.fontLineHeight))
    entry.javaObject:setMaxTextLength(math.floor(h / self.fontLineHeight) * 100)
    entry.backgroundColor = {r=0, g=0, b=0, a=0}
    entry.borderColor = {r=0, g=0, b=0, a=0}
    entry:setHasFrame(false)
    if self.locked then
        entry:setEditable(false)
        entry.borderColor = {r=0, g=0, b=0, a=0}
        entry:setHasFrame(false)
    end
    self:addChild(entry)
    return entry
end

function BetterJournalWindow:replaceEntry(side)
    local oldEntry = self:entryForSide(side)
    local text = oldEntry:getText()
    local visible = oldEntry:getIsVisible()
    local editable = oldEntry:isEditable()
    self:removeChild(oldEntry)
    local newEntry = self:makeEntry(side == "right" and self.style.right or self.style.left)
    newEntry:setText(text)
    newEntry:setVisible(visible)
    self:setEntryEditable(newEntry, editable)
    if side == "right" then
        self.rightEntry = newEntry
    else
        self.leftEntry = newEntry
        self.entry = newEntry
    end
end

function BetterJournalWindow:applyJournalFont(fontName)
    self:saveVisiblePages()
    self:setJournalFontName(fontName)
    self.journalFontName = fontName
    self.journalFont = getUIFont(fontName)
    self.fontLineHeight = getFontLineHeight(fontName)
    self:applyJournalUIFont()
    if self.leftEntry then
        self:replaceEntry("left")
    end
    if self.rightEntry then
        self:replaceEntry("right")
    end
    if not self.showCover then
        self:loadVisiblePages()
    end
end

function BetterJournalWindow:onFontChanged(comboBox)
    local selectedFont = comboBox:getSelectedText()
    if selectedFont then
        self:applyJournalFont(selectedFont)
    end
end

function BetterJournalWindow:setEntryEditable(entry, editable)
    entry:setEditable(editable)
    entry.borderColor = {r=0, g=0, b=0, a=0}
    entry:setHasFrame(false)
end

function BetterJournalWindow:initialise()
    ISCollapsableWindowJoypad.initialise(self)
    self:hideWindowChrome()

    self.journalFontName = self:getJournalFontName()
    self.journalFont = getUIFont(self.journalFontName)
    self.fontLineHeight = getFontLineHeight(self.journalFontName)
    self.title = { getText = function() return self.notebook:getName() end }
    self.leftEntry = self:makeEntry(self.style.left)
    self.rightEntry = self:makeEntry(self.style.right)
    self.entry = self.leftEntry

    if not self.locked then
        self.leftInkLabel = ISLabel:new(0, 0, FONT_SMALL, getText("IGUI_BetterJournal_LeftInk"), CONTROL_TEXT_COLOR.r, CONTROL_TEXT_COLOR.g, CONTROL_TEXT_COLOR.b, CONTROL_TEXT_COLOR.a, UIFont.Small, false)
        self.leftInkLabel:initialise()
        self.leftInkLabel:instantiate()
        self:addChild(self.leftInkLabel)
        self.rightInkLabel = ISLabel:new(0, 0, FONT_SMALL, getText("IGUI_BetterJournal_RightInk"), CONTROL_TEXT_COLOR.r, CONTROL_TEXT_COLOR.g, CONTROL_TEXT_COLOR.b, CONTROL_TEXT_COLOR.a, UIFont.Small, false)
        self.rightInkLabel:initialise()
        self.rightInkLabel:instantiate()
        self:addChild(self.rightInkLabel)
        self.fontLabel = ISLabel:new(0, 0, FONT_SMALL, getText("IGUI_BetterJournal_Font"), CONTROL_TEXT_COLOR.r, CONTROL_TEXT_COLOR.g, CONTROL_TEXT_COLOR.b, CONTROL_TEXT_COLOR.a, self.journalFont, false)
        self.fontLabel:initialise()
        self.fontLabel:instantiate()
        self:addChild(self.fontLabel)
        self.lockButton = self:makeButton(0, 0, BUTTON_SMALL_WIDTH, JOURNAL_BUTTON_HEIGHT, getText("IGUI_BetterJournal_Lock"), "LOCKBOOK", getText("Tooltip_Journal_Lock"))
        self:makeColorButtons("left")
        self:makeColorButtons("right")
        self.fontComboBox = self:makeFontComboBox()
        if self.notebook:getLockedBy() then
            self.lockButton.internal = "UNLOCKBOOK"
            self.lockButton:setTitle(getText("IGUI_BetterJournal_Unlock"))
            self.lockButton:setTooltip(getText("Tooltip_Journal_UnLock"))
            self:setEntryEditable(self.leftEntry, false)
            self:setEntryEditable(self.rightEntry, false)
        end
    end

    self.exportButton = self:makeButton(0, 0, BUTTON_MEDIUM_WIDTH, JOURNAL_BUTTON_HEIGHT, getText("IGUI_BetterJournal_Export"), "EXPORTJOURNAL", getText("Tooltip_BetterJournal_ExportJournal"))
    self.importButton = self:makeButton(0, 0, BUTTON_MEDIUM_WIDTH, JOURNAL_BUTTON_HEIGHT, getText("IGUI_BetterJournal_Import"), "IMPORTJOURNAL", getText("Tooltip_BetterJournal_ImportJournal"))
    self.previousPage = self:makeButton(10, self.height - 45, 35, 35, "<", "PREVIOUSPAGE", getText("IGUI_BetterJournal_PreviousPage"))
    self.nextPage = self:makeButton(self.width - 45, self.height - 45, 35, 35, ">", "NEXTPAGE", getText("IGUI_BetterJournal_NextPage"))
    self.yes = self:makeButton(0, 0, BUTTON_SMALL_WIDTH, JOURNAL_BUTTON_HEIGHT, getText("UI_Ok"), "OK")
    self.no = self:makeButton(0, 0, BUTTON_SMALL_WIDTH, JOURNAL_BUTTON_HEIGHT, getText("UI_Cancel"), "CANCEL")

    self.leftPageLabel = ISLabel:new(0, 0, FONT_HAND, "", 0.03, 0.025, 0.02, 1, UIFont.Handwritten, false)
    self.leftPageLabel:initialise()
    self.leftPageLabel:instantiate()
    self:addChild(self.leftPageLabel)
    self.rightPageLabel = ISLabel:new(0, 0, FONT_HAND, "", 0.03, 0.025, 0.02, 1, UIFont.Handwritten, false)
    self.rightPageLabel:initialise()
    self.rightPageLabel:instantiate()
    self:addChild(self.rightPageLabel)

    self.showCover = true
    self:applyJournalUIFont()
    self:setEditingVisible(false)
    self:updatePageControls()
end

function BetterJournalWindow:writePagesToItem()
    for i = 1, self.numberOfPages do
        self.notebook:addPage(i, self.newPage[i] or "")
    end
end

function BetterJournalWindow:getActiveEntryAndPage()
    if self.rightEntry and self.rightEntry:isFocused() and self.rightEntry:getIsVisible() then
        return self.rightEntry, self:pageForSide("right")
    end
    return self.leftEntry, self:pageForSide("left")
end

function BetterJournalWindow:onClick(button)
    if button.internal == "NEXTPAGE" then
        if self.showCover then
            self.showCover = false
            self.spread = 1
            self:loadVisiblePages()
            self:setEditingVisible(true)
        else
            self:saveVisiblePages()
            self.spread = math.min(self.spread + 1, self.spreadCount)
            self:loadVisiblePages()
        end
    elseif button.internal == "PREVIOUSPAGE" then
        if not self.showCover then
            self:saveVisiblePages()
            if self.spread == 1 then
                self.showCover = true
                self:setEditingVisible(false)
            else
                self.spread = self.spread - 1
                self:loadVisiblePages()
            end
        end
    elseif button.internal == "DELETEPAGE" then
        local page = self:pageForSide(button.side)
        local entry = self:entryForSide(button.side)
        self.newPage[page] = ""
        entry:setText("")
        entry.javaObject:setCursorLine(0)
    elseif button.internal == "LOCKBOOK" then
        self.lockButton.internal = "UNLOCKBOOK"
        self.lockButton:setTitle(getText("IGUI_BetterJournal_Unlock"))
        self.notebook:setLockedBy(self.character:getUsername())
        self:setEntryEditable(self.leftEntry, false)
        self:setEntryEditable(self.rightEntry, false)
        self.lockButton:setTooltip(getText("Tooltip_Journal_UnLock"))
    elseif button.internal == "UNLOCKBOOK" then
        self.lockButton.internal = "LOCKBOOK"
        self.lockButton:setTitle(getText("IGUI_BetterJournal_Lock"))
        self.notebook:setLockedBy(nil)
        self:setEntryEditable(self.leftEntry, true)
        self:setEntryEditable(self.rightEntry, true)
        self.lockButton:setTooltip(getText("Tooltip_Journal_Lock"))
    elseif button.internal == "EXPORTJOURNAL" then
        self:saveVisiblePages()
        local fileName = getJournalExportFileName(self.notebook)
        if writeTextFile(fileName, buildJournalExportText(self.newPage, self.numberOfPages)) then
            notify(self.character, getText("IGUI_BetterJournal_Exported", fileName))
        end
    elseif button.internal == "IMPORTJOURNAL" then
        local fileName = getJournalExportFileName(self.notebook)
        local text = readTextFile(fileName)
        if text ~= nil then
            local pages = parseJournalExportText(text, self.numberOfPages)
            for page = 1, self.numberOfPages do
                self.newPage[page] = pages[page] or ""
            end
            if not self.showCover then
                self:loadVisiblePages()
            end
            notify(self.character, getText("IGUI_BetterJournal_Imported", fileName))
        else
            notify(self.character, getText("IGUI_BetterJournal_ImportMissing", fileName))
        end
    elseif button.internal == "COLOR" then
        if button.enable then
            local entry, page
            if button.side then
                page = self:pageForSide(button.side)
                entry = self:entryForSide(button.side)
            else
                entry, page = self:getActiveEntryAndPage()
            end
            self:setPageColorName(page, button.colorName)
            entry.javaObject:setTextColor(colorInfoFromName(button.colorName))
            entry:focus()
        end
    elseif button.internal == "OK" then
        self:saveVisiblePages()
        self:writePagesToItem()
        self:destroy()
    elseif button.internal == "CANCEL" then
        self:destroy()
    end

    self:updatePageControls()
    self:hideWindowChrome()
end

function BetterJournalWindow:setJoypadButtons(joypadData)
end

function BetterJournalWindow:prerender()
    self:hideWindowChrome()
    if self.showCover then
        local x, y, w, h = self:getCoverDrawRect()
        self:drawTextureScaled(self.coverTexture, x, y, w, h, 1, 1, 1, 1)
    else
        self:drawTextureScaled(self.pageTexture, 0, 0, self.width, self.pageHeight, 1, 1, 1, 1)
    end
    local panelX = self.controlPanelX or 0
    local panelY = self.controlPanelY or self.pageHeight
    local panelW = self.controlPanelW or self.width
    local panelH = self.controlPanelH or CONTROL_BAR_HEIGHT
    self:drawRect(panelX, panelY, panelW, panelH, 0.86, 0.045, 0.04, 0.035)
    self:drawRectBorder(panelX, panelY, panelW, panelH, 0.55, 0.15, 0.13, 0.11)
end

function BetterJournalWindow:render()
end

function BetterJournalWindow:new(x, y, width, height, target, onclick, character, notebook, defaultEntryText, title, lineNumber, editable, numberOfPages)
    local o = ISUIWriteJournal.new(self, x, y, width, height, target, onclick, character, notebook, defaultEntryText, title, lineNumber, editable, numberOfPages)
    setmetatable(o, self)
    self.__index = self
    o.style = BetterJournal.itemStyles[getFullType(notebook)] or BetterJournal.itemStyles["BetterJournal.JournalBlack"]
    o.pageTexture = getTexture(o.style.pages)
    o.coverTexture = getTexture(o.style.cover)
    o.pageHeight = height - CONTROL_BAR_HEIGHT
    o.backgroundColor = {r=0, g=0, b=0, a=0}
    o.borderColor = {r=0, g=0, b=0, a=0}
    o.spread = 1
    o.spreadCount = math.ceil(numberOfPages / 2)
    o.showCover = true
    o.locked = not editable
    if notebook:getLockedBy() and notebook:getLockedBy() ~= character:getUsername() and not isAdmin() then
        o.locked = true
        o.numberOfPages = notebook:getCustomPages():size()
        o.spreadCount = math.ceil(o.numberOfPages / 2)
    end
    o:setResizable(false)
    return o
end

local vanillaOnWriteSomething = ISInventoryPaneContextMenu.onWriteSomething

ISInventoryPaneContextMenu.onWriteSomething = function(notebook, editable, player)
    if not BetterJournal.isBetterJournal(notebook) then
        return vanillaOnWriteSomething(notebook, editable, player)
    end

    local playerObj = getSpecificPlayer(player)
    local maxW = getPlayerScreenWidth(player) - 60
    local maxPageH = getPlayerScreenHeight(player) - 70 - CONTROL_BAR_HEIGHT
    local width = math.min(1100, maxW)
    local pageHeight = width * PAGE_TEX_H / PAGE_TEX_W
    if pageHeight > maxPageH then
        pageHeight = maxPageH
        width = pageHeight * PAGE_TEX_W / PAGE_TEX_H
    end
    local modal = BetterJournalWindow:new(0, 0, width, pageHeight + CONTROL_BAR_HEIGHT, nil, nil, playerObj, notebook, notebook:seePage(1), notebook:getName(), 22, editable, notebook:getPageToWrite())
    modal:initialise()
    modal:addToUIManager()
    if JoypadState.players[player + 1] then
        setJoypadFocus(player, modal)
    end
end
