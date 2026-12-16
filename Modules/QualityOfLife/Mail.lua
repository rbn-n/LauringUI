local _, ns = ...
local Core, Config, L, DB = unpack(ns)
local QoL = Core:GetModule("QoL")

local GetInboxNumItems, GetInboxHeaderInfo, GetInboxItem = GetInboxNumItems, GetInboxHeaderInfo, GetInboxItem
local NORMAL_STRING = GUILDCONTROL_OPTION16
local OPENING_STRING = OPEN_ALL_MAIL_BUTTON_OPENING
local inboxItems = {}
local operation, timer

-- Custom buttons never process GM or COD mail. Native Open All owns its
-- own eligibility, failed-item list and command lifecycle.
local function eligibleMail(index)
	if not index or index < 1 or index > GetInboxNumItems() then return end
	local _, _, sender, subject, money, cod, _, count, _, _, _, _, gm = GetInboxHeaderInfo(index)
	if hasanysecretvalues(sender, subject, money, cod, count, gm) or not money or not cod or gm then return end
	if cod > 0 then return nil, true end
	return money, false, count, sender, subject
end

local function canStart()
	return not operation and InboxFrame:IsVisible() and OpenAllMail:IsEnabled() and not C_Mail.IsCommandPending()
end

function QoL:MailBox_DelectClick()
	if not canStart() then return end
	local index = self:GetParent().index
	local money, _, count = eligibleMail(index)
	-- Leave messages requiring confirmation to OpenMailDeleteMixin.
	if money == 0 and (not count or count == 0) and not C_Mail.HasInboxMoney(index) and InboxItemCanDelete(index) then
		for slot = 1, ATTACHMENTS_MAX_RECEIVE do
			if HasInboxItem(index, slot) then return end
		end
		DeleteInboxItem(index)
	else
		UIErrorsFrame:AddMessage(DB.InfoColor..ERR_MAIL_DELETE_ITEM_ERROR)
	end
end

function QoL:MailItem_AddDelete()
	local bu = CreateFrame("Button", nil, self)
	bu:SetPoint("BOTTOMRIGHT", self:GetParent(), "BOTTOMRIGHT", -10, 5)
	bu:SetSize(16, 16)
	Core.CreateIcon(bu, 136813, true)
	bu:SetScript("OnClick", QoL.MailBox_DelectClick)
	Core.AddTooltip(bu, "ANCHOR_RIGHT", DELETE, "system")
end

function QoL:InboxItem_OnEnter()
	if not self.index then return end
	local count = select(8, GetInboxHeaderInfo(self.index))
	if issecretvalue(count) or not count or count <= 1 then return end

	wipe(inboxItems)
	for slot = 1, ATTACHMENTS_MAX_RECEIVE do
		local _, id, _, quantity, _, _, isCurrency = GetInboxItem(self.index, slot)
		if not hasanysecretvalues(id, quantity, isCurrency) and not isCurrency and id and quantity and quantity > 0 then
			inboxItems[id] = (inboxItems[id] or 0) + quantity
		end
	end

	local listed
	for id, quantity in pairs(inboxItems) do
		local name, _, quality, _, _, _, _, _, _, texture = C_Item.GetItemInfo(id)
		if not hasanysecretvalues(name, quality, texture) and name and quality and texture then
			if not listed then GameTooltip:AddLine(L["Attach List"]) end
			listed = true
			local r, g, b = C_Item.GetItemQualityColor(quality)
			GameTooltip:AddDoubleLine(" |T"..texture..":12:12:0:0:50:50:4:46:4:46|t "..name, quantity, r, g, b)
		end
	end
	if listed then GameTooltip:Show() end
end

local function stopCollecting()
	if not operation then return end
	if timer then timer:Cancel() end
	timer, operation = nil, nil
	QoL:UpdateOpeningText()
end

