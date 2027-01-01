local CreateFrame = CreateFrame
local Talented = Talented

local function CreateTexture(base, layer, path, blend)
	local t = base:CreateTexture(nil, layer)
	if path then t:SetTexture(path) end
	if blend then t:SetBlendMode(blend)	end
	return t
end

local buttons = Talented.Pool:new()

local function Button_OnEnter (self)
	local parent = self:GetParent()
	parent.view:SetTooltipInfo(self, parent.tab, self.id)
end

local function Button_OnLeave (self)
	Talented:HideTooltipInfo()
end

local function Button_OnClick (self, button, down)
	if self.talentDragStarted then self.talentDragStarted = nil;return end
	local parent = self:GetParent()
	parent.view:OnTalentClick(button, parent.tab, self.id)
end

local function Button_OnDragStart(self)
    self.talentDragStarted = true
    local parent = self:GetParent()
    if Talented.PickupTalentSpell then
        Talented:PickupTalentSpell(parent.view, parent.tab, self.id)
    end
end

local function MakeRankFrame(button, anchor)
	local t = CreateTexture(button, "OVERLAY", "Interface\\Addons\\Talented\\Textures\\border")
	t:SetSize(32, 32)
	t:SetPoint("CENTER", button, anchor)
	local fs = button:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	fs.texture = t
	fs:SetPoint("CENTER", t)
	return fs
end

local function NewButton(parent)
	local button = CreateFrame("Button", nil, parent.child or parent)
	-- ItemButtonTemplate (minus Count and Slot)
	button:SetSize(37, 37)
	local t = CreateTexture(button, "BORDER")
	t:SetSize(64, 64)
	t:SetAllPoints(button)
	button.texture = t
	t = CreateTexture(button, nil, "Interface\\Buttons\\UI-Quickslot2")
	t:SetSize(64, 64)
	t:SetPoint("CENTER", 0, -1)
	button:SetNormalTexture(t)
	t = CreateTexture(button, nil, "Interface\\Buttons\\UI-Quickslot-Depress")
	t:SetSize(36, 36)
	t:SetPoint("CENTER")
	button:SetPushedTexture(t)
	t = CreateTexture(button, nil, "Interface\\Buttons\\ButtonHilight-Square", "ADD")
	t:SetSize(36, 36)
	t:SetPoint("CENTER")
	button:SetHighlightTexture(t)
	-- TalentButtonTemplate
	local texture = CreateTexture(button, "BACKGROUND", "Interface\\Buttons\\UI-EmptySlot-White")
	texture:SetSize(64, 64)
	texture:SetPoint("CENTER", 0, -1)
	button.slot = texture

	button.rank = MakeRankFrame(button, "BOTTOMRIGHT")

	button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	button:RegisterForDrag("LeftButton")
	button:SetScript("OnMouseDown", function(self) self.talentDragStarted = nil end)
	button:SetScript("OnDragStart", Button_OnDragStart)

	button:SetScript("OnEnter", Button_OnEnter)
	button:SetScript("OnLeave", Button_OnLeave)
	button:SetScript("OnClick", Button_OnClick)

	buttons:push(button)
	return button
end

function Talented:MakeButton(parent)
	local button = buttons:next()
	if button then
		button:SetParent(parent)
	else
		button = NewButton(parent)
	end
	return button
end

function Talented:GetButtonTarget(button)
	local target = button.target
	if not target then
		target = MakeRankFrame(button, "TOPRIGHT")
		button.target = target
	end
	return target
end

-- A single current/target badge is easier to read than two tiny numbers.
-- Keep it independent from ElvUI's original GetButtonTarget skin hooks.
function Talented:UpdateTargetBadge(button,current,target)
    local badge=button.valaniorTargetBadge
    if button.target then button.target:Hide();button.target.texture:Hide() end
    if target==nil or (current==0 and target==0) then
        if badge then badge:Hide() end
        return badge
    end
    if not badge then
        badge=CreateFrame("Frame",nil,button)
        badge:SetSize(35,17);badge:SetPoint("BOTTOM",button,"BOTTOM",0,-3)
        badge:SetFrameLevel(button:GetFrameLevel()+4)
        badge:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1,insets={left=1,right=1,top=1,bottom=1}})
        badge:SetBackdropColor(.035,.035,.045,.96)
        badge:SetBackdropBorderColor(.45,.45,.48,1)
        badge.text=badge:CreateFontString(nil,"OVERLAY","GameFontNormal")
        badge.text:SetPoint("CENTER",badge,"CENTER",0,0)
        local font=badge.text:GetFont()
        if font then badge.text:SetFont(font,14,"OUTLINE") end
        button.valaniorTargetBadge=badge
    end
    button.rank:Hide();button.rank.texture:Hide()
    badge.text:SetText(current.."/"..target)
    if current<target then badge.text:SetTextColor(.35,.88,1)
    elseif current==target then badge.text:SetTextColor(.4,1,.45)
    else badge.text:SetTextColor(1,.35,.34) end
    badge:Show()
    return badge
end
