local T,R=Talented,Talented.Runes
local panel
local VISIBLE_ROWS=12
local quality={[1]='Common',[2]='Rare',[3]='Epic'}
local colors={[1]='1eff00',[2]='0070dd',[3]='a335ee'}
local function button(parent,label,width,x,y,action)
    local b=CreateFrame('Button',nil,parent,'UIPanelButtonTemplate')
    b:SetSize(width,24);b:SetPoint('TOPLEFT',parent,'TOPLEFT',x,y);b:SetText(label);b:SetScript('OnClick',action);return b
end
local function label(parent,text,x,y,font)
    local f=parent:CreateFontString(nil,'OVERLAY',font or 'GameFontNormal')
    f:SetPoint('TOPLEFT',parent,'TOPLEFT',x,y);f:SetJustifyH('LEFT');f:SetText(text);return f
end
local function say(msg)
    if msg and T.Print then T:Print(msg) end
end
local function info(id)
    if not id then return nil end
    local name,_,icon=GetSpellInfo(id);return name,icon
end
local function tooltip(owner,row,spell)
    if not GameTooltip or not spell then return end
    GameTooltip:SetOwner(owner,'ANCHOR_RIGHT');GameTooltip:SetHyperlink('spell:'..spell)
    if row and GetSpellDescription then
        for _,id in ipairs(row.ranks) do
            local d=ValaniorDatabase and ValaniorDatabase.Runes[id]
            local ok,description=pcall(GetSpellDescription,id)
            if ok and description and description~='' then
                GameTooltip:AddLine(((d and quality[d.quality]) or 'Rank')..': '..description,1,1,1,true)
            end
        end
    end
    GameTooltip:Show()
end
local function hideTooltip()if GameTooltip then GameTooltip:Hide()end end
local function shiftLink(id)
    if id and IsShiftKeyDown and IsShiftKeyDown() and GetSpellLink and ChatEdit_InsertLink then
        local l=GetSpellLink(id);if l then ChatEdit_InsertLink(l) end;return true
    end