local function collectNext()
	timer = nil
	local job = operation
	if not job then return end
	if not InboxFrame:IsVisible() or not OpenAllMail:IsEnabled() then return stopCollecting() end
	if job.current and (not OpenMailFrame:IsVisible() or InboxFrame.openMailID ~= job.index
		or GetInboxNumItems() ~= job.inboxSize) then return stopCollecting() end

	if C_Mail.IsCommandPending() then
		timer = C_Timer.NewTimer(.15, collectNext)
		return
	end

	if job.current then
		local money, _, count, sender, subject = eligibleMail(job.index)
		if not money or sender ~= job.sender or subject ~= job.subject or OpenMailFrame.cod then return stopCollecting() end
		if money > 0 then
			if job.requestedMoney or not C_Mail.HasInboxMoney(job.index) then return stopCollecting() end
			job.requestedMoney = true
			TakeInboxMoney(job.index)
		else
			if not count or count <= 0 then return stopCollecting() end
			local free = C_Container.CalculateTotalNumberOfFreeBagSlots()
			if issecretvalue(free) or not free or free <= 0 then return stopCollecting() end
			-- Never retry an unchanged slot after a failed or stale response.
			if job.slot and HasInboxItem(job.index, job.slot) then return stopCollecting() end
			local slot = (job.slot or 0) + 1
			while slot <= ATTACHMENTS_MAX_RECEIVE and not HasInboxItem(job.index, slot) do slot = slot + 1 end
			if slot > ATTACHMENTS_MAX_RECEIVE then return stopCollecting() end
			local _, id, _, quantity = GetInboxItem(job.index, slot)
			if hasanysecretvalues(id, quantity) or not id or not quantity or quantity <= 0 then return stopCollecting() end
			local button = OpenMailFrame.OpenMailAttachments[slot]
			if not button or not button:IsVisible() or not button:IsEnabled() then return stopCollecting() end
			job.slot = slot
			OpenMailAttachment_OnClick(button, slot)
		end
	else
		if job.index == 0 then return stopCollecting() end
		while job.index > 0 do
			local index = job.index
			job.index = index - 1
			local money = eligibleMail(index)
			if money and money > 0 and C_Mail.HasInboxMoney(index) then
				TakeInboxMoney(index)
				break
			end
		end
	end
	if operation == job then timer = C_Timer.NewTimer(.15, collectNext) end
end

function QoL:MailBox_CollectAllGold()
	if not canStart() then return end
	operation = {index = GetInboxNumItems()}
	QoL:UpdateOpeningText(true)
	collectNext()
end

function QoL:TotalCash_OnEnter()
	local totalCash = 0
	for i = 1, GetInboxNumItems() do
		local money = eligibleMail(i)
		if money and money > 0 then totalCash = totalCash + money end
	end
	if totalCash > 0 then
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine(L["TotalGold"])
		GameTooltip:AddLine(" ")
		GameTooltip:AddLine(Core:FormatGold(totalCash, true), 1,1,1)
		GameTooltip:Show()
	end
end

function QoL:UpdateOpeningText(opening)
	if opening then
		QoL.GoldButton:SetText(OPENING_STRING)
	else
		QoL.GoldButton:SetText(NORMAL_STRING)
	end
end

function QoL:MailBox_CreatButton(parent, width, height, text, anchor)
	local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	button:SetSize(width, height)
	button:SetPoint(unpack(anchor))
	button:SetText(text)

	return button
end

function QoL:CollectGoldButton()
	OpenAllMail:ClearAllPoints()
	OpenAllMail:SetPoint("TOPLEFT", InboxFrame, "TOPLEFT", 50, -35)

	local button = QoL:MailBox_CreatButton(InboxFrame, 120, 24, "", {"LEFT", OpenAllMail, "RIGHT", 3, 0})
	button:SetScript("OnClick", QoL.MailBox_CollectAllGold)
	button:HookScript("OnEnter", QoL.TotalCash_OnEnter)
	button:HookScript("OnLeave", Core.HideTooltip)

	QoL.GoldButton = button
	QoL:UpdateOpeningText()
end

function QoL:MailBox_CollectCurrent()
	if not canStart() or not OpenMailFrame:IsVisible() then return end
	local index = InboxFrame.openMailID
	local money, cod, _, sender, subject = eligibleMail(index)
	if cod then UIErrorsFrame:AddMessage(DB.InfoColor..L["MailIsCOD"]) end
	if not money then return end
	operation = {current = true, index = index, inboxSize = GetInboxNumItems(), sender = sender, subject = subject}
	collectNext()
end

