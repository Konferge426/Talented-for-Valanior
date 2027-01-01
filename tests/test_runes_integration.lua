-- Real client catalogue and actual hooks driven through fixture events.
Talented={db={profile={}},defaults={profile={}},options={args={options={args={}}}}}
dofile(os.getenv('VALANIOR_RUNE_DB') or 'native/ValaniorDatabase.lua')
local sent={}
AIO={Handle=function(...)sent[#sent+1]={...}end}
UnitClass=function()return 'Paladin','PALADIN',2 end
GetSpellInfo=function(id)return 'Spell '..id,nil,'icon'end
GetSpellDescription=function(id)return 'effect '..id end
RunesAIO={}
for _,name in ipairs({'ON_PLAYER_LOGIN','ON_NEW_RUNE','ON_REFRESH_SLOT_RUNE','ON_REFRESH_LOADOUT'})do RunesAIO[name]=function()end end
hooksecurefunc=function(tab,key,hook)local orig=tab[key];tab[key]=function(...)orig(...);hook(...)end end
ExtraButtonAlert={Hide=function(self)self.hidden=true end,HookScript=function(self,_,fn)self.show=fn end}
Talented.CreateBaseFrame=function(self)return self.base end
local frames={}
local function frame(name)
 local f={visible=true,enabled=true,scripts={},text='',name=name}
 local methods={SetSize=function()end,SetWidth=function()end,SetHeight=function()end,SetPoint=function(self,...)self.point={...}end,SetFrameStrata=function(self,v)self.strata=v end,SetFrameLevel=function(self,v)self.level=v end,SetToplevel=function(self,v)self.toplevel=v end,SetBackdrop=function()end,SetBackdropColor=function()end,SetMovable=function()end,SetClampedToScreen=function()end,EnableMouse=function()end,RegisterForDrag=function()end,RegisterEvent=function()end,SetAutoFocus=function()end,SetJustifyH=function(self,v)self.justify=v end,SetTextColor=function()end,SetTexture=function(self,v)self.texture=v end,SetVertexColor=function(self,r,g,b,a)self.vertex={r,g,b,a}end,SetTexCoord=function()end,SetNormalFontObject=function()end,SetHighlightTexture=function()end,ClearFocus=function()end,StartMoving=function()end,StopMovingOrSizing=function()end,SetAllPoints=function()end,SetChecked=function(self,v)self.checked=v end,GetChecked=function(self)return self.checked end,SetText=function(self,v)self.text=v end,GetText=function(self)return self.text end,SetScript=function(self,k,v)self.scripts[k]=v end,HookScript=function(self,k,v)self.scripts[k]=v end,Hide=function(self)self.visible=false end,Show=function(self)self.visible=true;if self.scripts.OnShow then self.scripts.OnShow(self) end end,IsShown=function(self)return self.visible end,Enable=function(self)self.enabled=true end,Disable=function(self)self.enabled=false end,GetFrameLevel=function(self)return self.level or 3 end}
 function methods.EnableMouseWheel()end
 function methods.SetOrientation(self,o)self.orientation=o end
 function methods.SetMinMaxValues(self,a,b)self.min=a;self.max=b end
 function methods.SetValueStep(self,v)self.step=v end
 function methods.SetThumbTexture()end
 function methods.GetThumbTexture(self)if not self.thumb then self.thumb=frame()end;return self.thumb end
 function methods.SetValue(self,v)self.value=v;if self.scripts.OnValueChanged then self.scripts.OnValueChanged(self,v)end end
 function methods.GetValue(self)return self.value or 0 end
 function methods.CreateFontString()return frame()end
 function methods.CreateTexture()return frame()end
 setmetatable(f,{__index=methods});if name then frames[name]=f end;return f
end
CreateFrame=function(kind,name,parent,template)local f=frame(name);f.kind=kind;f.template=template;return f end
UIParent=frame();UISpecialFrames={};SlashCmdList={};StaticPopupDialogs={};StaticPopup_Show=function()end
IsShiftKeyDown=function()return false end
Talented.base=frame();Talented.base.bglyphs=frame();Talented.base.bglyphs:SetText("Glyphs");Talented.uielements={Talented.base.bglyphs}
dofile('Talented/ValaniorRunes.lua')
local R=Talented.Runes
assert(R.Connect())
local counts={[1]=253,[2]=271,[3]=315,[4]=258,[5]=253,[6]=272,[7]=264,[8]=295,[9]=257,[11]=328}
for id,count in pairs(counts)do assert(#R.New(ValaniorDatabase,id,GetSpellInfo,GetSpellDescription,function()end).entries==count,'catalogue class '..id)end
dofile('Talented/ValaniorRunesUI.lua')
local base=Talented:CreateBaseFrame()
assert(base.runesButton==base.bglyphs and base.bglyphs.text=="Runes" and base.runesButton.scripts.OnClick and #Talented.uielements==1,"Replace original Glyphs button, not add a duplicate")
base.runesButton.scripts.OnClick()
assert(frames.TalentedRunesFrame:IsShown() and sent[1][2]=='AskInitialize')
assert(frames.TalentedRunesFrame.strata=='DIALOG' and frames.TalentedRunesFrame:GetFrameLevel()>base:GetFrameLevel()+5,'Runes must appear above the Talented frame and its controls')
base:SetFrameLevel(50);frames.TalentedRunesFrame.scripts.OnUpdate(frames.TalentedRunesFrame,0.1);assert(frames.TalentedRunesFrame:GetFrameLevel()>base:GetFrameLevel()+5,'Runes remains above Talented when base level changes')
assert(not R.state.ready)
local row=R.state.entries[1];local id=row.ranks[1]
RunesAIO.ON_PLAYER_LOGIN(nil,{id},{},{'7;Default;1'},{},{})
assert(R.state.ready and R.state.owned[row.group]==id)
assert(R.state:Toggle(row.group));assert(sent[#sent][2]=='ActivateRune')
RunesAIO.ON_REFRESH_SLOT_RUNE(nil,{'1;'..id..';4;'..row.slotType})
assert(R.state:Equipped(row.group))
assert(R.state:Toggle(row.group));assert(sent[#sent][2]=='RemoveRuneFromSlot')
R.SetSuppress(true);ExtraButtonAlert.show(ExtraButtonAlert);assert(ExtraButtonAlert.hidden)
print('Ten live-catalogue counts, event hooks, UI entry and actions passed')
local f=frames.TalentedRunesFrame
assert(f.solidBackground and f.solidBackground.texture=='Interface\\Buttons\\WHITE8X8' and f.solidBackground.vertex[4]==1,'Rune background must be opaque')
assert(f.progress.text:find('Collected: 1 / 271',1,true))
f.filterButtons.Collected.scripts.OnClick()
assert(f.rows[1]:IsShown() and not f.rows[2]:IsShown())
f.filterButtons.Missing.scripts.OnClick()
assert(f.rows[1]:IsShown() and f.rows[1].row.group~=row.group)
f.filterButtons.All.scripts.OnClick()
f.search:SetText('effect '..id);f.search.scripts.OnEnterPressed(f.search)
assert(f.rows[1]:IsShown() and f.rows[1].row.group==row.group)
f.suppress:SetChecked(false);f.suppress.scripts.OnClick(f.suppress);assert(not Talented.db.profile.suppressRuneAlert)
f.suppress:SetChecked(true);f.suppress.scripts.OnClick(f.suppress);assert(Talented.db.profile.suppressRuneAlert)
print('Collection count, filtering, effect search and checkbox behavior passed')

-- Independent template rune plans, including uncollected runes and different classes.
f.search:SetText('');f.search.scripts.OnEnterPressed(f.search)
local template={class='PALADIN',name='My Plan'}
Talented.Valanior={Classes={PALADIN={id=2},MAGE={id=8}}}
Talented.template=template
local before=#sent
local plan=assert(R.TemplateState(template))
local row2=plan.entries[1]
assert(plan:Toggle(row2.group))
assert(#sent==before and plan:Equipped(row2.group) and #template.valaniorRunes==1)
local other={class='PALADIN',name='Other plan'}
assert(not R.TemplateState(other):Equipped(row2.group))
local mage=assert(R.TemplateState({class='MAGE',name='Mage plan'}))
assert(#mage.entries==295)
assert(R.TemplateState(template):Equipped(row2.group))
assert(plan:RemoveSlot(template.valaniorRunes[1]) and #template.valaniorRunes==0)
assert(#sent==before,'Template actions must not send any native rune messages')
-- Exercise the real rune panel switch, click and slot removal.
f.scripts.OnUpdate(f,0.1)
assert(f.progress.text:find('My Plan',1,true))
f.rows[1].scripts.OnClick(f.rows[1])
assert(#template.valaniorRunes==1 and #sent==before)
assert(not f.loadout.enabled and not f.createLoadout.enabled)
Talented.template=other;f.scripts.OnUpdate(f,0.1)
assert(#(other.valaniorRunes or {})==0 and f.progress.text:find('Other plan',1,true))
Talented.template={class='PALADIN',talentGroup=1};f.scripts.OnUpdate(f,0.1)
assert(f.progress.text:find('Collected:',1,true) and #sent==before)
print('Template rune routes and live mode isolation passed')


-- Full rune cap and selected ranks are local, never invoke native AIO.
local bulk={class='PALADIN',name='Cap'}
local bstate=R.TemplateState(bulk)
for kind=1,2 do
 local limit=kind==1 and 14 or 2
 local groups={}
 for _,r in ipairs(bstate.entries) do if r.slotType==kind then groups[#groups+1]=r end end
 for i=1,limit do assert(bstate:Toggle(groups[i].group)) end
 assert(bstate:SlotCount(kind)==limit)
 assert(not bstate:Toggle(groups[limit+1].group))
 local selected=groups[1]
 if #selected.ranks>1 then
  local old=bstate:Equipped(selected.group).spellId
  assert(bstate:CycleRank(selected.group) and bstate:Equipped(selected.group).spellId~=old)
 end
end
assert(#bulk.valaniorRunes==16 and #sent==before)
print('Template slot limits and rank selection passed')

-- Speedster's known icon must appear in an equipped utility slot with no
-- UIPanelButtonTemplate red normal texture covering the separate icon.
local speedster=100190
RunesAIO.ON_PLAYER_LOGIN(nil,{speedster},{},{'7;Default;1'},{'1;'..speedster..';4;2'})
assert(f.slots[15].spell==speedster)
assert(f.slots[15].icon.texture=='icon')
assert(not f.slots[15].template,'Equipped icons must not share the normal red button art')
assert(f.slots[15].icon:IsShown() and not f.slots[16].icon:IsShown())
print('Equipped Speedster icon and empty utility slot rendering passed')

-- Virtual list: wheel/slider move a bounded 12-row pool without recomputing the catalogue.
assert(f.scrollbar and #f.rows==12 and not f.prev and not f.next,'Replace pages with a virtual scroll list')
local first=f.rows[1]
assert(first.row==R.state.entries[1])
local calls=0
local origList=R.state.List
R.state.List=function(self,...)calls=calls+1;return origList(self,...)end
f.scripts.OnMouseWheel(f,-1)
assert(f.rows[1]==first and f.rows[1].row==R.state.entries[4])
assert(f.scrollbar.value==3 and calls==0)
f.scrollbar:SetValue(150)
assert(f.rows[1].row==R.state.entries[151] and calls==0)
f.scrollbar:SetValue(#R.state.entries-12)
assert(f.rows[12].row==R.state.entries[#R.state.entries] and calls==0)
assert(f.rangeLabel.text:find('271',1,true))
f.filterButtons.Collected.scripts.OnClick()
assert(f.scrollbar.value==0 and f.rows[1].row.group==ValaniorDatabase.Runes[speedster].groupId and not f.rows[2]:IsShown())
f.filterButtons.All.scripts.OnClick()
assert(f.rows[1].row==R.state.entries[1])
f.scripts.OnMouseWheel(f,-1)
f.search:SetText('effect '..speedster);f.search.scripts.OnTextChanged();f.search.scripts.OnEnterPressed(f.search)
assert(f.scrollbar.value==0 and f.rows[1].row.group==ValaniorDatabase.Runes[speedster].groupId)
print('Virtual 12-row scroll, wheel/bar, caching, end clamp and filter reset passed')

-- Character snapshots must never merge across realm, class, name or character GUID.
Talented.db.global={}
local guid,name,classID,realm='0xPAL','Paladin',2,'Valanior'
UnitGUID=function()return guid end
UnitName=function()return name end
GetRealmName=function()return realm end
UnitClass=function()return name,classID==8 and 'MAGE' or 'PALADIN',classID end
local current=assert(R.Identity())
assert(R.CacheSnapshot(current,{[ValaniorDatabase.Runes[speedster].groupId]=speedster},{}))
local mageA={key='0xMAGE1',name='Mage A',classId=8,realm='Valanior'}
local mageB={key='0xMAGE2',name='Mage B',classId=8,realm='Valanior'}
local otherRealm={key='0xMAGE1',name='Mage A',classId=8,realm='Other'}
assert(R.CacheSnapshot(mageA,{[ValaniorDatabase.Runes[speedster].groupId]=speedster},{}))
assert(R.CacheSnapshot(otherRealm,{},{}))
local opts=R.CollectionOptions(8)
assert(#opts==1 and opts[1].name=='Mage A')
local magePlan={class='MAGE',name='Mage Plan'}
local mstate=R.TemplateState(magePlan,'0xMAGE1')
assert(mstate.collectionReady and #mstate:List('Collected')==1)
assert(mstate.owned[ValaniorDatabase.Runes[speedster].groupId]==speedster)
local unknown=R.TemplateState(magePlan,'0xMAGE2')
assert(not unknown.collectionReady and #unknown:List('Missing')==0)
assert(R.CacheSnapshot(mageB,{},{}))
local zero=R.TemplateState(magePlan,'0xMAGE2')
assert(zero.collectionReady and #zero:List('Collected')==0 and #zero:List('Missing')==#zero.entries)
assert(not R.CacheSnapshot(mageA,nil,{}))
assert(R.TemplateState(magePlan,'0xMAGE1').owned[ValaniorDatabase.Runes[speedster].groupId]==speedster)
local prior=R.state.owned[ValaniorDatabase.Runes[speedster].groupId]
assert(not R.state:Snapshot(nil,{},{},{}) and R.state.owned[ValaniorDatabase.Runes[speedster].groupId]==prior)
-- Default known collection, independent planned status and cross-character selector.
Talented.template=magePlan;f.search:SetText('');f.search.scripts.OnEnterPressed(f.search)
assert(f.loadout.enabled and f.filterButtons.Collected.enabled)
assert(f.progress.text:find('Mage Plan',1,true))
local menu
EasyMenu=function(entries)menu=entries end
f.loadout.scripts.OnClick(f.loadout)
assert(menu and #menu==3)
menu[3].func()
assert(f.state.collection.name=='Mage B' and f.state.collectionReady)
f.filterButtons.Collected.scripts.OnClick();assert(not f.rows[1]:IsShown())
f.loadout.scripts.OnClick(f.loadout);menu[2].func()
assert(f.state.collection.name=='Mage A' and f.rows[1]:IsShown())

f.filterButtons.Collected.scripts.OnClick()
assert(f.rows[1].row.group==ValaniorDatabase.Runes[speedster].groupId)
local beforePlan=#sent;f.rows[1].scripts.OnClick(f.rows[1])
assert(#magePlan.valaniorRunes==1 and #sent==beforePlan)
Talented.Valanior.Classes.WARRIOR={id=1}
Talented.template={class='WARRIOR',name='Unscanned warrior'};f.scripts.OnUpdate(f,0.1)
f.filterButtons.Collected.scripts.OnClick()
assert(f.collectionNote.text:find('Log into',1,true) and #sent==beforePlan)
assert(f.collectionNote.point[1]=='CENTER' and f.collectionNote.point[2]==f and f.collectionNote.point[3]=='TOPLEFT' and f.collectionNote.point[4]==491.5 and f.collectionNote.point[5]==-283 and f.collectionNote.justify=='CENTER','Unscanned notice must be centered in the rune list')
f.filterButtons.Missing.scripts.OnClick()
assert(f.collectionNote.text:find('Log into',1,true) and not f.rows[1]:IsShown())
f.filterButtons.All.scripts.OnClick()
assert(f.collectionNote.text=='' and f.rows[1]:IsShown(),'Do not overlay the populated list')
f.filterButtons.Collected.scripts.OnClick()
RunesAIO.ON_NEW_RUNE(nil,100191)
local paladinSnapshot=assert(R.CollectionFor(2,'0xPAL'))
assert(paladinSnapshot.owned[ValaniorDatabase.Runes[speedster].groupId]==100191)
assert(#sent==beforePlan)
print('Realm/character-isolated rune snapshots, zero/unknown, plan isolation, selector, acquisition updates and unscanned notice passed')