end
-- Reuse exactly twelve buttons; scrolling only redraws the visible slice.
local function renderRows()
    local s,template,list=panel.state,panel.context,panel.list or {}
    local total=#list
    local first=total>0 and panel.offset+1 or 0
    panel.rangeLabel:SetText(('%d–%d of %d runes'):format(first,math.min(total,panel.offset+VISIBLE_ROWS),total))
    for i,b in ipairs(panel.rows) do
        local row=list[panel.offset+i];b.row=row
        if row then
            local equipped=s:Equipped(row.group);local owned=s.owned[row.group];local spell=template and (equipped and equipped.spellId or row.ranks[#row.ranks]) or owned or row.ranks[1]
            local d=s.db.Runes[spell];local name,icon=info(spell);b.icon:SetTexture(icon or row.icon or 'Interface\\Icons\\INV_Misc_QuestionMark')
            local col=(owned or template) and (colors[d.quality] or 'ffffff') or '888888'
            b.name:SetText('|cff'..col..(name or row.name)..'|r')
            local status
            if template then
                local known=owned and s.db.Runes[owned]
                local collected=not s.collectionReady and 'Unscanned' or known and ('|cff00ff00Known '..(quality[known.quality] or 'Rank')..'|r') or s.banished[row.group] and '|cffffaa00Banished|r' or 'Missing'
                status=(equipped and ('|cff00ffffPlan '..(quality[d.quality] or 'Rank')..'|r · ') or '')..collected
            else
                status=not s.ready and 'Unknown' or (equipped and '|cff00ff00Equipped|r') or (owned and (quality[d.quality] or 'Collected')) or (s.banished[row.group] and '|cffffaa00Banished|r') or 'Missing'
            end
            b.status:SetText((row.slotType==1 and 'Combat' or 'Utility')..'  ·  '..status)
            b:Show()
        else b:Hide() end
    end
end
local function setScrollOffset(value,fromSlider)
    if not panel then return end
    local max=math.max(0,#(panel.list or {})-VISIBLE_ROWS)
    local offset=math.max(0,math.min(max,math.floor((tonumber(value) or 0)+0.5)))
    local changed=panel.offset~=offset
    panel.offset=offset
    if not fromSlider and panel.scrollbar:GetValue()~=offset then
        panel.syncScroll=true;panel.scrollbar:SetValue(offset);panel.syncScroll=nil
    end
    if changed then hideTooltip();renderRows() end
end
local function wheel(_,delta)
    if panel and panel.context==R.CurrentTemplate() then setScrollOffset(panel.offset-delta*3) end
end
local function refresh()
    if not panel or not panel:IsShown() then return end
    local template=R.CurrentTemplate()
    local changed=panel.context~=template
    panel.context=template
    if changed then panel.filter='All';panel.offset=0;panel.collectionKey=nil end
    local s=template and R.TemplateState(template,panel.collectionKey) or (not template and R.state)
    panel.state=s
    if template and s and s.collection then panel.collectionKey=s.collection.key end
    local collectionOptions=template and s and R.CollectionOptions(s.classId) or {}

    panel.title:SetText(template and 'Talented – Template Runes' or 'Talented – Rune Collection')
    panel.help:SetText(template and 'Click to add/remove; right-click a planned rune to change rank.' or 'Click collected rune to equip; click equipped rune or slot to remove.')
    panel.filterButtons.Equipped:SetText(template and 'Planned' or 'Equipped')
    panel.filterButtons.Collected:SetText(template and 'Known' or 'Collected')
    for _,name in ipairs({'All','Collected','Missing','Equipped'}) do
        local b=panel.filterButtons[name]
        if panel.filter==name then b:Disable() else b:Enable() end
    end
    if template then panel.original:Disable();panel.refreshButton:Disable() else panel.original:Enable();panel.refreshButton:Enable() end
    panel.suppress:SetChecked(T.db and T.db.profile.suppressRuneAlert or false)
    local list={}
    if s then
        list=s:List(panel.filter,panel.search:GetText(),panel.slotFilter)
        local total=#s.entries;local collected=#s:List('Collected')
        panel.progress:SetText(template and ('Template: '..template.name..'  |  Known: '..(s.collectionReady and collected or '?')..'  |  Showing: '..#list) or s.ready and ('Collected: '..collected..' / '..total..'   |   Showing: '..#list) or ('Catalogue: '..total..' runes | Waiting for collection data'))
        panel.slotCount:SetText(s.ready and (s:SlotCount(1)..'/14 Combat   '..s:SlotCount(2)..'/2 Utility') or 'Waiting for equipped runes')
        local active=template and ('Collection: '..(s.collection and s.collection.name or 'Unscanned')) or 'Loadouts'
        if template then
            local stamp=s.collectionReady and s.collection.scanned
            local formatted=stamp and date and date('%m/%d %H:%M',stamp)
            panel.createLoadout:SetText(stamp and ('Last scan: '..(formatted or 'Saved')) or 'Not scanned')
        else panel.createLoadout:SetText('New loadout') end
        for _,l in ipairs(s.loadouts) do if l.active then active=l.title end end
        panel.loadout:SetText(active)
    else panel.progress:SetText('Valanior rune data unavailable.');panel.slotCount:SetText('');panel.loadout:SetText('Loadouts') end
    -- Unknown collections are not empty collections. Explain the empty
    -- Known/Missing result in the list itself, without covering available rows.
    panel.collectionNote:SetText(template and not (s and s.collectionReady)
        and (panel.filter=='Collected' or panel.filter=='Missing') and #list==0
        and ('Log into a '..template.class:sub(1,1)..template.class:sub(2):lower()..' to scan known runes.') or '')
    panel.list=list
    local max=math.max(0,#list-VISIBLE_ROWS)
    panel.offset=math.max(0,math.min(max,panel.offset or 0))
    panel.syncScroll=true
    panel.scrollbar:SetMinMaxValues(0,math.max(1,max));panel.scrollbar:SetValue(panel.offset)
    panel.syncScroll=nil
    if max>0 then panel.scrollbar:Show() else panel.scrollbar:Hide() end
    renderRows()
    local slots={[1]={},[2]={}}
    if s then for _,slot in ipairs(s.slots) do slots[slot.slotType][#slots[slot.slotType]+1]=slot end end
    for i,b in ipairs(panel.slots) do
        local kind=i<=14 and 1 or 2;local slot=slots[kind][i<=14 and i or i-14]
        b.spell=slot and slot.spellId
        if b.spell then
            local _,icon=info(b.spell)
            local d=s and s.db.Runes[b.spell]
            local row=d and s.byGroup[d.groupId]
            if not icon or icon=='' then icon=row and row.icon end
            b.icon:SetTexture(icon or 'Interface\\Icons\\INV_Misc_QuestionMark')
            b.icon:Show();b:Enable()
        else
            b.icon:Hide();b:Disable()
        end
    end
    if template then
        if #collectionOptions>0 then panel.loadout:Enable() else panel.loadout:Disable() end
        panel.createLoadout:Disable()
    elseif s and s.ready then panel.loadout:Enable();panel.createLoadout:Enable()
    else panel.loadout:Disable();panel.createLoadout:Disable() end
end
R.RefreshUI=refresh
local function actionState()
    if panel and panel.context~=R.CurrentTemplate() then refresh();return end
    return panel and panel.state
end
local function keepAboveTalents(f)
    -- Keep both windows on DIALOG so Blizzard confirmation popups can
    -- still raise above them. Reserve room for Talented child controls.
    local base=T.base or _G.TalentedFrame
    if base and base:IsShown() then
        local level=base:GetFrameLevel()+20
        if f:GetFrameLevel()<level then f:SetFrameLevel(level) end
    end
end
local function createPanel()
    local f=CreateFrame('Frame','TalentedRunesFrame',UIParent)
    f:SetSize(790,530);f:SetPoint('CENTER');f:SetFrameStrata('DIALOG');f:SetClampedToScreen(true)
    f:SetBackdrop({bgFile='Interface\\DialogFrame\\UI-DialogBox-Background',edgeFile='Interface\\Tooltips\\UI-Tooltip-Border',tile=true,tileSize=32,edgeSize=16,insets={left=5,right=5,top=5,bottom=5}})
    -- The stock dialog backdrop bitmap itself is translucent. A solid
    -- background texture keeps talent icons and scenery from showing through.
    local bg=f:CreateTexture(nil,'BACKGROUND')
    bg:SetPoint('TOPLEFT',f,'TOPLEFT',5,-5)
    bg:SetPoint('BOTTOMRIGHT',f,'BOTTOMRIGHT',-5,5)
    bg:SetTexture('Interface\\Buttons\\WHITE8X8')
    bg:SetVertexColor(0.065,0.065,0.08,1)
    f.solidBackground=bg
    f:SetMovable(true);f:EnableMouse(true);f:RegisterForDrag('LeftButton')
    f:SetScript('OnDragStart',function(self)self:StartMoving()end);f:SetScript('OnDragStop',function(self)self:StopMovingOrSizing()end)
    f:SetScript('OnHide',function(self)self:StopMovingOrSizing();hideTooltip()end)
    f:Hide();panel=f;f.filter='All';f.slotFilter='All types';f.offset=0;f.rows={};f.slots={}
    UISpecialFrames[#UISpecialFrames+1]='TalentedRunesFrame'
    local close=CreateFrame('Button',nil,f,'UIPanelCloseButton');close:SetPoint('TOPRIGHT',f,'TOPRIGHT',-2,-2);close:SetScript('OnClick',function()f:Hide()end)
    f.title=label(f,'Talented – Rune Collection',16,-13,'GameFontNormalLarge')
    f.progress=label(f,'',238,-17,'GameFontHighlight')
    f.slotCount=label(f,'',16,-54,'GameFontHighlightSmall')
    f.collectionNote=f:CreateFontString(nil,'OVERLAY','GameFontNormalLarge')
    f.collectionNote:SetPoint('CENTER',f,'TOPLEFT',491.5,-283)
    f.collectionNote:SetWidth(485)
    f.collectionNote:SetJustifyH('CENTER')
    f.collectionNote:SetTextColor(1,.8,.25)
    f.loadout=button(f,'Loadouts',194,14,-79,function(self)
        local s=actionState();if not s or not s.ready then return end
        local menu
        if s.isTemplate then
            local template=f.context
            menu={{text='Compare rune collection',isTitle=true,notCheckable=true}}
            for _,entry in ipairs(R.CollectionOptions(s.classId)) do
                local key=entry.key
                menu[#menu+1]={text=entry.name..(entry.ready and '' or ' (unscanned)'),checked=f.collectionKey==key,func=function()
                    if R.CurrentTemplate()==template then f.collectionKey=key;f.offset=0;refresh() end
                end}
            end
        else
            menu={{text='Select loadout',isTitle=true,notCheckable=true}}
            for _,l in ipairs(s.loadouts) do
                local id=l.id
                menu[#menu+1]={text=l.title,checked=l.active,func=function()local state=actionState();if state and not state.isTemplate then state:ActivateLoadout(id)end end}
            end
        end
        if not f.dropdown then f.dropdown=CreateFrame('Frame','TalentedRunesLoadoutMenu',UIParent,'UIDropDownMenuTemplate') end
        EasyMenu(menu,f.dropdown,self,0,0,'MENU')
    end)
    f.createLoadout=button(f,'New loadout',194,14,-108,function()local s=actionState();if s and not s.isTemplate then StaticPopup_Show('TALENTED_NEW_VALANIOR_LOADOUT')end end)
    StaticPopupDialogs.TALENTED_NEW_VALANIOR_LOADOUT={text='New rune loadout name:',button1=ACCEPT or 'Create',button2=CANCEL or 'Cancel',hasEditBox=true,timeout=0,whileDead=true,hideOnEscape=true,OnAccept=function(self)
        local s=actionState();if s and not s.isTemplate and not s:AddLoadout(self.editBox:GetText()) then say('Enter a valid loadout name.') end
    end}
    for i=1,16 do
        -- Plain slot button like Valanior's native rune panel: no red
        -- UIPanelButtonTemplate normal texture in the icon's draw layer.
        local b=CreateFrame('Button',nil,f);b:SetSize(36,36)
        local x,y;if i<=14 then x=18+((i-1)%4)*46;y=-151-math.floor((i-1)/4)*43 else x=18+(i-15)*46;y=-336 end
        b:SetPoint('TOPLEFT',f,'TOPLEFT',x,y)
        local border=b:CreateTexture(nil,'BACKGROUND');border:SetAllPoints(b);border:SetTexture('Interface\\Buttons\\WHITE8X8');border:SetVertexColor(.38,.38,.40,1)
        local fill=b:CreateTexture(nil,'BORDER');fill:SetPoint('TOPLEFT',b,'TOPLEFT',1,-1);fill:SetPoint('BOTTOMRIGHT',b,'BOTTOMRIGHT',-1,1);fill:SetTexture('Interface\\Buttons\\WHITE8X8');fill:SetVertexColor(.065,.065,.08,1)
        b.icon=b:CreateTexture(nil,'ARTWORK');b.icon:SetPoint('TOPLEFT',b,'TOPLEFT',3,-3);b.icon:SetSize(30,30);b.icon:Hide()
        b:SetHighlightTexture('Interface\\Buttons\\ButtonHilight-Square','ADD')
        b:SetScript('OnClick',function(self)local s=actionState();if self.spell and s and not shiftLink(self.spell) then s:RemoveSlot(self.spell);refresh() end end)
        b:SetScript('OnEnter',function(self)tooltip(self,nil,self.spell)end);b:SetScript('OnLeave',hideTooltip)
        f.slots[i]=b
    end
    label(f,'Utility slots',17,-322,'GameFontNormalSmall')
    f.original=button(f,'Original rune window',194,14,-389,function()
        if R.CurrentTemplate() then return end
        -- Original window retains banish/refund and advanced loadout editing.
        if RuneCollection then RuneCollection:Show() elseif extraButton and extraButton.Click then extraButton:Click() end
        f:Hide()
    end)
    f.refreshButton=button(f,'Refresh collection',194,14,-419,function()if not R.CurrentTemplate() and not R.Request(true) then say('Rune service unavailable.')end end)
    f.suppress=CreateFrame('CheckButton',nil,f,'UICheckButtonTemplate')
    f.suppress:SetSize(24,24);f.suppress:SetPoint('TOPLEFT',f,'TOPLEFT',14,-458)
    label(f,'Suppress new rune alerts',41,-463,'GameFontHighlightSmall')
    label(f,'Rune choices still appear.',41,-480,'GameFontHighlightSmall')
    f.suppress:SetScript('OnClick',function(self)R.SetSuppress(self:GetChecked())end)
    f.search=CreateFrame('EditBox',nil,f,'InputBoxTemplate');f.search:SetSize(290,26);f.search:SetPoint('TOPLEFT',f,'TOPLEFT',240,-43);f.search:SetAutoFocus(false)
    label(f,'Search name or effect',540,-51,'GameFontHighlightSmall')
    f.search:SetScript('OnTextChanged',function()f.offset=0;f.searchDelay=0.3 end)
    f.search:SetScript('OnEnterPressed',function(self)self:ClearFocus();f.searchDelay=nil;refresh()end)
    f.search:SetScript('OnEscapePressed',function(self)self:ClearFocus()end)
    f:SetScript('OnUpdate',function(self,elapsed)keepAboveTalents(self);if self.context~=R.CurrentTemplate() then refresh();if not self.context then R.Request(false) end end;if self.searchDelay then self.searchDelay=self.searchDelay-elapsed;if self.searchDelay<=0 then self.searchDelay=nil;refresh()end end end)
    f.filterButtons={}
    for i,name in ipairs({'All','Collected','Missing','Equipped'}) do
        local text=name
        local b=button(f,text,90,238+(i-1)*93,-76,function()f.filter=text;f.offset=0;refresh()end)
        f.filterButtons[i]=b;f.filterButtons[text]=b
    end
    f.filterButtons.All:Disable()
    f.typeButton=button(f,f.slotFilter,150,616,-76,function(self)
        local opts={['All types']='Combat',Combat='Utility',Utility='All types'}
        f.slotFilter=opts[f.slotFilter];self:SetText(f.slotFilter);f.offset=0;refresh()
    end)
    for i=1,VISIBLE_ROWS do
        local b=CreateFrame('Button',nil,f);b:SetSize(507,29);b:SetPoint('TOPLEFT',f,'TOPLEFT',238,-109-(i-1)*29)
        b:SetHighlightTexture('Interface\\QuestFrame\\UI-QuestTitleHighlight','ADD')
        b:EnableMouseWheel(true);b:SetScript('OnMouseWheel',wheel)
        b.icon=b:CreateTexture(nil,'ARTWORK');b.icon:SetSize(24,24);b.icon:SetPoint('LEFT',b,'LEFT',2,0)
        b.name=b:CreateFontString(nil,'OVERLAY','GameFontHighlight');b.name:SetPoint('LEFT',b,'LEFT',32,0);b.name:SetWidth(255);b.name:SetJustifyH('LEFT')
        b.status=b:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall');b.status:SetPoint('RIGHT',b,'RIGHT',-6,0)
        if b.RegisterForClicks then b:RegisterForClicks('LeftButtonUp','RightButtonUp') end
        b:SetScript('OnEnter',function(self)
            local s=actionState()
            if self.row and s then local equipped=s:Equipped(self.row.group);tooltip(self,self.row,s.isTemplate and (equipped and equipped.spellId or self.row.ranks[#self.row.ranks]) or s.owned[self.row.group] or self.row.ranks[1])end
        end)
        b:SetScript('OnLeave',hideTooltip)
        b:SetScript('OnClick',function(self,mouse)
            local s=actionState();if not self.row or not s then return end
            local equipped=s:Equipped(self.row.group)
            local id=s.isTemplate and (equipped and equipped.spellId or self.row.ranks[#self.row.ranks]) or s.owned[self.row.group] or self.row.ranks[1]
            if shiftLink(id) then return end
            local ok,why
            if mouse=='RightButton' then
                if not s.isTemplate then return end
                ok,why=s:CycleRank(self.row.group)
            else ok,why=s:Toggle(self.row.group) end
            if not ok then say(why) end;refresh()
        end);f.rows[i]=b
    end
    local scroll=CreateFrame('Slider','TalentedRuneListScrollBar',f)
    scroll:SetOrientation('VERTICAL');scroll:SetSize(17,346)
    scroll:SetPoint('TOPLEFT',f,'TOPLEFT',753,-109)
    scroll:EnableMouse(true);scroll:EnableMouseWheel(true);scroll:SetScript('OnMouseWheel',wheel)
    local track=scroll:CreateTexture(nil,'BACKGROUND');track:SetAllPoints(scroll)
    track:SetTexture('Interface\\Buttons\\WHITE8X8');track:SetVertexColor(.16,.16,.18,1)
    scroll:SetThumbTexture('Interface\\Buttons\\UI-ScrollBar-Knob')
    local thumb=scroll:GetThumbTexture();if thumb then thumb:SetSize(18,24) end
    scroll:SetMinMaxValues(0,1);scroll:SetValueStep(1)
    scroll:SetScript('OnValueChanged',function(self,value) if not f.syncScroll then setScrollOffset(value,true) end end)
    f.scrollbar=scroll
    f:EnableMouseWheel(true);f:SetScript('OnMouseWheel',wheel)
    f.rangeLabel=label(f,'',438,-470,'GameFontHighlight')
    f.help=label(f,'Click collected rune to equip; click equipped rune or slot to remove.',238,-500,'GameFontHighlightSmall')
    return f
end
function R.Open()
    if not R.CurrentTemplate() then R.Connect() end
    local f=panel or createPanel();if f:IsShown() then f:Hide();return end
    f:Show();keepAboveTalents(f);refresh();if not R.CurrentTemplate() then R.Request(false) end
end
local previous=T.CreateBaseFrame
function T:CreateBaseFrame(...)
    local base=previous(self,...)
    -- Some Talented versions replace CreateBaseFrame with a cached accessor.
    -- Reuse the original Glyphs control and its layout anchors, rather than
    -- adding a duplicate button over the talent point display.
    if base and base.bglyphs and not base.runesButton then
        local b=base.bglyphs
        b:SetText('Runes');b:SetScript('OnClick',R.Open)
        base.runesButton=b
    end
    return base
end
SLASH_TALENTEDRUNES1='/trunes'
SlashCmdList.TALENTEDRUNES=R.Open
