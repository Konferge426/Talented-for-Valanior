Talented={db={profile={}},defaults={profile={}},options={args={options={args={}}}}}
local r=assert(loadfile('Talented/ValaniorRunes.lua'),'Rune module missing');r()
local R=assert(Talented.Runes)
local db={Runes={[11]={groupId=1,allowableClass=2,quality=1,slotType=1,keywords='heal test'},[12]={groupId=1,allowableClass=2,quality=2,slotType=1},[21]={groupId=2,allowableClass=-1,quality=1,slotType=2},[31]={groupId=3,allowableClass=1,quality=1,slotType=1},[41]={groupId=300203,allowableClass=-1,quality=1,slotType=1}},RunesByGroup={[1]={11,12},[2]={21},[3]={31},[300203]={41}}}
local calls={}
local function send(...) calls[#calls+1]={...} end
local s=R.New(db,2,function(id)return 'spell '..id,nil,'icon' end,function(id)return id==21 and 'fast movement' or 'healing' end,send)
assert(#s:List('All')==2 and #s:List('Missing')==0 and s.ready==false,'not initialized')
assert(not s:Toggle(1) and #calls==0)
s:Snapshot({11},{2},{'7;Default;1','8;Tank;0'},{'1;11;4;1'})
assert(s.ready and s.owned[1]==11 and s.banished[2] and s.slots[1].spellId==11)
assert(#s:List('Collected')==1 and #s:List('Missing')==1 and #s:List('Equipped')==1)
assert(s:List('All','fast movement')[1].group==2)
assert(s:List('All','heal','Combat')[1].group==1)
s:NewRune(12);assert(s.owned[1]==12)
assert(s:Toggle(1) and calls[#calls][1]=='RemoveRuneFromSlot' and calls[#calls][2]==11)
s:SetSlots({});assert(s:Toggle(1) and calls[#calls][1]=='ActivateRune' and calls[#calls][2]==0 and calls[#calls][3]==12)
assert(not s:Toggle(2));assert(s:ActivateLoadout(8) and calls[#calls][1]=='ActivateLoadout')
assert(not s:ActivateLoadout(99));assert(not s:AddLoadout('  '));assert(s:AddLoadout('Dungeon') and calls[#calls][1]=='AddLoadout')
s:Snapshot({},{},{},{})
assert(s.ready and #s:List('Missing')==2 and #s:List('Collected')==0)
s:Snapshot(nil,{},{},{})
assert(s.ready and #s:List('Missing')==2,'invalid response preserves last complete snapshot')
local alert={hidden=0,Hide=function(self)self.hidden=self.hidden+1 end,HookScript=function(self,_,fn)self.onshow=fn end}
R.HookAlert(alert);alert.onshow(alert);assert(alert.hidden==0)
Talented.db.profile.suppressRuneAlert=true;alert.onshow(alert);assert(alert.hidden==1)
Talented.db.profile.suppressRuneAlert=false;alert.onshow(alert);assert(alert.hidden==1)
print('Rune core tests passed')
