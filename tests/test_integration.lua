-- Minimal WoW/Ace stubs; load the real addon core and its new adapter.
GREEN_FONT_COLOR={r=0,g=1,b=0};NORMAL_FONT_COLOR={r=1,g=.8,b=0};GRAY_FONT_COLOR={r=.5,g=.5,b=.5};RED_FONT_COLOR={r=1,g=0,b=0};HIGHLIGHT_FONT_COLOR={r=1,g=1,b=1}
local classes={'WARRIOR','PALADIN','HUNTER','ROGUE','PRIEST','DEATHKNIGHT','SHAMAN','MAGE','WARLOCK','DRUID'}
RAID_CLASS_COLORS={};for _,c in ipairs(classes) do RAID_CLASS_COLORS[c]={r=1,g=1,b=1} end
StaticPopupDialogs={};AUTOCOMPLETE_LIST={WHISPER={}};GameMenuButtonOptions={Enable=function()end,Disable=function()end,SetButtonState=function()end};local messages={};local locales=setmetatable({},{__index=function(_,k)return k end})
LibStub=function(name)
 if name=='AceAddon-3.0' then return {NewAddon=function()return {Print=function(_,msg)messages[#messages+1]=msg end} end} end
 if name=='AceLocale-3.0' then return {GetLocale=function()return locales end} end
 return {}
end
FillLocalizedClassList=function(dest)for _,c in ipairs(classes)do dest[c]=c end end
GetLocale=function()return 'enUS'end
UnitClass=function()return 'Paladin','PALADIN'end
GetNumTalentTabs=function()return 4 end
GetNumTalentGroups=function()return 1 end
GetActiveTalentGroup=function()return 1 end
local tree,learned,preview,spells={}, {}, {},{}
local function data(i,j)local tr=tree[5-i].talents;return tr[#tr-j+1]end
GetTalentTabInfo=function(i)return tree[5-i].name,nil,0,'PaladinCombat' end
GetNumTalents=function(i)return #tree[5-i].talents end
GetSpellInfo=function(id)return spells[id],nil,'icon'end
local malformed=false
GetTalentInfo=function(i,j) local a=data(i,j);return a.name,nil,a.row,a.column,learned[a.id] or 0,#a.ranks+(malformed and 1 or 0),false,true,preview[a.id] or learned[a.id] or 0 end
GetUnspentTalentPoints=function()return 61 end
local calls,commits,reset,learnedViaClick=0,0,0,nil
GetCVar=function()return '0'end;SetCVar=function()end
ResetGroupPreviewTalentPoints=function()preview={};reset=reset+1 end
local blocked=false
AddPreviewTalentPoints=function(i,j,delta)calls=calls+1;if not blocked then local a=data(i,j);preview[a.id]=(preview[a.id] or learned[a.id] or 0)+delta end end
LearnPreviewTalents=function()commits=commits+1 end
LearnTalent=function(i,j)learnedViaClick={i,j}end
wipe=function(t)for k in pairs(t)do t[k]=nil end;return t end
strjoin=function(sep,...)return table.concat({...},sep)end
strsplit=function(sep,str)local t={};for a in (str..sep):gmatch('(.-)'..sep:gsub('[%W]','%%%1'))do t[#t+1]=a end;return unpack(t)end
format=string.format
local noop=function()end

local widgets={}
local function widget(parent)
 local w={parent=parent,scripts={},visible=true}
 local m={GetParent=function(self)return self.parent end,SetParent=function(self,p)self.parent=p end,
 SetScript=function(self,event,fn)self.scripts[event]=fn end,RegisterForDrag=function(self,button)self.drag=button end}
 m.SetText=function(self,v)self.text=v end
 m.GetText=function(self)return rawget(self,'text') or "" end
 m.GetTextWidth=function(self)return #(self.text or "")*7 end
 m.GetScript=function(self,k)return self.scripts[k] end
 m.SetFormattedText=function(self,fmt,...)self.text=string.format(fmt,...)end
 m.SetTexture=function(self,v)self.image=v end
 m.Show=function(self)self.visible=true end
 m.Hide=function(self)self.visible=false end
 m.IsShown=function(self)return self.visible end
 m.GetFrameLevel=function(self)return 4 end
 m.CreateTexture=function(self)return widget(self)end
 m.CreateFontString=function(self)return widget(self)end
 return setmetatable(w,{__index=function(_,k)if k=='talentDragStarted' or k=='specInfoButton' or k=='runesButton' or k=='child' or k=='target' or k=='valaniorTargetBadge' then return rawget(w,k) end;return m[k] or noop end})
end
CreateFrame=function(_,name,parent,template)
 local f=widget(parent);f.template=template
 f.SetBackdrop=function(self,v)self.definedBackdrop=v end
 f.SetBackdropColor=function(self,r,g,b,a)self.bg={r,g,b,a}end
 f.SetBackdropBorderColor=function(self,r,g,b,a)self.bd={r,g,b,a}end
 if name then widgets[name]=f end;return f
end
dofile('Talented/core.lua')
dofile('Talented/options.lua')
dofile('Talented/spelldata.lua')
dofile('Talented/tabdata.lua')
dofile('Talented/spell.lua')
dofile('Talented/check.lua')
dofile('Talented/encode.lua')
dofile('Talented/viewmode.lua')
dofile('Talented/view.lua')
dofile('Talented/editmode.lua')
dofile('Talented/learn.lua')
dofile('Talented/other.lua')
dofile('Talented/chat.lua')
dofile('Talented/tips.lua')
dofile('Talented/apply.lua')
dofile('Talented/inspectui.lua')
dofile('Talented/wowhead.lua')
dofile('Talented/wowdb.lua')
dofile('Talented/mmochamp.lua')
dofile('Talented/ui/pool.lua')
dofile('Talented/ui/base.lua')
dofile('Talented/ui/trees.lua')
dofile('Talented/ui/buttons.lua')
dofile('Talented/ui/branches.lua')
dofile('Talented/ui/arrows.lua')
dofile('Talented/ui/lines.lua')
dofile('Talented/ui/menu.lua')
dofile('Talented/pet.lua')
dofile('Talented/glyph.lua')
dofile('Talented/whpet.lua')
dofile('Talented/ValaniorData.lua')
dofile('Talented/ValaniorCore.lua')
dofile('Talented/ValaniorAdapter.lua')
local T,V=Talented,Talented.Valanior
tree=V.Classes.PALADIN.trees;for _,tr in ipairs(tree)do for _,a in ipairs(tr.talents)do for _,id in ipairs(a.ranks)do spells[id]=a.name end end end
T.db={profile={confirmlearn=false,level_cap=true},global={templates={}}};T.UpdateView=noop;T.EnableUI=noop
-- Original modular base constructor and SpecTabs compose with our rune/search controls.
UIParent=widget();UISpecialFrames={};SlashCmdList={}
UnitExists=function()return false end
GLYPHS='Glyphs';TALENT_SPEC_ACTIVATE='Activate';TALENT_SPEC_PRIMARY='Primary Talents';TALENT_SPEC_SECONDARY='Secondary Talents'
T.db.profile.offset=48;T.db.profile.scale=1;T.db.profile.add_bottom_offset=true
T.LoadFramePosition=noop;T.SetFrameLock=noop
dofile('Talented/ValaniorRunes.lua')
dofile('Talented/ValaniorRunesUI.lua')
dofile('Talented_SpecTabs/core.lua')
local originalBase=T:CreateBaseFrame()
assert(originalBase==T.base and originalBase.talentSearch==widgets.TalentedTalentSearchBox)
assert(originalBase.runesButton==originalBase.bglyphs and originalBase.runesButton.text=='Runes')
assert(T.tabs and T.tabs.spec1 and T.tabs.spec2 and T:CreateBaseFrame()==originalBase)
print('Original modular base frame, rune and search controls, and original SpecTabs loading passed')
local url='https://valanior.net/calculator?class=2&tab=talents&spec=18&t=-5502501352031320012133010311-35'
local t=assert(T:ImportTemplate(url));assert(T.db.global.templates[t.name]==t and t.valaniorSpec==18 and V.Count(t)==61)
assert(T.exporters.Valanior(T,t)==url and commits==0 and calls==0)
originalBase.view:SetTemplate(t)
assert(originalBase.view.class=='PALADIN')
for tab=1,4 do assert(originalBase.view:GetUIElement(tab) and originalBase.view:GetUIElement(tab,1)) end
assert(originalBase.points.text=='61/61')
print('Original talent frame rendered all four trees and correct point limit')

local badgeButton=originalBase.view:GetUIElement(1,1)
local badge=T:UpdateTargetBadge(badgeButton,2,5)
assert(badge and badge.text.text=='2/5' and badge:IsShown())
T:UpdateTargetBadge(badgeButton,0,5);assert(badge.text.text=='0/5')
T:UpdateTargetBadge(badgeButton,5,5);assert(badge.text.text=='5/5')
T:UpdateTargetBadge(badgeButton,4,3);assert(badge.text.text=='4/3')
T:UpdateTargetBadge(badgeButton,0,0);assert(not badge:IsShown())
T:UpdateTargetBadge(badgeButton,2,nil);assert(not badge:IsShown())
print('Readable current/target badges and no 0/0 clutter passed')


T:PackTemplate(t);assert(t.code:sub(1,3)=='V1:' and T:GetTemplateStringClass(t.code)=='PALADIN');T:UnpackTemplate(t);assert(T.exporters.Valanior(T,t)==url)
assert(not T:ImportTemplate('https://other.example/calculator?class=2&tab=talents&t=1'))
assert(T:ValaniorCheckLive('PALADIN',nil,1));local tab,index=T:ValaniorLearnIndices('PALADIN',4,1);assert(tab==1 and index==#tree[4].talents)
local simple=V.Blank('PALADIN');simple[4][1]=1;T.template=simple;T:ApplyCurrentTemplate();assert(commits==1 and calls==1)
blocked=true;T:ApplyCurrentTemplate();assert(commits==1 and reset>=3);blocked=false
malformed=true;T:ApplyCurrentTemplate();assert(commits==1);assert(not T:ValaniorLearnIndices('PALADIN',4,1));malformed=false
T:LearnTalent(simple,4,1);assert(learnedViaClick[1]==1 and learnedViaClick[2]==#tree[4].talents)
print('Real Talented import, packed template, live map, guarded Apply and learn tests passed')

-- Spellbook-only action cursor; no learning or editing from a drag.
local active=V.Blank('PALADIN');active.talentGroup=1
local view={template=active,class='PALADIN',spec=1}
local dragTalent=tree[4].talents[1];local dragID=dragTalent.ranks[1]
local pickup,passive,combat,cursor=nil,false,false,nil
GetNumSpellTabs=function()return 1 end
GetSpellTabInfo=function()return 'Holy','icon',0,2 end
GetSpellName=function(i) return i==2 and dragTalent.name or 'Other'end
GetSpellLink=function(i,book) return '|Hspell:'..(i==2 and dragID or 999999)..'|h[Spell]|h'end
IsPassiveSpell=function(i) return i==2 and passive end
PickupSpell=function(i,book)pickup={i,book}end
GetCursorInfo=function()return cursor end
InCombatLockdown=function()return combat end
BOOKTYPE_SPELL='spell'
learned[dragTalent.id]=1
assert(T:PickupTalentSpell(view,4,1) and pickup[1]==2 and pickup[2]=='spell','learned active talent must reach spellbook cursor')
pickup=nil;passive=true;assert(not T:PickupTalentSpell(view,4,1) and not pickup)
passive=false;learned[dragTalent.id]=0;assert(not T:PickupTalentSpell(view,4,1) and not pickup)
learned[dragTalent.id]=1;active.talentGroup=2;assert(not T:PickupTalentSpell(view,4,1) and not pickup)
active.talentGroup=nil;assert(not T:PickupTalentSpell(view,4,1) and not pickup)
active.talentGroup=1;combat=true;assert(not T:PickupTalentSpell(view,4,1) and not pickup)
combat=false;cursor='item';assert(not T:PickupTalentSpell(view,4,1) and not pickup)
cursor=nil;dragID=999998;assert(not T:PickupTalentSpell(view,4,1) and not pickup,'never use a name-only match')
print('Learned active talent pickup and safeguards passed')

local oldRank=dragTalent.ranks[1]
dragTalent.ranks[1]=84350;spells[84350]=dragTalent.name;dragID=84386
assert(T:PickupTalentSpell(view,4,1) and pickup[1]==2,'explicit spell teaching effect must resolve through spellbook')
dragTalent.ranks[1]=oldRank;dragID=oldRank
local clicked=0;view.OnTalentClick=function()clicked=clicked+1 end
T.Pool:changeSet('drag-test')
local parent=widget();parent.tab=4;parent.view=view;parent.child=false
local b=T:MakeButton(parent);b.id=1
assert(b.drag=='LeftButton' and b.scripts.OnDragStart)
pickup=nil;b.scripts.OnMouseDown(b);b.scripts.OnDragStart(b);assert(pickup[1]==2)
b.scripts.OnClick(b,'LeftButton');assert(clicked==0,'drag release cannot learn a talent')
b.scripts.OnMouseDown(b);b.scripts.OnClick(b,'LeftButton');assert(clicked==1,'regular click unchanged')
passive=true;pickup=nil;b.scripts.OnMouseDown(b);b.scripts.OnDragStart(b);b.scripts.OnClick(b,'LeftButton')
assert(not pickup and clicked==1,'unsuccessful passive drag must not spend talent')
print('Actual talent button drag, click and taught-spell handling passed')

-- The default Valanior specialization overview should be available from every tree.
local count=0
for class,c in pairs(V.Classes) do
 for tab,treeData in ipairs(c.trees) do
  local spec=assert(T:GetValaniorSpecInfo(class,tab))
  assert(spec.id==treeData.spec and #spec.spells==5)
  count=count+1
 end
end
assert(count==40)
local destro=assert(T:GetValaniorSpecInfo('WARLOCK',4))
assert(destro.name=='Destruction' and destro.spells[1].id==1100019 and destro.spells[2].id==83048 and destro.spells[3].id==59172 and destro.spells[4].id==47811 and destro.spells[5].id==47838)
assert(not T:GetValaniorSpecInfo('Ferocity',1) and not T:GetValaniorSpecInfo('PALADIN',5))
local treeFrame=widget();treeFrame.view={class='WARLOCK'};treeFrame.tab=4
local chosen
local actualOpen=T.OpenValaniorSpecInfo
T.OpenValaniorSpecInfo=function(_,class,tab)chosen={class,tab}end
T:AttachValaniorSpecInfoButton(treeFrame,'WARLOCK')
assert(treeFrame.specInfoButton and treeFrame.specInfoButton.scripts.OnClick)
treeFrame.specInfoButton.scripts.OnClick(treeFrame.specInfoButton);assert(chosen[1]=='WARLOCK' and chosen[2]==4)
treeFrame.view.class='PALADIN';treeFrame.tab=4
treeFrame.specInfoButton.scripts.OnClick(treeFrame.specInfoButton);assert(chosen[1]=='PALADIN' and chosen[2]==4,'pooled tree button uses current tree')
print('All 40 specialization overviews and reusable tree-button bindings passed')

T.OpenValaniorSpecInfo=actualOpen
UIParent=widget();UISpecialFrames={}
local tip
GameTooltip={SetOwner=noop,SetHyperlink=function(_,link)tip=link end,Show=noop,Hide=noop}
T:OpenValaniorSpecInfo('WARLOCK',4,treeFrame)
local p=assert(widgets.TalentedSpecializationInfo)
assert(p:IsShown() and p.title.text=='Destruction' and #p.rows==5)
assert(p.rows[1].spellId==1100019 and p.rows[2].spellId==83048)
p.rows[2].scripts.OnEnter(p.rows[2]);assert(tip=='spell:83048','hover must open real spell tooltip')
T:OpenValaniorSpecInfo('PALADIN',4,treeFrame);assert(p.title.text=='Inquisitor' and p:IsShown())
T:OpenValaniorSpecInfo('PALADIN',4,treeFrame);assert(not p:IsShown())
print('Spec info panel rendering, exact spell hover and toggle passed')

-- Target selection returns to the active live tree in edit mode without spending.
local liveTemplate=V.Blank('PALADIN');liveTemplate.name='Primary';liveTemplate.talentGroup=1
local savedTemplate=V.Blank('PALADIN');savedTemplate.name='Respec plan'
T.db.char={targets={}};T.db.global.templates[savedTemplate.name]=savedTemplate
local activeSpec=liveTemplate
T.GetActiveSpec=function()return activeSpec end
local opened,mode,resetDialog
T.OpenTemplate=function(self,t)opened=t;self.template=t end
T.SetMode=function(self,m)mode=m;self.mode=m end
T.template=savedTemplate
assert(T:SelectValaniorTarget(1,savedTemplate.name))
assert(T.db.char.targets[1]==savedTemplate.name and opened==liveTemplate and mode=='edit')
assert(T:SelectValaniorTarget(1,savedTemplate.name),'setting existing target again returns to it')
assert(T.db.char.targets[1]==savedTemplate.name)
assert(not T:SelectValaniorTarget(2,savedTemplate.name),'do not silently switch active talent groups')
activeSpec=nil;assert(not T:SelectValaniorTarget(1,savedTemplate.name));activeSpec=liveTemplate
StaticPopupDialogs.DIALOG_CONFIRM_RESET_ALL_TALENT={OnAccept=function()error('must not reset without native confirmation')end}
StaticPopup_Show=function(name)resetDialog=name;return {}end
assert(T:RequestValaniorReset() and resetDialog=='DIALOG_CONFIRM_RESET_ALL_TALENT','reset opens confirmation only')
T.template=savedTemplate;resetDialog=nil;assert(not T:RequestValaniorReset() and not resetDialog,'do not reset while looking at a saved build')
T.template=liveTemplate;combat=true;assert(not T:RequestValaniorReset() and not resetDialog);combat=false
print('Target returns to active spec in edit mode; reset uses guarded native dialog')
CLASS_SORT_ORDER=classes
TALENT_SPEC_PRIMARY="Primary Talents";TALENT_SPEC_SECONDARY="Secondary Talents"
T.template=savedTemplate
T:MakeActionMenu()
local targetEntry=T:GetNamedMenu('Target')
assert(targetEntry.text=='Set as target' and targetEntry.arg1==1 and not targetEntry.disabled)
targetEntry.func(targetEntry,targetEntry.arg1,targetEntry.arg2)
assert(opened==liveTemplate and T.template==liveTemplate and mode=='edit')
T:MakeActionMenu()
local resetEntry=T:GetNamedMenu('ResetValaniorTalents')
assert(resetEntry.text=='Reset talents...' and not resetEntry.disabled)
resetDialog=nil;resetEntry.func();assert(resetDialog=='DIALOG_CONFIRM_RESET_ALL_TALENT')
local cleared=false
T.base={view={ClearTarget=function()cleared=true end}}
targetEntry=T:GetNamedMenu('Target');assert(targetEntry.text=='Clear target')
targetEntry.func(targetEntry,1,nil);assert(cleared and not T.db.char.targets[1])
T.template=savedTemplate;T:MakeActionMenu();assert(T:GetNamedMenu('ResetValaniorTalents').disabled)
print('Actions menu target and reset entries verified; clear target retained')


-- Main view highlights all matching talents by tooltip text across all four trees.
local q='uniquematch'
local queryBox={GetText=function()return q end,Show=noop,Hide=noop}
local matchText={SetText=function(self,text)self.text=text end,Show=noop,Hide=noop}
local clear={Show=noop,Hide=noop}
local searchView={class='PALADIN',frame={talentSearch=queryBox,talentSearchCount=matchText,talentSearchClear=clear},buttons={}}
for tab,treeData in ipairs(tree) do
 searchView.buttons[tab]={}
 for index in ipairs(treeData.talents) do searchView.buttons[tab][index]={SetAlpha=function(self,a)self.alpha=a end} end
end
function searchView:GetUIElement(tab,index)return self.buttons[tab][index]end
local marker=tree[4].talents[1].ranks[#tree[4].talents[1].ranks]
GetSpellDescription=function(id)return id==marker and 'UniqueMatch' or 'Other' end
T.GetTalentDesc=function()return ''end
T:RefreshTalentSearch(searchView)
assert(matchText.text=='1 matches' and searchView.buttons[4][1].alpha==1 and searchView.buttons[1][1].alpha==0.20)
q='';T:RefreshTalentSearch(searchView)
assert(searchView.buttons[1][1].alpha==1 and matchText.text=='Search names or effects')
print('Four-tree search highlight and clear passed')


-- Search field must own a visible background and border without ElvUI's skin.
local edit=T:CreateTalentSearchField(widget())
assert(edit==widgets.TalentedTalentSearchBox and not rawget(edit,'template'),'Must not depend on InputBoxTemplate')
assert(edit.definedBackdrop.bgFile and edit.definedBackdrop.edgeFile and edit.bg[4]==1 and edit.bd[4]==1)
assert(edit.scripts.OnTextChanged and edit.scripts.OnEnterPressed and edit.scripts.OnEscapePressed)
print('Search field has independent opaque background and border')


-- Class headers open their submenu without closing the root dropdown.
CLASS_SORT_ORDER=classes
TALENT_SPEC_PRIMARY="Primary Talents";TALENT_SPEC_SECONDARY="Secondary Talents"
T.menus=nil
T.alternates={V.Blank('PALADIN')}
T.alternates[1].talentGroup=1
T.template=t
local menu=T:MakeTemplateMenu()
local header=T:GetNamedMenu('PALADIN')
assert(header.hasArrow and not header.disabled and header.keepShownOnClick and header.notCheckable and header.func,'Class header must be clickable without closing root menu')
local opened,checked,closed=0,false,false
local button={GetName=function()return 'TestClassHeader' end}
button.GetScript=function(self,event)assert(event=='OnEnter');return function(b)assert(b==button);opened=opened+1 end end
_G.TestClassHeaderCheck={Hide=function()checked=false end,Show=function()checked=true end}
-- Native UIDropDownMenuButton_OnClick shows a check when keepShownOnClick.
if header.keepShownOnClick then checked=true else closed=true end
header.func(button)
assert(opened==1 and not checked and not closed)
assert(header.menuList[1].func and not header.menuList[1].keepShownOnClick,'Selecting a saved build must still close the menu')
_G.TestClassHeaderCheck=nil
print('Class menu click opens submenu; selecting template still closes normally')

-- Template copies and persisted packed records preserve independent rune lists.
t.valaniorRunes={12345,45678}
local copy=T:CopyTemplate(t)
assert(copy.valaniorRunes and #copy.valaniorRunes==2 and copy.valaniorRunes~=t.valaniorRunes)
copy.valaniorRunes[1]=99;assert(t.valaniorRunes[1]==12345)
T:PackTemplate(t);T:UnpackTemplate(t);assert(#t.valaniorRunes==2)
local stored=T.db.global.templates
T.db.RegisterCallback=function()end
T:LoadTemplates()
T:OnDatabaseShutdown(nil,{global={templates=stored}})
assert(type(stored[t.name])=='table' and stored[t.name].code and #stored[t.name].valaniorRunes==2)
print('Template rune copy/pack/database shutdown persistence passed')
