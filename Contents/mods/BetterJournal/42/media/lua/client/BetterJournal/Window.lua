require("ISUI/ISCollapsableWindowJoypad")
require("ISUI/ISInventoryPaneContextMenu")
require("ISUI/ISButton")
require("ISUI/ISComboBox")
require("ISUI/ISLabel")
require("ISUI/ISTextEntryBox")
require("TimedActions/ISWriteSomething")

BetterJournal = BetterJournal or {}

local PAGE_TEX_W = 1485
local PAGE_TEX_H = 1014
local COVER_TEX_W = 796
local COVER_TEX_H = 1018
local CONTROL_BAR_HEIGHT = 105
local CONTROL_PANEL_PAD = 15
local CONTROL_TOP_PAD = 10
local CONTROL_ROW_GAP = 10
local CONTROL_GAP = 10
local BUTTON_H = 25
local BUTTON_W_SMALL = 75
local BUTTON_W_MEDIUM = 85
local FONT_COMBO_W = 125
local SWATCH_SIZE = 20
local SWATCH_GAP = 5
local PAGE_ARROW_SIZE = 35
local PAGE_ARROW_SIDE_PAD = 25
local PAGE_ARROW_BOTTOM_PAD = 50
local COVER_ARROW_PAD_X = 85
local COVER_ARROW_PAD_Y = 90
local PAGE_NUMBER_PAD = 10
local EXPORT_FILE_NAME = "BetterJournal_Export.txt"

local CONTROL_FONT = UIFont.Small
local DEFAULT_JOURNAL_FONT = "Handwritten"
local CONTROL_TEXT = { r = 0.94, g = 0.92, b = 0.86, a = 1 }
local PAGE_TEXT = { r = 0.03, g = 0.025, b = 0.02, a = 1 }
local COVER_TEXT = { r = 0.92, g = 0.86, b = 0.72, a = 1 }