function QoL:CollectCurrentButton()
	local button = QoL:MailBox_CreatButton(OpenMailFrame, 82, 22, L["TakeAll"], {"RIGHT", "OpenMailReplyButton", "LEFT", -1, 0})
	button:SetScript("OnClick", QoL.MailBox_CollectCurrent)
end

function QoL:LastMailSaver()
	local mailSaverCheckBox = CreateFrame("CheckButton", nil, SendMailFrame, "OptionsBaseCheckButtonTemplate")
	mailSaverCheckBox:SetHitRectInsets(0, 0, 0, 0)
	mailSaverCheckBox:SetPoint("LEFT", SendMailNameEditBox, "RIGHT", 0, 0)
	mailSaverCheckBox:SetSize(24, 24)
	Core.ReskinCheckBox(mailSaverCheckBox)
	mailSaverCheckBox.bg:SetBackdropBorderColor(1, .8, 0, .5)

	mailSaverCheckBox:SetChecked(Config.DB["QoL"]["MailSaver"])
	mailSaverCheckBox:SetScript("OnClick", function(self)
		Config.DB["QoL"]["MailSaver"] = self:GetChecked()
	end)
	Core.AddTooltip(mailSaverCheckBox, "ANCHOR_TOP", L["SaveMailTarget"])

	local resetPending
	hooksecurefunc("SendMailFrame_SendMail", function()
		if Config.DB["QoL"]["MailSaver"] then
			Config.DB["QoL"]["MailTarget"] = SendMailNameEditBox:GetText()
			resetPending = true
		else
			resetPending = nil
		end
	end)

	hooksecurefunc(SendMailNameEditBox, "SetText", function(self, text)
		if resetPending and text == "" then
			resetPending = nil
			self:SetText(Config.DB["QoL"]["MailTarget"])
		end
	end)

	SendMailFrame:HookScript("OnShow", function()
		if Config.DB["QoL"]["MailSaver"] then
			SendMailNameEditBox:SetText(Config.DB["QoL"]["MailTarget"])
		end
	end)
end

function QoL:ArrangeDefaultElements()
	InboxTooMuchMail:ClearAllPoints()
	InboxTooMuchMail:SetPoint("BOTTOM", MailFrame, "TOP", 0, 5)

	SendMailNameEditBox:SetWidth(155)
	SendMailNameEditBoxMiddle:SetWidth(146)
	SendMailCostMoneyFrame:SetAlpha(0)

	SendMailMailButton:HookScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:ClearLines()
		local sendPrice = GetSendMailPrice()
		local colorStr = "|cffffffff"
		if sendPrice > GetMoney() then colorStr = "|cffff0000" end
		GameTooltip:AddLine(SEND_MAIL_COST..colorStr..Core:FormatGold(sendPrice, true))
		GameTooltip:Show()
	end)
	SendMailMailButton:HookScript("OnLeave", Core.HideTooltip)
end

function QoL:MailBox()
	if QoL.GoldButton or not Config.DB["QoL"]["EnableMail"] then return end
	if C_AddOns.IsAddOnLoaded("Postal") then return end

	-- Delete buttons
	for i = 1, INBOXITEMS_TO_DISPLAY do
		local itemButton = _G["MailItem"..i.."Button"]
		QoL.MailItem_AddDelete(itemButton)
	end

	-- Tooltips for multi-items
	hooksecurefunc("InboxFrameItem_OnEnter", QoL.InboxItem_OnEnter)

	-- Elements
	QoL:ArrangeDefaultElements()
	QoL:CollectGoldButton()
	QoL:CollectCurrentButton()
	QoL:LastMailSaver()
	Core:RegisterEvent("MAIL_CLOSED", stopCollecting)
	Core:RegisterEvent("MAIL_FAILED", stopCollecting)
	Core:RegisterEvent("MAIL_OPEN_ALL_CANCELED", stopCollecting)
	InboxFrame:HookScript("OnHide", stopCollecting)
	OpenMailFrame:HookScript("OnHide", function()
		if operation and operation.current then stopCollecting() end
	end)
	hooksecurefunc(OpenAllMail, "StartOpening", stopCollecting)
end
QoL:RegisterQoL("MailBox", QoL.MailBox)
