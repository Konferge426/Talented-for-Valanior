-- Valanior rune catalogue and observed server state. No saved collection guesses.
local T=Talented
local R={}
T.Runes=R
local omitted={[300203]=true,[300204]=true,[300205]=true}
local function classAllowed(mask,id)
    return mask==-1 or (type(mask)=='number' and math.floor(mask/2^(id-1))%2==1)
end
local function fields(s)
    local out={}; if type(s)=='string' then for f in s:gmatch('[^;]+') do out[#out+1]=f end end
    return out
end
local function lower(s) return string.lower(tostring(s or '')) end
local function trim(s) return (s:gsub('^%s+',''):gsub('%s+$','')) end
function R.New(db,classId,spellInfo,description,send)
    local S={db=db,classId=classId,entries={},byGroup={},owned={},banished={},slots={},loadouts={},ready=false,send=send,describe=description}
    for group,ids in pairs(db.RunesByGroup or {}) do
        local first=db.Runes[ids[1]]
        if first and not omitted[group] and classAllowed(first.allowableClass,classId) then
            local ranks={}; for _,id in ipairs(ids) do if db.Runes[id] then ranks[#ranks+1]=id end end
            table.sort(ranks,function(a,b) return db.Runes[a].quality<db.Runes[b].quality end)
            local name,_,icon=spellInfo(ranks[1])
            local row={group=group,ranks=ranks,name=name or (first.keywords or 'Rune '..group):match('^[^,]+'),icon=icon,slotType=first.slotType,keywords=first.keywords or ''}
            S.byGroup[group]=row;S.entries[#S.entries+1]=row
        end
    end
    table.sort(S.entries,function(a,b) if a.name==b.name then return a.group<b.group end return a.name<b.name end)
    function S:SetSlots(raw)
        local result={}
        if type(raw)~='table' then return false end
        for _,v in ipairs(raw) do
            local f=fields(v);local id=tonumber(f[2]);local slotType=tonumber(f[4])
            if id and id>0 and (slotType==1 or slotType==2) then
                result[#result+1]={id=tonumber(f[1]),spellId=id,slotType=slotType,quality=tonumber(f[3])}
            end
        end
        self.slots=result;return true
    end
    function S:SetLoadouts(raw)
        if type(raw)~='table' then return false end
        local result={}
        for _,v in ipairs(raw) do
            local f=fields(v);local id=tonumber(f[1]);if id and f[2] then result[#result+1]={id=id,title=f[2],active=f[3]=='1'} end
        end
        self.loadouts=result;return true
    end
    function S:NewRune(spell)
        spell=tonumber(spell);local data=spell and self.db.Runes[spell];if not data then return false end
        local group=data.groupId
        self.banished[group]=nil;self.owned[group]=spell;return true
    end
    function S:Snapshot(known,banished,loadouts,slots)
        if type(known)~='table' or type(banished)~='table' or type(loadouts)~='table' or type(slots)~='table' then return false end
        for _,spell in pairs(known) do if not self.db.Runes[tonumber(spell)] then return false end end
        self.owned={};self.banished={};self.slots={};self.loadouts={};self.ready=false
        for _,spell in ipairs(known) do self:NewRune(spell) end
        for _,group in ipairs(banished) do group=tonumber(group);if group and not self.owned[group] then self.banished[group]=true end end
        self:SetSlots(slots);self:SetLoadouts(loadouts);self.ready=true;return true
    end
    function S:Equipped(group)
        for _,slot in ipairs(self.slots) do local d=self.db.Runes[slot.spellId];if d and d.groupId==group then return slot end end
    end
    function S:SlotCount(slotType)
        local n=0;for _,slot in ipairs(self.slots) do if slot.slotType==slotType then n=n+1 end end;return n
    end
    function S:List(status,query,slotFilter)
        local rows={};query=lower(trim(tostring(query or '')))
        for _,row in ipairs(self.entries) do
            local owned=self.owned[row.group];local equipped=self:Equipped(row.group)
            local collectionReady=self.ready
            if self.isTemplate then collectionReady=self.collectionReady end
            local ok=status=='All' or not status or (status=='Collected' and collectionReady and owned) or (status=='Missing' and collectionReady and not owned) or (status=='Equipped' and equipped)
            ok=ok and (not slotFilter or slotFilter=='All types' or (slotFilter=='Combat' and row.slotType==1) or (slotFilter=='Utility' and row.slotType==2))
            if ok then
                local matches=query=='' or lower(row.name..' '..row.keywords):find(query,1,true)
                if not matches and self.describe then
                    if not row.searchText then
                        local parts={};for _,id in ipairs(row.ranks) do local success,txt=pcall(self.describe,id); if success and type(txt)=='string' then parts[#parts+1]=txt end end
                        row.searchText=lower(table.concat(parts,' '))
                    end
                    matches=row.searchText:find(query,1,true)
                end
                if matches then rows[#rows+1]=row end
            end
        end
        return rows
    end
    function S:Toggle(group)
        if not self.ready then return nil,'Collection not loaded' end
        local row=self.byGroup[group];if not row then return nil,'Rune unavailable' end
        local equipped=self:Equipped(group)
        if equipped then self.send('RemoveRuneFromSlot',equipped.spellId);return true end
        local owned=self.owned[group]
        if not owned then return nil,self.banished[group] and 'Unbanish in the original rune window' or 'Rune not collected' end
        if self:SlotCount(row.slotType)>=(row.slotType==1 and 14 or 2) then return nil,'No empty slot of this type' end
        self.send('ActivateRune',0,owned);return true
    end
    function S:RemoveSlot(spell)
        if not self.ready then return false end
        for _,slot in ipairs(self.slots) do if slot.spellId==spell then self.send('RemoveRuneFromSlot',spell);return true end end
        return false
    end
    function S:ActivateLoadout(id)
        if not self.ready then return false end
        for _,r in ipairs(self.loadouts) do if r.id==id then self.send('ActivateLoadout',id);return true end end
        return false
    end
    function S:AddLoadout(name)
        if not self.ready or type(name)~='string' then return false end
        name=trim(name);if name=='' or #name>40 or name:find(';',1,true) then return false end
        self.send('AddLoadout',name);return true
    end
    return S
end


-- Account-local, realm-scoped snapshots keyed by the character GUID.
-- No inference from an empty or missing response.
local function nonempty(s) return type(s)=='string' and s~='' end
function R.Identity()
    if not (UnitGUID and UnitName and UnitClass and GetRealmName) then return end
    local key=UnitGUID('player');local name=UnitName('player');local realm=GetRealmName()
    local _,token,classId=UnitClass('player')
    classId=classId or (T.Valanior and T.Valanior.Classes[token] and T.Valanior.Classes[token].id)
    if nonempty(key) and nonempty(name) and nonempty(realm) and type(classId)=='number' then
        return {key=key,name=name,realm=realm,classId=classId}
    end
end
local function cacheFor(realm,create)
    if not (nonempty(realm) and T.db and T.db.global) then return end
    local g=T.db.global
    if not g.runeCollections and create then g.runeCollections={} end
    local all=g.runeCollections
    if type(all)~='table' then return end
    if not all[realm] and create then all[realm]={} end
    return all[realm]
end
function R.CacheSnapshot(identity,owned,banished)
    if type(identity)~='table' or not nonempty(identity.key) or not nonempty(identity.name) or not nonempty(identity.realm) or type(identity.classId)~='number' or type(owned)~='table' or type(banished)~='table' then return false end
    local db=cacheFor(identity.realm,true);if not db then return false end
    local known,blocked={},{}
    for group,spell in pairs(owned) do known[group]=spell end
    for group,v in pairs(banished) do if v then blocked[group]=true end end
    db[identity.key]={key=identity.key,name=identity.name,realm=identity.realm,classId=identity.classId,owned=known,banished=blocked,scanned=(time and time()) or (os and os.time and os.time()) or 1,ready=true}
    return true
end
function R.CollectionOptions(classId)
    local realm=GetRealmName and GetRealmName()
    local db=cacheFor(realm,false) or {}
    local identity=R.Identity()
    local options={}
    for key,row in pairs(db) do
        if type(row)=='table' and row.realm==realm and row.classId==classId and row.ready==true and row.key==key and type(row.owned)=='table' then options[#options+1]=row end
    end
    if identity and identity.classId==classId and not db[identity.key] then options[#options+1]=identity end
    table.sort(options,function(a,b)
        if identity then
            if a.key==identity.key and b.key~=identity.key then return true end
            if b.key==identity.key and a.key~=identity.key then return false end
        end
        if a.name==b.name then return a.key<b.key end
        return a.name<b.name
    end)
    return options
end
function R.CollectionFor(classId,key)
    local options=R.CollectionOptions(classId)
    if key then for _,row in ipairs(options) do if row.key==key then return row end end;return nil end
    return options[1]
end

-- A saved template is a separate, local rune plan, never a character loadout.
function R.CurrentTemplate()
    local t=T.template
    if t and not t.talentGroup and not t.pet and not t.inspect and T.Valanior and T.Valanior.Classes[t.class] then return t end
end
local plans=setmetatable({}, {__mode='k'})
function R.TemplateState(template,collectionKey)
    if not template or not ValaniorDatabase or not T.Valanior then return end
    local c=T.Valanior.Classes[template.class];if not c then return end
    local s=plans[template]
    if not s then
        s=R.New(ValaniorDatabase,c.id,GetSpellInfo,GetSpellDescription,function() error('Template cannot send rune commands') end)
        s.ready=true;s.isTemplate=true;s.template=template
        function s:Sync()
            self.slots={}
            local seen={}
            for _,spell in ipairs(template.valaniorRunes or {}) do
                local d=self.db.Runes[spell];local row=d and self.byGroup[d.groupId]
                if row and not seen[row.group] and self:SlotCount(row.slotType)<(row.slotType==1 and 14 or 2) then
                    self.slots[#self.slots+1]={spellId=spell,slotType=row.slotType};seen[row.group]=true
                end
            end
        end
        function s:Save()
            template.valaniorRunes={}
            for _,slot in ipairs(self.slots) do template.valaniorRunes[#template.valaniorRunes+1]=slot.spellId end
        end
        function s:Toggle(group)
            self:Sync()
            local row=self.byGroup[group];if not row then return nil,'Rune unavailable' end
            local old=self:Equipped(group)
            if old then return self:RemoveSlot(old.spellId) end
            if self:SlotCount(row.slotType)>=(row.slotType==1 and 14 or 2) then return nil,'No empty slot of this type' end
            self.slots[#self.slots+1]={spellId=row.ranks[#row.ranks],slotType=row.slotType};self:Save();return true
        end
        function s:RemoveSlot(spell)
            self:Sync();for i,slot in ipairs(self.slots) do if slot.spellId==spell then table.remove(self.slots,i);self:Save();return true end end
        end
        function s:CycleRank(group)
            self:Sync()
            local row=self.byGroup[group];local slot=row and self:Equipped(group)
            if not slot then return nil,'Add rune to plan first' end
            for i,id in ipairs(row.ranks) do if id==slot.spellId then slot.spellId=row.ranks[i%#row.ranks+1];self:Save();return true end end
        end
        plans[template]=s
    end
    s:Sync()
    local collection=R.CollectionFor(c.id,collectionKey)
    s.collection=collection;s.collectionReady=collection and collection.ready==true or false
    s.owned={};s.banished={}
    if s.collectionReady then
        for group,spell in pairs(collection.owned) do if s.byGroup[group] and s.db.Runes[spell] then s.owned[group]=spell end end
        for group,v in pairs(collection.banished or {}) do if s.byGroup[group] then s.banished[group]=v end end
    end
    return s
end
function R.HookAlert(alert)
    if not alert or R.alert==alert then return end
    R.alert=alert
    alert:HookScript('OnShow',function(frame)
        if T.db and T.db.profile.suppressRuneAlert then frame:Hide() end
    end)
    if T.db and T.db.profile.suppressRuneAlert then alert:Hide() end
end
T.defaults.profile.suppressRuneAlert=false
T.options.args.options.args.suppressRuneAlert={type='toggle',name='Suppress new rune alerts',desc='Hide the new rune and rune upgrade glow popup. Rune selection prompts still appear.',order=50}
function R.SetSuppress(value)
    if T.db then T.db.profile.suppressRuneAlert=not not value;if value and R.alert then R.alert:Hide() end end
end
local function notify() if R.RefreshUI then R.RefreshUI() end end
local function nativeSend(action,...)
    -- Same calls as native Rune Collection. Server decides whether action succeeds.
    if AIO and AIO.Handle then AIO.Handle('RunesAIO',action,...) end
end
function R.Connect()
    if ExtraButtonAlert then R.HookAlert(ExtraButtonAlert) end
    if not (ValaniorDatabase and ValaniorDatabase.Runes and ValaniorDatabase.RunesByGroup and RunesAIO and hooksecurefunc) then return false end
    local _,token,classId=UnitClass('player')
    classId=classId or (T.Valanior and T.Valanior.Classes[token] and T.Valanior.Classes[token].id)
    if type(classId)~='number' then return false end
    if not R.state then R.state=R.New(ValaniorDatabase,classId,GetSpellInfo,GetSpellDescription,nativeSend) end
    if R.hooked==RunesAIO then return true end
    for _,key in ipairs({'ON_PLAYER_LOGIN','ON_NEW_RUNE','ON_REFRESH_SLOT_RUNE','ON_REFRESH_LOADOUT'}) do if type(RunesAIO[key])~='function' then return false end end
    hooksecurefunc(RunesAIO,'ON_PLAYER_LOGIN',function(_,known,banished,loadouts,slots)
        if R.state:Snapshot(known,banished,loadouts,slots) then
            R.CacheSnapshot(R.Identity(),R.state.owned,R.state.banished)
        end
        R.requested=false;notify()
    end)
    hooksecurefunc(RunesAIO,'ON_NEW_RUNE',function(_,spell)
        if R.state:NewRune(spell) and R.state.ready then R.CacheSnapshot(R.Identity(),R.state.owned,R.state.banished) end
        notify()
    end)
    hooksecurefunc(RunesAIO,'ON_REFRESH_SLOT_RUNE',function(_,slots) R.state:SetSlots(slots);notify() end)
    hooksecurefunc(RunesAIO,'ON_REFRESH_LOADOUT',function(_,loadouts) R.state:SetLoadouts(loadouts);notify() end)
    R.hooked=RunesAIO;return true
end
function R.Request(force)
    if R.Connect() and (force or not R.state.ready) and (force or not R.requested) and AIO and AIO.Handle then
        R.requested=true;nativeSend('AskInitialize');return true
    end
end
if CreateFrame then
    local f=CreateFrame('Frame')
    f:RegisterEvent('ADDON_LOADED');f:RegisterEvent('PLAYER_LOGIN');f:RegisterEvent('PLAYER_ENTERING_WORLD')
    f:SetScript('OnEvent',function(_,event)
        if R.Connect() and T.db and R.Identity() and (event=='PLAYER_LOGIN' or event=='PLAYER_ENTERING_WORLD' or (IsLoggedIn and IsLoggedIn())) then
            local identity=R.Identity()
            -- A native snapshot can arrive before AceDB finishes initializing.
            -- Persist it once the session identity and DB are both available.
            if R.state.ready and R.state.classId==identity.classId then
                local record=R.CollectionFor(identity.classId,identity.key)
                if not record or not record.ready then R.CacheSnapshot(identity,R.state.owned,R.state.banished) end
            else R.Request(false) end
        end
    end)
end