local JOURNAL_FONT_OPTIONS = {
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

local INK_OPTIONS = {
	{
		name = "black",
		itemType = "Pen",
		tagName = "PEN",
		color = ColorInfo.new(0.05, 0.04, 0.035, 1),
		tooltip = "Tooltip_Map_NeedBlackPen",
	},
	{
		name = "pencil",
		itemType = "Pencil",
		tagName = "PENCIL",
		color = ColorInfo.new(0.18, 0.18, 0.18, 1),
		tooltip = "Tooltip_Map_NeedPencil",
	},
	{
		name = "red",
		itemType = "RedPen",
		tagName = "RED_PEN",
		color = ColorInfo.new(0.58, 0.05, 0.04, 1),
		tooltip = "Tooltip_Map_NeedRedPen",
	},
	{
		name = "blue",
		itemType = "BluePen",
		tagName = "BLUE_PEN",
		color = ColorInfo.new(0.04, 0.12, 0.48, 1),
		tooltip = "Tooltip_Map_NeedBluePen",
	},
	{
		name = "green",
		itemType = "GreenPen",
		tagName = "GREEN_PEN",
		color = ColorInfo.new(0.06, 0.39, 0.17, 1),
		tooltip = "Tooltip_Map_NeedGreenPen",
	},
}

BetterJournal.itemStyles = {
	["BetterJournal.JournalBlack"] = {
		pages = "media/ui/BetterJournal/ui_journal_pages_black.png",
		cover = "media/ui/BetterJournal/ui_journal_cover_black.png",
		left = { x = 70, y = 30, w = 635, h = 930 },
		right = { x = 743, y = 30, w = 635, h = 930 },
	},
	["BetterJournal.JournalBrown"] = {
		pages = "media/ui/BetterJournal/ui_journal_pages_brown.png",
		cover = "media/ui/BetterJournal/ui_journal_cover_brown.png",
		left = { x = 70, y = 30, w = 635, h = 930 },
		right = { x = 743, y = 30, w = 635, h = 930 },
	},
	["BetterJournal.SpringJournalBlack"] = {
		pages = "media/ui/BetterJournal/ui_journal_spring_pages_black.png",
		cover = "media/ui/BetterJournal/ui_journal_spring_cover_black.png",
		left = { x = 40, y = 30, w = 620, h = 930 },
		right = { x = 777, y = 30, w = 620, h = 930 },
	},
	["BetterJournal.SpringJournalBrown"] = {
		pages = "media/ui/BetterJournal/ui_journal_spring_pages_brown.png",
		cover = "media/ui/BetterJournal/ui_journal_spring_cover_brown.png",
		left = { x = 40, y = 30, w = 620, h = 930 },
		right = { x = 777, y = 30, w = 620, h = 930 },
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

local function getUIFont(fontName)
	return UIFont[fontName or DEFAULT_JOURNAL_FONT] or UIFont.Handwritten
end

local function getFontLineHeight(font)
	return getTextManager():getFontFromEnum(font):getLineHeight()
end

local function measure(font, text)
	return getTextManager():MeasureStringX(font, tostring(text or ""))
end

local function trimText(text)
	return tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", "")
end

local function getItemTag(tagName, itemType)
	if ItemTag then
		if tagName == "PEN" and ItemTag.PEN then
			return ItemTag.PEN
		end
		if tagName == "PENCIL" and ItemTag.PENCIL then
			return ItemTag.PENCIL
		end
		if tagName == "RED_PEN" and ItemTag.RED_PEN then
			return ItemTag.RED_PEN
		end
		if tagName == "BLUE_PEN" and ItemTag.BLUE_PEN then
			return ItemTag.BLUE_PEN
		end
		if tagName == "GREEN_PEN" and ItemTag.GREEN_PEN then
			return ItemTag.GREEN_PEN
		end
		if ItemTag.get and ResourceLocation and itemType then
			return ItemTag.get(ResourceLocation.of(itemType))
		end
	end
	return nil
end

local function inventoryHasInk(inventory, info)
	if not inventory then
		return true
	end
	local tag = getItemTag(info.tagName, info.itemType)
	if tag and inventory:containsTagRecurse(tag) then
		return true
	end
	return inventory:containsTypeRecurse(info.itemType)
end

local function colorInfoFromName(colorName)
	for i = 1, #INK_OPTIONS do
		local info = INK_OPTIONS[i]
		if info.name == colorName then
			return info.color
		end
	end
	return INK_OPTIONS[1].color
end

local function readTextFile(fileName)
	local reader = getFileReader(fileName, true)
	if not reader then
		return nil
	end

	local lines = {}
	local line = reader:readLine()
	while line do
		lines[#lines + 1] = line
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
			lines[#lines + 1] = "[Page " .. tostring(page) .. "]"
			lines[#lines + 1] = text
			lines[#lines + 1] = "[/Page]"
			lines[#lines + 1] = ""
		end
	end

	if populated == 0 then
		lines[#lines + 1] = "# This journal has no written pages yet."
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
			if currentPage >= 1 and currentPage <= numberOfPages then
				pages[currentPage] = ""
			end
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

local BetterJournalWindow = ISCollapsableWindowJoypad:derive("BetterJournalWindow")

function BetterJournalWindow:hideWindowChrome()
	if self.pinButton then
		self.pinButton:setVisible(false)
	end
	if self.collapseButton then
		self.collapseButton:setVisible(false)
	end
	if self.closeButton then
		self.closeButton:setVisible(false)
	end
end

function BetterJournalWindow:close()
	self:destroy()
end

function BetterJournalWindow:destroy()
	UIManager.setShowPausedMessage(true)
	self:setVisible(false)
	self:removeFromUIManager()
	if UIManager.getSpeedControls() then
		UIManager.getSpeedControls():SetCurrentGameSpeed(1)
	end
	if JoypadState.players[self.playerNum + 1] then
		local inventory = getPlayerInventory(self.playerNum)
		setJoypadFocus(self.playerNum, inventory and inventory:isReallyVisible() and inventory or nil)
	end
end

function BetterJournalWindow:setJoypadButtons(joypadData)
end

function BetterJournalWindow:isUnlockedForEditing()
	return not self.locked and not self.notebook:getLockedBy()
end

function BetterJournalWindow:getSpreadPages()
	local leftPage = (self.spread - 1) * 2 + 1
	return leftPage, leftPage + 1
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

function BetterJournalWindow:scaleRect(rect)
	local sx = self.width / PAGE_TEX_W
	local sy = self.pageHeight / PAGE_TEX_H
	return math.floor(rect.x * sx), math.floor(rect.y * sy), math.floor(rect.w * sx), math.floor(rect.h * sy)
end

function BetterJournalWindow:getPageRects()
	local lx, ly, lw, lh = self:scaleRect(self.style.left)
	local rx, ry, rw, rh = self:scaleRect(self.style.right)
	return lx, ly, lw, lh, rx, ry, rw, rh
end

function BetterJournalWindow:getCoverDrawRect()
	local scale = math.min(self.pageHeight / COVER_TEX_H, self.width / COVER_TEX_W)
	local w = math.floor(COVER_TEX_W * scale)
	local h = math.floor(COVER_TEX_H * scale)
	return math.floor((self.width - w) / 2), math.floor((self.pageHeight - h) / 2), w, h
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
	return modData.BetterJournalFont or DEFAULT_JOURNAL_FONT
end

function BetterJournalWindow:setJournalFontName(fontName)
	local modData = self.notebook:getModData()
	modData.BetterJournalFont = fontName or DEFAULT_JOURNAL_FONT
	if self.notebook.transmitModData then
		self.notebook:transmitModData()
	end
end

function BetterJournalWindow:makeButton(x, y, width, height, title, internal, tooltip, side)
	local button = ISButton:new(x, y, width, height, title, self, BetterJournalWindow.onClick)
	button.internal = internal
	button.side = side
	button:initialise()
	button:instantiate()
	button:setFont(CONTROL_FONT)
	button.textColor = { r = CONTROL_TEXT.r, g = CONTROL_TEXT.g, b = CONTROL_TEXT.b, a = CONTROL_TEXT.a }
	button.borderColor = { r = 1, g = 1, b = 1, a = 0.15 }
	button.backgroundColor = { r = 0.03, g = 0.03, b = 0.03, a = 0.75 }
	button.backgroundColorMouseOver = { r = 0.10, g = 0.10, b = 0.10, a = 0.9 }
	if tooltip then
		button:setTooltip(tooltip)
	end
	self:addChild(button)
	return button
end

function BetterJournalWindow:makeLabel(text)
	local label = ISLabel:new(0, 0, getFontLineHeight(CONTROL_FONT), text, CONTROL_TEXT.r, CONTROL_TEXT.g, CONTROL_TEXT.b, CONTROL_TEXT.a, CONTROL_FONT, true)
	label:initialise()
	label:instantiate()
	self:addChild(label)
	return label
end

function BetterJournalWindow:makePageLabel()
	local label = ISLabel:new(0, 0, getFontLineHeight(UIFont.Handwritten), "", PAGE_TEXT.r, PAGE_TEXT.g, PAGE_TEXT.b, PAGE_TEXT.a, UIFont.Handwritten, true)
	label:initialise()
	label:instantiate()
	self:addChild(label)
	return label
end

function BetterJournalWindow:makeEntry(rect)
	local x, y, width, height = self:scaleRect(rect)
	local entry = ISTextEntryBox:new("", x, y, width, height)
	entry.font = self.journalFont
	entry:initialise()
	entry:instantiate()
	entry:setMultipleLine(true)
	entry.javaObject:setMaxLines(math.max(1, math.floor(height / self.fontLineHeight)))
	entry.javaObject:setMaxTextLength(math.max(100, math.floor(height / self.fontLineHeight) * 100))
	entry.backgroundColor = { r = 0, g = 0, b = 0, a = 0 }
	entry.borderColor = { r = 0, g = 0, b = 0, a = 0 }
	entry:setHasFrame(false)
	self:addChild(entry)
	return entry
end

function BetterJournalWindow:setEntryEditable(entry, editable)
	if not entry then
		return
	end
	entry:setEditable(editable == true)
	entry.borderColor = { r = 0, g = 0, b = 0, a = 0 }
	entry:setHasFrame(false)
end

function BetterJournalWindow:makeColorButtons(side)
	local buttons = {}
	local inventory = self.character:getInventory()

	for i = 1, #INK_OPTIONS do
		local info = INK_OPTIONS[i]
		local button = self:makeButton(0, 0, SWATCH_SIZE, SWATCH_SIZE, "", "COLOR", getText(info.tooltip), side)
		local enabled = inventoryHasInk(inventory, info)
		button.colorName = info.name
		button.backgroundColor = {
			r = info.color:getR(),
			g = info.color:getG(),
			b = info.color:getB(),
			a = 0.95,
		}
		button.backgroundColorMouseOver = {
			r = info.color:getR(),
			g = info.color:getG(),
			b = info.color:getB(),
			a = 1,
		}
		button.borderColor = { r = 1, g = 1, b = 1, a = enabled and 0.9 or 0.25 }
		button:setEnable(enabled)
		buttons[#buttons + 1] = button
	end

	if side == "right" then
		self.rightColorButtons = buttons
	else
		self.leftColorButtons = buttons
	end
end

function BetterJournalWindow:makeFontComboBox()
	local comboBox = ISComboBox:new(0, 0, FONT_COMBO_W, BUTTON_H, self, BetterJournalWindow.onFontChanged)
	comboBox.font = CONTROL_FONT
	comboBox.backgroundColor = { r = 0.02, g = 0.018, b = 0.015, a = 0.92 }
	comboBox.backgroundColorMouseOver = { r = 0.06, g = 0.055, b = 0.05, a = 0.95 }
	comboBox.borderColor = { r = 0.35, g = 0.32, b = 0.28, a = 0.95 }
	comboBox.textColor = { r = CONTROL_TEXT.r, g = CONTROL_TEXT.g, b = CONTROL_TEXT.b, a = CONTROL_TEXT.a }
	comboBox:initialise()
	comboBox:instantiate()

	for i = 1, #JOURNAL_FONT_OPTIONS do
		comboBox:addOption(JOURNAL_FONT_OPTIONS[i])
	end
	comboBox:select(self.journalFontName)
	comboBox:setToolTipMap({ defaultTooltip = getText("Tooltip_BetterJournal_Font") })

	self:addChild(comboBox)
	return comboBox
end

function BetterJournalWindow:getColorButtonsWidth(buttons)
	if not buttons or #buttons == 0 then
		return 0
	end
	return (#buttons * SWATCH_SIZE) + ((#buttons - 1) * SWATCH_GAP)
end

function BetterJournalWindow:getInkGroupWidth(label, buttons)
	if not label or not buttons then
		return 0
	end
	return measure(CONTROL_FONT, label.name) + SWATCH_GAP + self:getColorButtonsWidth(buttons)
end

function BetterJournalWindow:layoutColorButtons(buttons, x, y)
	local currentX = x
	if buttons then
		for i = 1, #buttons do
			local button = buttons[i]
			button:setX(currentX)
			button:setY(y + math.floor((BUTTON_H - SWATCH_SIZE) / 2))
			currentX = currentX + SWATCH_SIZE + SWATCH_GAP
		end
	end
	return currentX
end

function BetterJournalWindow:layoutInkGroup(label, buttons, x, y)
	if not label or not buttons then
		return x
	end
	local labelY = y + math.floor((BUTTON_H - label:getHeight()) / 2)
	label:setX(x)
	label:setY(labelY)
	x = x + measure(CONTROL_FONT, label.name) + SWATCH_GAP
	self:layoutColorButtons(buttons, x, y)
	return x + self:getColorButtonsWidth(buttons)
end

function BetterJournalWindow:layoutControlBar()
	local rowOneY = self.pageHeight + CONTROL_TOP_PAD
	local rowTwoY = rowOneY + BUTTON_H + CONTROL_ROW_GAP

	if self.showCover then
		local panelW = BUTTON_W_SMALL + CONTROL_PANEL_PAD * 2
		local panelH = BUTTON_H + CONTROL_TOP_PAD * 2
		self.controlPanelX = math.floor((self.width - panelW) / 2)
		self.controlPanelY = self.pageHeight
		self.controlPanelW = panelW
		self.controlPanelH = panelH
		self.cancelButton:setX(self.controlPanelX + CONTROL_PANEL_PAD)
		self.cancelButton:setY(rowOneY)
		return
	end

	local rowOneW = 0
	if not self.locked then
		local showRightInk = self.rightEntry and self.rightEntry:getIsVisible()
		rowOneW = rowOneW + self:getInkGroupWidth(self.leftInkLabel, self.leftColorButtons)
		if showRightInk then
			rowOneW = rowOneW + CONTROL_GAP + self:getInkGroupWidth(self.rightInkLabel, self.rightColorButtons)
		end
		rowOneW = rowOneW + CONTROL_GAP + measure(CONTROL_FONT, self.fontLabel.name) + SWATCH_GAP + FONT_COMBO_W
	end

	local rowTwoW = BUTTON_W_MEDIUM + CONTROL_GAP + BUTTON_W_MEDIUM + CONTROL_GAP
	if not self.locked then
		rowTwoW = rowTwoW + BUTTON_W_SMALL + CONTROL_GAP
	end
	rowTwoW = rowTwoW + BUTTON_W_SMALL + CONTROL_GAP + BUTTON_W_SMALL

	local contentW = math.max(rowOneW, rowTwoW)
	local panelW = contentW + CONTROL_PANEL_PAD * 2
	self.controlPanelX = math.floor((self.width - panelW) / 2)
	self.controlPanelY = self.pageHeight
	self.controlPanelW = panelW
	self.controlPanelH = CONTROL_BAR_HEIGHT

	if not self.locked then
		local showRightInk = self.rightEntry and self.rightEntry:getIsVisible()
		local rowOneX = self.controlPanelX + CONTROL_PANEL_PAD + math.floor((contentW - rowOneW) / 2)
		rowOneX = self:layoutInkGroup(self.leftInkLabel, self.leftColorButtons, rowOneX, rowOneY) + CONTROL_GAP
		if showRightInk then
			rowOneX = self:layoutInkGroup(self.rightInkLabel, self.rightColorButtons, rowOneX, rowOneY) + CONTROL_GAP
		end
		self.fontLabel:setX(rowOneX)
		self.fontLabel:setY(rowOneY + math.floor((BUTTON_H - self.fontLabel:getHeight()) / 2))
		rowOneX = rowOneX + measure(CONTROL_FONT, self.fontLabel.name) + SWATCH_GAP
		self.fontComboBox:setX(rowOneX)
		self.fontComboBox:setY(rowOneY)
	end

	local rowTwoX = self.controlPanelX + CONTROL_PANEL_PAD + math.floor((contentW - rowTwoW) / 2)
	self.importButton:setX(rowTwoX)
	self.importButton:setY(rowTwoY)
	rowTwoX = rowTwoX + BUTTON_W_MEDIUM + CONTROL_GAP
	self.exportButton:setX(rowTwoX)
	self.exportButton:setY(rowTwoY)
	rowTwoX = rowTwoX + BUTTON_W_MEDIUM + CONTROL_GAP
	if not self.locked then
		self.lockButton:setX(rowTwoX)
		self.lockButton:setY(rowTwoY)
		rowTwoX = rowTwoX + BUTTON_W_SMALL + CONTROL_GAP
	end
	self.okButton:setX(rowTwoX)
	self.okButton:setY(rowTwoY)
	rowTwoX = rowTwoX + BUTTON_W_SMALL + CONTROL_GAP
	self.cancelButton:setX(rowTwoX)
	self.cancelButton:setY(rowTwoY)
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

function BetterJournalWindow:writePagesToItem()
	for page = 1, self.numberOfPages do
		self.notebook:addPage(page, self.newPage[page] or "")
	end
end

function BetterJournalWindow:loadVisiblePages()
	local leftPage, rightPage = self:getSpreadPages()
	local canEdit = self:isUnlockedForEditing()

	self.leftEntry:setText(self.newPage[leftPage] or "")
	self.leftEntry.javaObject:setCursorLine(0)
	self.leftEntry.javaObject:setTextColor(colorInfoFromName(self:getPageColorName(leftPage)))
	self:setEntryEditable(self.leftEntry, canEdit)

	if rightPage <= self.numberOfPages then
		self.rightEntry:setText(self.newPage[rightPage] or "")
		self.rightEntry.javaObject:setCursorLine(0)
		self.rightEntry.javaObject:setTextColor(colorInfoFromName(self:getPageColorName(rightPage)))
		self:setEntryEditable(self.rightEntry, canEdit)
	else
		self.rightEntry:setText("")
		self:setEntryEditable(self.rightEntry, false)
	end

	self:setEditingVisible(true)
	self:updatePageControls()
end

function BetterJournalWindow:setEditingVisible(visible)
	local rightVisible = visible and self:pageForSide("right") <= self.numberOfPages

	self.leftEntry:setVisible(visible)
	self.rightEntry:setVisible(rightVisible)
	self.leftPageLabel:setVisible(visible)
	self.rightPageLabel:setVisible(rightVisible)

	if self.leftInkLabel then
		self.leftInkLabel:setVisible(visible and not self.locked)
		self.rightInkLabel:setVisible(rightVisible and not self.locked)
		self.fontLabel:setVisible(visible and not self.locked)
		self.fontComboBox:setVisible(visible and not self.locked)
		self.lockButton:setVisible(visible and not self.locked)
	end

	if self.leftColorButtons then
		for i = 1, #self.leftColorButtons do
			self.leftColorButtons[i]:setVisible(visible and not self.locked)
		end
	end
	if self.rightColorButtons then
		for i = 1, #self.rightColorButtons do
			self.rightColorButtons[i]:setVisible(rightVisible and not self.locked)
		end
	end
end

function BetterJournalWindow:updatePageLabels()
	if self.showCover then
		return
	end

	local leftPage, rightPage = self:getSpreadPages()
	local lx, ly, lw, lh, rx, ry, rw, rh = self:getPageRects()

	self.leftPageLabel.name = tostring(leftPage)
	self.leftPageLabel:setX(lx + math.floor((lw - measure(UIFont.Handwritten, self.leftPageLabel.name)) / 2))
	self.leftPageLabel:setY(ly + lh + PAGE_NUMBER_PAD)

	if rightPage <= self.numberOfPages then
		self.rightPageLabel.name = tostring(rightPage)
		self.rightPageLabel:setX(rx + math.floor((rw - measure(UIFont.Handwritten, self.rightPageLabel.name)) / 2))
		self.rightPageLabel:setY(ry + rh + PAGE_NUMBER_PAD)
	end
end

function BetterJournalWindow:updatePageControls()
	local coverX, coverY, coverW, coverH = self:getCoverDrawRect()
	local canEdit = self:isUnlockedForEditing()

	self:layoutControlBar()

	self.previousPage:setVisible(not self.showCover)
	self.previousPage:setEnable(true)
	self.previousPage.textColor = { r = PAGE_TEXT.r, g = PAGE_TEXT.g, b = PAGE_TEXT.b, a = PAGE_TEXT.a }

	self.nextPage:setVisible(self.showCover or self.spread < self.spreadCount)
	self.nextPage:setEnable(true)
	self.nextPage.textColor = self.showCover and COVER_TEXT or PAGE_TEXT

	if self.showCover then
		self.nextPage:setX(coverX + coverW - COVER_ARROW_PAD_X)
		self.nextPage:setY(coverY + coverH - COVER_ARROW_PAD_Y)
	else
		self.previousPage:setX(PAGE_ARROW_SIDE_PAD)
		self.previousPage:setY(self.pageHeight - PAGE_ARROW_BOTTOM_PAD)
		self.nextPage:setX(self.width - PAGE_ARROW_SIDE_PAD - PAGE_ARROW_SIZE)
		self.nextPage:setY(self.pageHeight - PAGE_ARROW_BOTTOM_PAD)
	end

	self.exportButton:setVisible(not self.showCover)
	self.importButton:setVisible(not self.showCover)
	self.okButton:setVisible(not self.showCover)
	self.cancelButton:setVisible(true)

	self.importButton:setEnable(canEdit)
	self.okButton:setEnable(not self.locked)
	if self.lockButton then
		self.lockButton:setVisible(not self.showCover and not self.locked)
		self.lockButton:setEnable(not self.locked)
		self.lockButton:setTitle(self.notebook:getLockedBy() and getText("IGUI_BetterJournal_Unlock") or getText("IGUI_BetterJournal_Lock"))
	end

	self:updatePageLabels()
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
	end
end

function BetterJournalWindow:applyJournalFont(fontName)
	if not self:isUnlockedForEditing() then
		return
	end

	self:saveVisiblePages()
	self:setJournalFontName(fontName)
	self.journalFontName = fontName or DEFAULT_JOURNAL_FONT
	self.journalFont = getUIFont(self.journalFontName)
	self.fontLineHeight = getFontLineHeight(self.journalFont)

	self:replaceEntry("left")
	self:replaceEntry("right")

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

function BetterJournalWindow:initialise()
	ISCollapsableWindowJoypad.initialise(self)
	self:hideWindowChrome()

	self.leftEntry = self:makeEntry(self.style.left)
	self.rightEntry = self:makeEntry(self.style.right)

	if not self.locked then
		self.leftInkLabel = self:makeLabel(getText("IGUI_BetterJournal_LeftInk"))
		self.rightInkLabel = self:makeLabel(getText("IGUI_BetterJournal_RightInk"))
		self.fontLabel = self:makeLabel(getText("IGUI_BetterJournal_Font"))
		self:makeColorButtons("left")
		self:makeColorButtons("right")
		self.fontComboBox = self:makeFontComboBox()
		self.lockButton = self:makeButton(0, 0, BUTTON_W_SMALL, BUTTON_H, getText("IGUI_BetterJournal_Lock"), "LOCKBOOK", getText("Tooltip_Journal_Lock"))
	end

	self.importButton = self:makeButton(0, 0, BUTTON_W_MEDIUM, BUTTON_H, getText("IGUI_BetterJournal_Import"), "IMPORTJOURNAL", getText("Tooltip_BetterJournal_ImportJournal"))
	self.exportButton = self:makeButton(0, 0, BUTTON_W_MEDIUM, BUTTON_H, getText("IGUI_BetterJournal_Export"), "EXPORTJOURNAL", getText("Tooltip_BetterJournal_ExportJournal"))
	self.okButton = self:makeButton(0, 0, BUTTON_W_SMALL, BUTTON_H, getText("UI_Ok"), "OK")
	self.cancelButton = self:makeButton(0, 0, BUTTON_W_SMALL, BUTTON_H, getText("UI_Cancel"), "CANCEL")
	self.previousPage = self:makeButton(0, 0, PAGE_ARROW_SIZE, PAGE_ARROW_SIZE, "<", "PREVIOUSPAGE", getText("IGUI_BetterJournal_PreviousPage"))
	self.nextPage = self:makeButton(0, 0, PAGE_ARROW_SIZE, PAGE_ARROW_SIZE, ">", "NEXTPAGE", getText("IGUI_BetterJournal_NextPage"))
	self.leftPageLabel = self:makePageLabel()
	self.rightPageLabel = self:makePageLabel()

	if self.notebook:getLockedBy() then
		self:setEntryEditable(self.leftEntry, false)
		self:setEntryEditable(self.rightEntry, false)
		if self.lockButton then
			self.lockButton.internal = "UNLOCKBOOK"
			self.lockButton:setTitle(getText("IGUI_BetterJournal_Unlock"))
			self.lockButton:setTooltip(getText("Tooltip_Journal_UnLock"))
		end
	end

	self.showCover = true
	self:setEditingVisible(false)
	self:updatePageControls()
end

function BetterJournalWindow:onClick(button)
	if button.internal == "NEXTPAGE" then
		if self.showCover then
			self.showCover = false
			self.spread = 1
			self:loadVisiblePages()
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
	elseif button.internal == "LOCKBOOK" then
		self:saveVisiblePages()
		self.notebook:setLockedBy(self.character:getUsername())
		if ItemTag and ItemTag.LOCK_ON_WRITE and self.notebook:hasTag(ItemTag.LOCK_ON_WRITE) then
			self.notebook:setLockedBy(tostring(ZombRand(1000000)))
		end
		if self.lockButton then
			self.lockButton.internal = "UNLOCKBOOK"
			self.lockButton:setTitle(getText("IGUI_BetterJournal_Unlock"))
			self.lockButton:setTooltip(getText("Tooltip_Journal_UnLock"))
		end
		self:setEntryEditable(self.leftEntry, false)
		self:setEntryEditable(self.rightEntry, false)
	elseif button.internal == "UNLOCKBOOK" then
		self.notebook:setLockedBy(nil)
		if self.lockButton then
			self.lockButton.internal = "LOCKBOOK"
			self.lockButton:setTitle(getText("IGUI_BetterJournal_Lock"))
			self.lockButton:setTooltip(getText("Tooltip_Journal_Lock"))
		end
		self:setEntryEditable(self.leftEntry, true)
		self:setEntryEditable(self.rightEntry, self:pageForSide("right") <= self.numberOfPages)
	elseif button.internal == "EXPORTJOURNAL" then
		self:saveVisiblePages()
		if writeTextFile(EXPORT_FILE_NAME, buildJournalExportText(self.newPage, self.numberOfPages)) then
			notify(self.character, getText("IGUI_BetterJournal_Exported", EXPORT_FILE_NAME))
		end
	elseif button.internal == "IMPORTJOURNAL" then
		if self:isUnlockedForEditing() then
			local text = readTextFile(EXPORT_FILE_NAME)
			if text ~= nil then
				local pages = parseJournalExportText(text, self.numberOfPages)
				for page = 1, self.numberOfPages do
					self.newPage[page] = pages[page] or ""
				end
				if not self.showCover then
					self:loadVisiblePages()
				end
				notify(self.character, getText("IGUI_BetterJournal_Imported", EXPORT_FILE_NAME))
			else
				notify(self.character, getText("IGUI_BetterJournal_ImportMissing", EXPORT_FILE_NAME))
			end
		end
	elseif button.internal == "COLOR" then
		if button.enable and self:isUnlockedForEditing() then
			local page = self:pageForSide(button.side)
			local entry = self:entryForSide(button.side)
			self:setPageColorName(page, button.colorName)
			entry.javaObject:setTextColor(colorInfoFromName(button.colorName))
			entry:focus()
		end
	elseif button.internal == "OK" then
		if not self.locked then
			self:saveVisiblePages()
			self:writePagesToItem()
		end
		self:destroy()
		if self.onclick then
			self.onclick(self.target, button, self.param1, self.param2)
		end
	elseif button.internal == "CANCEL" then
		self:destroy()
		if self.onclick then
			self.onclick(self.target, button, self.param1, self.param2)
		end
	end

	self:updatePageControls()
	self:hideWindowChrome()
end

function BetterJournalWindow:prerender()
	self:hideWindowChrome()
	if self.showCover then
		local x, y, width, height = self:getCoverDrawRect()
		self:drawTextureScaled(self.coverTexture, x, y, width, height, 1, 1, 1, 1)
	else
		self:drawTextureScaled(self.pageTexture, 0, 0, self.width, self.pageHeight, 1, 1, 1, 1)
	end

	local panelX = self.controlPanelX or 0
	local panelY = self.controlPanelY or self.pageHeight
	local panelW = self.controlPanelW or self.width
	local panelH = self.controlPanelH or CONTROL_BAR_HEIGHT
	self:drawRect(panelX, panelY, panelW, panelH, 0.88, 0.04, 0.04, 0.04)
	self:drawRectBorder(panelX, panelY, panelW, panelH, 0.65, 0.20, 0.18, 0.16)
end

function BetterJournalWindow:render()
end

function BetterJournalWindow:new(x, y, width, height, target, onclick, character, notebook, editable, numberOfPages)
	local o = ISCollapsableWindowJoypad.new(self, x, y, width, height)
	setmetatable(o, self)
	self.__index = self

	if y == 0 then
		o.y = math.floor((getCore():getScreenHeight() - height) / 2)
		o:setY(o.y)
	end
	if x == 0 then
		o.x = math.floor((getCore():getScreenWidth() - width) / 2)
		o:setX(o.x)
	end

	o.title = ""
	o.target = target
	o.onclick = onclick
	o.character = character
	o.playerNum = character:getPlayerNum()
	o.notebook = notebook
	o.numberOfPages = numberOfPages or notebook:getPageToWrite()
	o.newPage = {}
	o.style = BetterJournal.itemStyles[getFullType(notebook)] or BetterJournal.itemStyles["BetterJournal.JournalBlack"]
	o.pageTexture = getTexture(o.style.pages)
	o.coverTexture = getTexture(o.style.cover)
	o.pageHeight = height - CONTROL_BAR_HEIGHT
	o.journalFontName = o:getJournalFontName()
	o.journalFont = getUIFont(o.journalFontName)
	o.fontLineHeight = getFontLineHeight(o.journalFont)
	o.backgroundColor = { r = 0, g = 0, b = 0, a = 0 }
	o.borderColor = { r = 0, g = 0, b = 0, a = 0 }
	o.resizable = false
	o.anchorLeft = true
	o.anchorRight = false
	o.anchorTop = true
	o.anchorBottom = false
	o.spread = 1
	o.spreadCount = math.max(1, math.ceil(o.numberOfPages / 2))
	o.showCover = true
	o.locked = not editable

	local customPages = notebook:getCustomPages()
	for i = 0, customPages:size() - 1 do
		o.newPage[i + 1] = notebook:seePage(i + 1)
	end
	if notebook:getLockedBy() and notebook:getLockedBy() ~= character:getUsername() and not isAdmin() then
		o.locked = true
		o.numberOfPages = customPages:size()
		o.spreadCount = math.max(1, math.ceil(o.numberOfPages / 2))
	end
	for page = 1, o.numberOfPages do
		o.newPage[page] = o.newPage[page] or ""
	end

	return o
end

function BetterJournal.onWriteSomethingClick(target, button)
	local character = getPlayer()
	if button and button.parent and button.parent.character then
		character = button.parent.character
	end
	ISTimedActionQueue.clear(character)
end

local vanillaOnWriteSomething = ISInventoryPaneContextMenu.onWriteSomething

ISInventoryPaneContextMenu.onWriteSomething = function(notebook, editable, player)
	if not BetterJournal.isBetterJournal(notebook) then
		return vanillaOnWriteSomething(notebook, editable, player)
	end

	local playerObj = getSpecificPlayer(player)
	local maxW = getPlayerScreenWidth(player) - 60
	local maxPageH = getPlayerScreenHeight(player) - CONTROL_BAR_HEIGHT - 70
	local width = math.min(1100, maxW)
	local pageHeight = width * PAGE_TEX_H / PAGE_TEX_W

	if pageHeight > maxPageH then
		pageHeight = maxPageH
		width = pageHeight * PAGE_TEX_W / PAGE_TEX_H
	end

	width = math.floor(width)
	pageHeight = math.floor(pageHeight)

	local modal = BetterJournalWindow:new(
		0,
		0,
		width,
		pageHeight + CONTROL_BAR_HEIGHT,
		nil,
		BetterJournal.onWriteSomethingClick,
		playerObj,
		notebook,
		editable,
		notebook:getPageToWrite()
	)
	modal:initialise()
	modal:addToUIManager()

	if JoypadState.players[player + 1] then
		setJoypadFocus(player, modal)
	end

	local action = ISWriteSomething:new(playerObj, notebook)
	action.modal = modal
	ISTimedActionQueue.add(action)
end
