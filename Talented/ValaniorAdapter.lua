-- Bind Valanior's canonical data to Talented while leaving original pet/glyph behavior intact.
local T,V=Talented,Talented.Valanior
local original={}
for _,k in ipairs({'GetTemplateStringClass','StringToTemplate','TemplateToString','GetTemplateInfo','ValidateTemplate','ValidateTalentBranch','GetTalentState','UpdatePlayerSpecs','UpdateInspectTemplate','ToggleTalentFrame','ApplyCurrentTemplate','CopyPackedTemplate'}) do original[k]=T[k] end
local function player(class) return V.Classes[class]~=nil end
local function copyRanks(dst,src)
  dst.class,dst.valaniorSpec=src.class,src.valaniorSpec
  for i=1,4 do dst[i]={};for j,r in ipairs(src[i]) do dst[i][j]=r end end
  return dst
end
for class,c in pairs(V.Classes) do
  T.spelldata[class]={};T.tabdata[class]={}
  for i,tree in ipairs(c.trees) do T.spelldata[class][i]=tree.talents;T.tabdata[class][i]={name=tree.name,background=tree.background} end
end
function T:GetTemplateStringClass(code,nmap)
  if type(code)=='string' and code:sub(1,3)=='V1:' then return V.ClassOf(code) end
  local ok,class=pcall(original.GetTemplateStringClass,self,code,nmap)
  if ok and class and not player(class) then return class end
end
function T:StringToTemplate(code,dst,nmap)
  if type(code)=='string' and code:sub(1,3)=='V1:' then
    local src,err=V.Unpack(code); assert(src,err);local template=copyRanks(dst or {},src);return template,src.class
  end
  local class=self:GetTemplateStringClass(code,nmap);assert(class and not player(class),'Legacy Wrath player builds are not compatible with Valanior')
  return original.StringToTemplate(self,code,dst,nmap)
end
function T:TemplateToString(template,nmap)
  if player(template.class) then local code,err=V.Pack(template);assert(code,err);return code end
  return original.TemplateToString(self,template,nmap)
end
function T:GetTemplateInfo(template)
  if not player(template.class) then return original.GetTemplateInfo(self,template) end
  local src=template.code and V.Unpack(template.code) or template
  if not src or not src[4] then return ' - Invalid Valanior build' end
  local counts={};for i=1,4 do counts[i]=V.Count(src,i) end
  local label=src.valaniorSpec and V.Classes[src.class].specs[src.valaniorSpec]
  return ' - |cffffd200'..(label and label..' ' or '')..table.concat(counts,'/')..'|r'
end
function T:CopyPackedTemplate(src,dst)
  local result=original.CopyPackedTemplate(self,src,dst)
  if player(src.class) then dst.valaniorSpec=src.valaniorSpec;dst.valaniorRunes=src.valaniorRunes and {unpack(src.valaniorRunes)} or nil end
  return result
end
function T:ValidateTemplate(template,fix)
  if not player(template.class) then return original.ValidateTemplate(self,template,fix) end
  local src=template.code and V.Unpack(template.code) or template
  return src and V.Valid(src) or nil
end
function T:ValidateTalentBranch(template,tab,index,newvalue)
  if not player(template.class) then return original.ValidateTalentBranch(self,template,tab,index,newvalue) end
  local old=template[tab][index];template[tab][index]=newvalue;local ok=V.Valid(template);template[tab][index]=old;return ok
end
function T:GetTalentState(template,tab,index)
  if not player(template.class) then return original.GetTalentState(self,template,tab,index) end
  local a=V.Classes[template.class].trees[tab].talents[index]
  local ranks=template[tab];local rank=ranks[index]
  if rank==#a.ranks then return 'full' end
  if V.Count(template,tab)<(a.row-1)*5 then return 'unavailable' end
  for _,q in ipairs(a.reqs) do if ranks[q.index]<q.rank then return 'unavailable' end end
  return rank==0 and 'empty' or 'available'
end
local api={GetNumTalentTabs=GetNumTalentTabs,GetTalentTabInfo=GetTalentTabInfo,GetNumTalents=GetNumTalents,GetTalentInfo=GetTalentInfo,GetSpellInfo=GetSpellInfo}
local maps={}
local function mapkey(class,inspect,group)return class..':'..(inspect and 'inspect' or 'player')..':'..tostring(group or 1) end
function T:ValaniorCheckLive(class,inspect,group)
  if not player(class) then return nil,'Unknown class' end
  local map,err=V.LiveMap(class,api,inspect,group); maps[mapkey(class,inspect,group)]=map;return map,err
end
function T:ValaniorTalentInfo(tab,index,inspect,pet,group)
  if pet then return GetTalentInfo(tab,index,inspect,pet,group) end
  local unit=inspect and self:GetInspectUnit() or 'player';if not unit then return end
  local class=select(2,UnitClass(unit));if not player(class) then return end
  group=group or GetActiveTalentGroup(inspect,false)
  local map=maps[mapkey(class,inspect,group)];local at=map and map[tab];local j=at and at.indices[index]
  if j then return GetTalentInfo(at.tab,j,inspect,false,group) end
end
function T:ValaniorLearnIndices(class,tab,index)
  if class~=select(2,UnitClass('player')) then return nil end
  local group=GetActiveTalentGroup(nil,false);local map,err=self:ValaniorCheckLive(class,nil,group)
  if not map then self:Print('Valanior talent data mismatch: '..tostring(err));return nil end
  local a=V.Classes[class].trees[tab].talents[index]
  if a.unresolvedReq then self:Print('This talent has a missing client prerequisite; use the default talent window for it.');return nil end
  return map[tab].tab,map[tab].indices[index]
end
function T:UpdatePlayerSpecs()
  local class=select(2,UnitClass('player'));if not player(class) then return original.UpdatePlayerSpecs(self) end
  local groups=GetNumTalentGroups();if not groups or groups<1 then return end
  for group=1,groups do local map=self:ValaniorCheckLive(class,nil,group);if not map then return end end
  return original.UpdatePlayerSpecs(self)
end
function T:UpdateInspectTemplate()
  local unit=self:GetInspectUnit();if not unit then return end
  local class=select(2,UnitClass(unit));if not player(class) then return end
  for group=1,GetNumTalentGroups(true) do if not self:ValaniorCheckLive(class,true,group) then return end end
  return original.UpdateInspectTemplate(self)
end
T.INSPECT_TALENT_READY=T.UpdateInspectTemplate
function T:ToggleTalentFrame()
  local class=select(2,UnitClass('player'));local group=GetActiveTalentGroup(nil,false)
  if player(class) then local map,err=self:ValaniorCheckLive(class,nil,group);if not map then
    self:Print('Valanior talent data not ready or changed: '..tostring(err)..'. Opening standard talent window.')
    if self.hooks and self.hooks.ToggleTalentFrame then return self.hooks.ToggleTalentFrame() end;return
  end end
  return original.ToggleTalentFrame(self)
end
-- Stage against the actual preview API. Commit only after every selected rank is verified.
function T:ApplyCurrentTemplate()
  local t=self.template;if not t or not player(t.class) then return original.ApplyCurrentTemplate(self) end
  local function stop(reason) self:Print('Valanior: '..reason);self.mode='view';self:EnableUI(true);self:UpdateView() end
  if t.class~=select(2,UnitClass('player')) then return stop('Template is for another class.') end
  local ok,why=V.Valid(t);if not ok then return stop(why) end
  local group=GetActiveTalentGroup(nil,false);local map,err=self:ValaniorCheckLive(t.class,nil,group);if not map then return stop(err) end
  local c=V.Classes[t.class];local need=0
  for tab,tree in ipairs(c.trees) do for index,a in ipairs(tree.talents) do
    local lt,li=map[tab].tab,map[tab].indices[index];local rank=select(5,GetTalentInfo(lt,li,nil,false,group));local target=t[tab][index]
    if type(rank)~='number' then return stop('Live ranks unavailable.') end
    if target<rank then return stop('Reset existing talents before applying a different build.') end
    if target>rank and a.unresolvedReq then return stop('Unresolved client prerequisite for '..a.name..'; use the default window for this talent.') end
    need=need+target-rank
  end end
  if need==0 then return stop('Nothing to apply.') end
  if need>(GetUnspentTalentPoints(nil,false,group) or 0) then return stop('Not enough unspent talent points.') end
  if not (ResetGroupPreviewTalentPoints and AddPreviewTalentPoints and LearnPreviewTalents) then return stop('Talent preview not available; learn manually.') end
  local previous=GetCVar('previewTalents');local committed=false
  local success,message=pcall(function()
    SetCVar('previewTalents','1');ResetGroupPreviewTalentPoints(false,group)
    for _=1,62 do
      local missing,progress=false,false
      for tab,tree in ipairs(c.trees) do for index in ipairs(tree.talents) do
        local lt,li=map[tab].tab,map[tab].indices[index];local rank=select(9,GetTalentInfo(lt,li,nil,false,group));local target=t[tab][index]
        assert(type(rank)=='number' and rank<=target,'Preview ranks unavailable or different')
        if rank<target then
          AddPreviewTalentPoints(lt,li,target-rank,false,group)
          local after=select(9,GetTalentInfo(lt,li,nil,false,group));assert(type(after)=='number' and after<=target,'Preview rank mismatch')
          if after<target then missing=true end;if after>rank then progress=true end
        end
      end end
      if not missing then
        for tab,tree in ipairs(c.trees) do for index in ipairs(tree.talents) do assert(select(9,GetTalentInfo(map[tab].tab,map[tab].indices[index],nil,false,group))==t[tab][index],'Preview did not match template') end end
        self:EnableUI(false);LearnPreviewTalents(false);committed=true;return
      end
      assert(progress,'Cannot stage all requested talents')
    end
    error('Preview exceeded point limit')
  end)
  if not committed then pcall(ResetGroupPreviewTalentPoints,false,group) end
  pcall(SetCVar,'previewTalents',previous)
  if not success or not committed then return stop('No talent template committed: '..tostring(message or 'preview failed')) end
end
-- Do not interpret other servers' player codes as Valanior builds.
T.importers={['calculator%?']=function(self,url,dst) local src,err=V.Import(url);if not src then self:Print(err);return end;return copyRanks(dst,src) end}
T.exporters={Valanior=function(self,template)
  if not player(template.class) then self:Print('Valanior website export supports player talents only.');return end
  local src=template.code and V.Unpack(template.code) or template;local link,err=V.Export(src);if not link then self:Print(err);return end;return link
end}

-- Native Wrath spellbook action pickup from an actually learned Valanior talent.
-- These 15 rank IDs teach other spell IDs (Spell.dbc effect 36, Patch-8.MPQ).
-- Passive taught spells are still excluded by the live spellbook API.
local taughtSpells={
 [37116]={16952},[37117]={16954},[49146]={51983,51969},[49189]={52284},
 [50149]={52285},[50150]={52286},[51267]={51986,51970},
 [61154]={50096},[61155]={50108},[61156]={50109},[61157]={50110},[61158]={50111},
 [64353]={44440,64350},[64357]={44441,64349},[84350]={84386},
}
function T:PickupTalentSpell(view,tab,index)
  if not view or view.pet or not view.template or view.template.pet or view.template.inspect then return end
  if not (GetNumSpellTabs and GetSpellTabInfo and GetSpellLink and IsPassiveSpell and PickupSpell) then return end
  if (InCombatLockdown and InCombatLockdown()) or (GetCursorInfo and GetCursorInfo()) then return end
  local _,class=UnitClass('player')
  local group=GetActiveTalentGroup(nil,false)
  if view.class~=class or view.template.class~=class or view.template.talentGroup~=group then return end
  if self.GetInspectUnit and self:GetInspectUnit() and view.name=='inspect' then return end
  local c=V.Classes[class]
  local tree=c and c.trees[tab];local talent=tree and tree.talents[index]
  if not talent or not self:ValaniorCheckLive(class,nil,group) then return end
  local rank=select(5,self:ValaniorTalentInfo(tab,index,nil,false,group))
  if type(rank)~='number' or rank<1 or rank>#talent.ranks then return end
  local id=talent.ranks[rank];local targets={[id]=true}
  for _,spell in ipairs(taughtSpells[id] or {}) do targets[spell]=true end
  local direct,granted,grantedID
  local book=BOOKTYPE_SPELL or 'spell'
  for line=1,GetNumSpellTabs() do
    local _,_,offset,num=GetSpellTabInfo(line)
    if type(offset)=='number' and type(num)=='number' then
      for slot=offset+1,offset+num do
        local link=GetSpellLink(slot,book)
        local spell=type(link)=='string' and tonumber(link:match('spell:(%d+)'))
        if spell and targets[spell] and not IsPassiveSpell(slot,book) then
          if spell==id then direct=slot
          elseif not granted then granted,grantedID=slot,spell
          elseif grantedID~=spell then grantedID=false end
        end
      end
    end
  end
  -- Prefer the exact rank. If a talent teaches multiple different usable
  -- abilities, leave selection to the spellbook rather than guessing.
  local slot=direct or (grantedID and granted)
  if not slot then return end
  PickupSpell(slot,book)
  return true
end

-- Official Valanior calculator specialization spell IDs, verified against local Spell.dbc.
local specOverview={
 [1]={id=1,name="Arms",icon="ability_warrior_savageblow",spells={{id=200000,name="Mastery: Deep Wounds",icon="ability_backstab"},{id=80002,name="Colossus Smash",icon="ability_warrior_colossussmash"},{id=12328,name="Sweeping Strikes",icon="ability_rogue_slicedice"},{id=47486,name="Mortal Strike",icon="ability_warrior_savageblow"},{id=7384,name="Overpower",icon="ability_meleedamage"}}},
 [2]={id=2,name="Fury",icon="ability_warrior_innerrage",spells={{id=200003,name="Mastery: Unshackled Fury",icon="ability_warrior_endlessrage"},{id=84506,name="Berserker's Way",icon="inv_helm_plate_vrykulwarrior_b_01"},{id=1719,name="Recklessness",icon="ability_criticalstrike"},{id=23881,name="Bloodthirst",icon="spell_nature_bloodlust"},{id=80000,name="Rampage",icon="ability_warrior_rampage"}}},
 [3]={id=3,name="Protection",icon="ability_warrior_defensivestance",spells={{id=200005,name="Mastery: Critical Block",icon="ability_warrior_criticalblock"},{id=871,name="Shield Wall",icon="ability_warrior_shieldwall"},{id=57823,name="Revenge",icon="ability_warrior_revenge"},{id=47498,name="Devastate",icon="inv_sword_11"},{id=46968,name="Shockwave",icon="ability_warrior_shockwave"}}},
 [4]={id=4,name="Arcane",icon="spell_holy_magicalsentry",spells={{id=300111,name="Mastery: Savant",icon="spell_arcane_manatap"},{id=12042,name="Arcane Power",icon="spell_nature_lightning"},{id=80033,name="Missile Barrage",icon="ability_mage_missilebarrage"},{id=81523,name="Prismatic Barrier",icon="spell_shadow_detectlesserinvisibility"},{id=44781,name="Arcane Barrage",icon="ability_mage_arcanebarrage"}}},
 [5]={id=5,name="Fire",icon="spell_fire_flamebolt",spells={{id=300109,name="Mastery: Ignite",icon="spell_fire_incinerate"},{id=11129,name="Combustion",icon="spell_fire_sealoffire"},{id=42891,name="Pyroblast",icon="spell_fire_fireball02"},{id=81526,name="Blazing Barrier",icon="ability_warlock_moltencore"},{id=44448,name="Hot Streak",icon="ability_mage_hotstreak"}}},
 [6]={id=6,name="Frost",icon="spell_frost_frostbolt02",spells={{id=300105,name="Mastery: Icicles",icon="spell_frost_iceshard"},{id=12472,name="Icy Veins",icon="spell_frost_coldhearted"},{id=43039,name="Ice Barrier",icon="spell_ice_lament"},{id=81533,name="Flurry",icon="ability_warlock_burningembersblue"},{id=44549,name="Brain Freeze",icon="ability_mage_brainfreeze"}}},
 [7]={id=7,name="Blood",icon="spell_deathknight_bloodpresence",spells={{id=590001,name="Mastery: Blood Shield",icon="spell_deathknight_deathstrike"},{id=80300,name="Blood Control",icon="inv_artifact_corruptedbloodofzakajz"},{id=49222,name="Bone Shield",icon="ability_deathknight_boneshield"},{id=80329,name="Heart Strike",icon="inv_weapon_shortblade_40"},{id=80362,name="Marrowrend",icon="ability_deathknight_marrowrend"}}},
 [8]={id=8,name="Frost",icon="spell_deathknight_frostpresence",spells={{id=600000,name="Mastery: Frozen Heart",icon="inv_misc_gem_sapphire_01"},{id=47568,name="Empower Rune Weapon",icon="inv_sword_62"},{id=51425,name="Obliterate",icon="spell_deathknight_classicon"},{id=80321,name="Howling Blast",icon="spell_frost_arcticwinds"},{id=80303,name="Pillar of Frost",icon="ability_deathknight_pillaroffrost"}}},
 [9]={id=9,name="Unholy",icon="spell_deathknight_unholypresence",spells={{id=600005,name="Mastery: Dreadblade",icon="achievement_zone_westernplaguelands_01"},{id=42650,name="Army of the Dead",icon="spell_deathknight_armyofthedead"},{id=52143,name="Master of the Dead",icon="spell_shadow_animatedead"},{id=55271,name="Scourge Strike",icon="spell_deathknight_scourgestrike"},{id=80373,name="Festering Strike",icon="spell_deathknight_festering_strike"}}},
 [10]={id=10,name="Balance",icon="spell_holy_elunesgrace",spells={{id=700000,name="Mastery: Astral Invocation",icon="artifactability_balancedruid_moonandstars"},{id=24858,name="Moonkin Form",icon="spell_nature_forceofnature"},{id=80501,name="Eclipse",icon="ability_druid_eclipseorange"},{id=48465,name="Starfire",icon="spell_arcane_starfire"},{id=80527,name="Starsurge",icon="spell_arcane_arcane03"}}},
 [11]={id=11,name="Feral",icon="ability_druid_rake",spells={{id=700004,name="Mastery: Razor Claws",icon="inv_misc_monsterclaw_05"},{id=80552,name="Feline Adept",icon="talentspec_druid_feral_cat"},{id=50334,name="Berserk (Cat)",icon="ability_druid_berserk"},{id=80511,name="Savage Roar",icon="ability_druid_skinteeth"},{id=80558,name="Rip",icon="ability_ghoulfrenzy"}}},
 [12]={id=12,name="Restoration",icon="ability_druid_flourish",spells={{id=700010,name="Mastery: Harmony",icon="spell_nature_healingway"},{id=80582,name="Dryad Adept",icon="talentspec_druid_restoration"},{id=50464,name="Nourish",icon="ability_druid_nourish"},{id=48451,name="Lifebloom",icon="inv_misc_herb_felblossom"},{id=53251,name="Wild Growth",icon="ability_druid_flourish"}}},
 [13]={id=13,name="Guardian",icon="ability_druid_berserk",spells={{id=700007,name="Mastery: Nature's Guardian",icon="spell_druid_primaltenacity"},{id=80560,name="Ursine Adept",icon="talentspec_druid_feral_bear"},{id=80566,name="Berserk (Bear)",icon="ability_druid_berserk"},{id=48564,name="Mangle",icon="ability_druid_mangle2"},{id=80555,name="Ironfur",icon="ability_druid_ironfur"}}},
 [14]={id=14,name="Beast Mastery",icon="ability_druid_ferociousbite",spells={{id=500003,name="Mastery: Master of Beasts",icon="ability_hunter_beasttaming"},{id=53270,name="Exotic Beasts",icon="ability_hunter_beastmastery"},{id=80130,name="Aspect of the Wild",icon="spell_nature_protectionformnature"},{id=80171,name="Cobra Shot",icon="ability_hunter_cobrashot"},{id=80172,name="Barbed Shot",icon="ability_hunter_barbedshot"}}},
 [15]={id=15,name="Marksmanship",icon="spell_hunter_exoticmunitions_frozen",spells={{id=500004,name="Mastery: Sniper Training",icon="ability_hunter_snipertraining"},{id=80181,name="Lone Wolf",icon="spell_hunter_lonewolf"},{id=80148,name="Trueshot",icon="ability_trueshot"},{id=49050,name="Aimed Shot",icon="inv_spear_07"},{id=58434,name="Volley",icon="ability_hunter_rapidkilling"}}},
 [16]={id=16,name="Survival",icon="ability_warrior_challange",spells={{id=500005,name="Mastery: Spirit Bond",icon="ability_hunter_huntervswild"},{id=80185,name="Expert of the Wilds",icon="ability_hunter_invigeration"},{id=80206,name="Spearhead",icon="ability_hunter_spearhead"},{id=53339,name="Mongoose Bite",icon="ability_hunter_mongoosebite"},{id=80191,name="Butchery",icon="ability_butcher_cleave"}}},
 [17]={id=17,name="Holy",icon="spell_holy_surgeoflight",spells={{id=400000,name="Mastery: Lightbringer",icon="inv_hammer_04"},{id=53563,name="Beacon of Light",icon="ability_paladin_beaconoflight"},{id=48825,name="Holy Shock",icon="spell_holy_searinglight"},{id=80037,name="Light of Dawn",icon="spell_paladin_lightofdawn"},{id=80043,name="Light of the Martyr",icon="ability_paladin_lightofthemartyr"}}},
 [18]={id=18,name="Protection",icon="spell_holy_blessingofprotection",spells={{id=400002,name="Mastery: Divine Bulwark",icon="spell_holy_holyprotection"},{id=80070,name="Guardian of the Ancient Kings",icon="spell_holy_heroism"},{id=48827,name="Avenger's Shield",icon="spell_holy_avengersshield"},{id=53595,name="Hammer of the Righteous",icon="ability_paladin_hammeroftherighteous"},{id=61411,name="Shield of the Righteous",icon="ability_paladin_shieldofvengeance"}}},
 [19]={id=19,name="Retribution",icon="spell_holy_crusaderstrike",spells={{id=400006,name="Mastery: Hand of Light",icon="misc_legionfall_paladin"},{id=80065,name="Art of the Blade",icon="inv_weapon_shortblade_99"},{id=80122,name="Divine Storm",icon="ability_paladin_divinestorm"},{id=80046,name="Templar's Verdict",icon="spell_paladin_templarsverdict"},{id=80045,name="Blade of Justice",icon="ability_paladin_bladeofjustice"}}},
 [20]={id=20,name="Assassination",icon="ability_rogue_disembowel",spells={{id=1100000,name="Mastery: Potent Assassin",icon="ability_rogue_deadlybrew"},{id=57973,name="Deadly Poison",icon="ability_rogue_dualweild"},{id=57993,name="Envenom",icon="ability_rogue_disembowel"},{id=82027,name="Crimson Tempest",icon="inv_knife_1h_cataclysm_c_05"},{id=1329,name="Mutilate",icon="ability_rogue_shadowstrikes"}}},
 [21]={id=21,name="Combat",icon="ability_rogue_murderspree",spells={{id=1100003,name="Mastery: Main Gauche",icon="inv_weapon_shortblade_15"},{id=82068,name="Master Duelist",icon="ability_rogue_shadowyduel"},{id=82073,name="Combat Ecstasy",icon="ability_butcher_exsanguination"},{id=82064,name="Riposte",icon="ability_warrior_challange"},{id=14278,name="Ghostly Strike",icon="spell_shadow_curse"}}},
 [22]={id=22,name="Subtlety",icon="ability_rogue_shadowstrike",spells={{id=1100005,name="Mastery: Executioner",icon="inv_axe_06"},{id=82040,name="Symbols of Death",icon="spell_shadow_rune"},{id=82071,name="Master of Shadows",icon="ability_rogue_dirtydeeds"},{id=82048,name="Gloomblade",icon="ability_ironmaidens_convulsiveshadows"},{id=82062,name="Secret Technique",icon="ability_rogue_sinistercalling"}}},
 [23]={id=23,name="Elemental",icon="spell_nature_lightning",spells={{id=1000000,name="Mastery: Elemental Overload",icon="spell_nature_lightningoverload"},{id=84019,name="Ascendance (Flame)",icon="spell_fire_elementaldevastation"},{id=49231,name="Earth Shock",icon="spell_nature_earthshock"},{id=84014,name="Earthquake",icon="spell_shaman_earthquake"},{id=84084,name="Storm Elemental",icon="inv_stormelemental"}}},
 [24]={id=24,name="Enhancement",icon="spell_nature_lightningshield",spells={{id=1000002,name="Mastery: Enhanced Elements",icon="spell_nature_elementalprecision_2"},{id=84035,name="Ascendance (Air)",icon="spell_fire_elementaldevastation"},{id=84053,name="Maelstrom Weapon",icon="spell_shaman_maelstromweapon"},{id=17364,name="Stormstrike",icon="ability_shaman_stormstrike"},{id=674,name="Dual Wield",icon="ability_dualwield"}}},
 [25]={id=25,name="Restoration",icon="spell_nature_magicimmunity",spells={{id=1000005,name="Mastery: Deep Healing",icon="spell_nature_healingtouch"},{id=84040,name="Ascendance (Water)",icon="spell_fire_elementaldevastation"},{id=49284,name="Earth Shield",icon="spell_nature_skinofearth"},{id=61301,name="Riptide",icon="spell_nature_riptide"},{id=84037,name="Healing Rain",icon="spell_nature_giftofthewaterspirit"}}},
 [26]={id=26,name="Affliction",icon="spell_warlock_soulburn_haunt",spells={{id=1100018,name="Mastery: Potent Afflictions",icon="spell_warlock_soulburn_haunt"},{id=83020,name="Malefic Rapture",icon="ability_warlock_everlastingaffliction"},{id=47843,name="Unstable Affliction",icon="spell_shadow_unstableaffliction_3"},{id=59164,name="Haunt",icon="ability_warlock_haunt"},{id=47836,name="Seed of Corruption",icon="spell_shadow_seedofdestruction"}}},
 [27]={id=27,name="Demonology",icon="spell_shadow_demonicpact",spells={{id=1100020,name="Mastery: Master Demonologist",icon="spell_shadow_demonicpact"},{id=83027,name="Demonic Core",icon="warlock_spelldrain"},{id=83001,name="Hand of Gul'dan",icon="ability_warlock_handofguldan"},{id=30146,name="Summon Felguard",icon="spell_shadow_summonfelguard"},{id=83028,name="Demonbolt",icon="inv__demonbolt"}}},
 [28]={id=28,name="Destruction",icon="spell_shadow_rainoffire",spells={{id=1100019,name="Mastery: Chaotic Energies",icon="spell_fire_felflamering"},{id=83048,name="Havoc",icon="ability_warlock_baneofhavoc"},{id=59172,name="Chaos Bolt",icon="ability_warlock_chaosbolt"},{id=47811,name="Immolate",icon="spell_fire_immolation"},{id=47838,name="Incinerate",icon="spell_fire_burnout"}}},
 [29]={id=29,name="Discipline",icon="spell_holy_powerwordshield",spells={{id=900000,name="Mastery: Grace",icon="spell_holy_hopeandgrace"},{id=81009,name="Atonement",icon="ability_priest_atonement"},{id=81094,name="Tome of Sacred Virtues",icon="inv_artifact_tome01"},{id=47540,name="Penance",icon="spell_holy_penance"},{id=81013,name="Power Word: Radiance",icon="spell_priest_power word"}}},
 [30]={id=30,name="Holy",icon="spell_holy_holynova",spells={{id=900005,name="Mastery: Echo of Light",icon="spell_holy_aspiration"},{id=6064,name="Heal",icon="spell_holy_heal02"},{id=47788,name="Guardian Spirit",icon="spell_holy_guardianspirit"},{id=34866,name="Circle of Healing",icon="spell_holy_circleofrenewal"},{id=81095,name="Scroll of Divine Grace",icon="inv_inscription_80_scroll"}}},
 [31]={id=31,name="Shadow",icon="spell_priest_mindspike",spells={{id=900008,name="Mastery: Shadow Weaving",icon="spell_shadow_shadetruesight"},{id=15473,name="Shadowform",icon="spell_shadow_shadowform"},{id=48300,name="Devouring Plague",icon="spell_shadow_devouringplague"},{id=48156,name="Mind Flay",icon="spell_shadow_siphonmana"},{id=81042,name="Void Eruption",icon="spell_priest_void blast"}}},
 [32]={id=32,name="Spirit Master",icon="ability_shaman_echooftheelements",spells={{id=1000007,name="Mastery: Mana Bound",icon="monk_ability_transcendence"},{id=84113,name="Ascendance (Earth)",icon="spell_fire_elementaldevastation"},{id=84101,name="Ways of the Spirit Master",icon="ability_shaman_echooftheelements"},{id=84102,name="Invoke Essence",icon="spell_azerite_essence07"},{id=84106,name="Fury of the Elements",icon="shaman_talent_unleashedfury"}}},
 [33]={id=33,name="Hoplite",icon="achievement_featsofstrength_gladiator_08",spells={{id=199998,name="Mastery: Phalanx Dominance",icon="ability_warrior_phalanx"},{id=84556,name="Gladiator's Way",icon="inv_helm_mail_pvphuntergladiator_o_01"},{id=84550,name="Crushing Strike",icon="inv_knife_1h_artifactskulloferedar_d_05"},{id=84557,name="Colossal Thrust",icon="inv_polearm_2h_odynspear_d_02"},{id=84561,name="Spear Swipe",icon="spell_warrior_wildstrike"}}},
 [34]={id=34,name="Spellblade",icon="spell_mage_overpowered",spells={{id=300114,name="Mastery: Battle Knowledge",icon="spell_mage_overpowered"},{id=81551,name="Archon",icon="inv_archonpet"},{id=81560,name="Galvanizing Barrier",icon="inv_soulbarrier"},{id=81556,name="Death Blossom",icon="artifactability_blooddeathknight_umbilicuseternus"},{id=81669,name="Blade Master",icon="ability_rogue_nightblade"}}},
 [35]={id=35,name="Dark Ranger",icon="spell_nzinsanity_chasedbyshadows",spells={{id=499996,name="Mastery: From the Shadows",icon="achievement_boss_triumvirate_shadowguardetherealmelee"},{id=85017,name="Shadow Stalker",icon="ability_priest_shadowyapparition"},{id=85009,name="Crescent Veil",icon="ability_rogue_envelopingshadows"},{id=85006,name="Twilight Piercer",icon="spell_fire_twilightflamebreath"},{id=85002,name="Withering Fire",icon="spell_argus_withering_fire"}}},
 [36]={id=36,name="Absolution",icon="ability_bastion_priest",spells={{id=900010,name="Mastery: Absolution's Embrace",icon="spell_priest_pontifex"},{id=86208,name="Holy Might",icon="ability_racial_holyresistance"},{id=86205,name="Holy Flame",icon="ability_priest_holybolts01"},{id=81096,name="Codex of Radiant Authority",icon="inv_inscription_talentcodex01"},{id=86200,name="Blistering Barriers",icon="ability_paladin_barrieroffaith"}}},
 [37]={id=37,name="Inquisitor",icon="spell_paladin_clarityofpurpose",spells={{id=399999,name="Mastery: Divine Tribunal",icon="70_inscription_vantus_rune_odyn"},{id=86517,name="Way of the Inquisitor",icon="inv_misc_book_17"},{id=86520,name="Zealous Gale",icon="ability_deepwinddunk_shoot"},{id=86514,name="Reprimand",icon="vas_guildnamechange"},{id=86515,name="Inquisition",icon="spell_paladin_inquisition"}}},
 [38]={id=38,name="Outlaw",icon="ability_rogue_pistolshot",spells={{id=1099999,name="Mastery: Pistolero",icon="inv_legendary_gun"},{id=82091,name="Roll the Bones",icon="ability_rogue_rollthebones"},{id=13750,name="Adrenaline Rush",icon="spell_shadow_shadowworddominate"},{id=82085,name="Opportunity",icon="ability_rogue_wrongfullyaccused"},{id=82190,name="Harbor Havoc",icon="inv_crab2pirate"}}},
 [39]={id=39,name="Soulweaver",icon="soul_presence_inv",spells={{id=590005,name="Mastery: Life and Death",icon="spell_warlock_harvestoflife"},{id=87022,name="Flood of Darkness",icon="spell_shadow_twistedfaith"},{id=87025,name="Vitality Burst",icon="ability_deathknight_desolation"},{id=87004,name="Ebon Renewal",icon="ability_deathknight_deathsiphon"},{id=87019,name="Soulbolt",icon="inv__demonbolt"}}},
 [40]={id=40,name="Demonbound",icon="spell_shadow_demonform",spells={{id=1100024,name="Mastery: Fel Blood",icon="spell_fire_moltenbloodgreen"},{id=83115,name="Demonkin",icon="ability_warlock_demonicpower"},{id=83094,name="Soul Shard",icon="ability_demonhunter_shatteredsouls"},{id=83106,name="Fracture",icon="ability_creature_felsunder"},{id=83111,name="Demonic Protection",icon="ability_demonhunter_demonspikes"}}},
}
function T:GetValaniorSpecInfo(class,tab)
  local c=V.Classes[class];local tree=c and c.trees[tab]
  return tree and specOverview[tree.spec]
end
function T:AttachValaniorSpecInfoButton(frame,class)
  if not V.Classes[class] then
    if frame.specInfoButton then frame.specInfoButton:Hide() end
    return
  end
  local b=frame.specInfoButton
  if not b then
    b=CreateFrame('Button',nil,frame,'UIPanelButtonTemplate')
    b:SetSize(20,20);b:SetPoint('TOPLEFT',frame,'TOPLEFT',4,-2);b:SetText('i')
    b:SetScript('OnClick',function(self)
      local tree=self:GetParent()
      if tree.view then T:OpenValaniorSpecInfo(tree.view.class,tree.tab,tree) end
    end)
    b:SetScript('OnEnter',function(self)
      GameTooltip:SetOwner(self,'ANCHOR_RIGHT');GameTooltip:AddLine('Specialization information');GameTooltip:AddLine('Click to see mastery and signature abilities.',1,1,1,true);GameTooltip:Show()
    end)
    b:SetScript('OnLeave',function()GameTooltip:Hide()end)
    frame.specInfoButton=b
  end
  b:Show()
end
local specPanel
local function makeSpecPanel()
  local f=CreateFrame('Frame','TalentedSpecializationInfo',UIParent)
  f:SetSize(360,292);f:SetFrameStrata('DIALOG');f:SetToplevel(true);f:SetClampedToScreen(true);f:EnableMouse(true)
  f:SetBackdrop({edgeFile='Interface\\Tooltips\\UI-Tooltip-Border',edgeSize=16,insets={left=5,right=5,top=5,bottom=5}})
  local bg=f:CreateTexture(nil,'BACKGROUND');bg:SetPoint('TOPLEFT',f,'TOPLEFT',4,-4);bg:SetPoint('BOTTOMRIGHT',f,'BOTTOMRIGHT',-4,4)
  bg:SetTexture('Interface\\Buttons\\WHITE8X8');bg:SetVertexColor(0.065,0.065,0.08,1)
  local close=CreateFrame('Button',nil,f,'UIPanelCloseButton');close:SetPoint('TOPRIGHT',f,'TOPRIGHT',-2,-2);close:SetScript('OnClick',function()f:Hide()end)
  f.icon=f:CreateTexture(nil,'ARTWORK');f.icon:SetSize(36,36);f.icon:SetPoint('TOPLEFT',f,'TOPLEFT',17,-14)
  f.title=f:CreateFontString(nil,'OVERLAY','GameFontNormalLarge');f.title:SetPoint('LEFT',f.icon,'RIGHT',10,5)
  local subtitle=f:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall');subtitle:SetPoint('LEFT',f.icon,'RIGHT',10,-11);subtitle:SetText('Mastery and signature abilities')
  f.rows={}
  for i=1,5 do
    local row=CreateFrame('Button',nil,f);row:SetSize(328,34);row:SetPoint('TOPLEFT',f,'TOPLEFT',16,-61-(i-1)*38)
    row:SetHighlightTexture('Interface\\QuestFrame\\UI-QuestTitleHighlight','ADD')
    row.icon=row:CreateTexture(nil,'ARTWORK');row.icon:SetSize(28,28);row.icon:SetPoint('LEFT',row,'LEFT',2,0)
    row.name=row:CreateFontString(nil,'OVERLAY','GameFontHighlight');row.name:SetPoint('LEFT',row.icon,'RIGHT',8,0);row.name:SetWidth(280);row.name:SetJustifyH('LEFT')
    row:SetScript('OnEnter',function(self)
      if self.spellId then GameTooltip:SetOwner(self,'ANCHOR_RIGHT');GameTooltip:SetHyperlink('spell:'..self.spellId);GameTooltip:Show() end
    end)
    row:SetScript('OnLeave',function()GameTooltip:Hide()end)
    f.rows[i]=row
  end
  local foot=f:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall');foot:SetPoint('BOTTOMLEFT',f,'BOTTOMLEFT',17,14);foot:SetText('Hover over an ability for its description.')
  f:SetScript('OnHide',function()if GameTooltip then GameTooltip:Hide() end end)
  UISpecialFrames[#UISpecialFrames+1]='TalentedSpecializationInfo'
  f:Hide();return f
end
function T:OpenValaniorSpecInfo(class,tab,tree)
  local spec=self:GetValaniorSpecInfo(class,tab);if not spec then return end
  specPanel=specPanel or makeSpecPanel()
  local f=specPanel
  if f:IsShown() and f.specId==spec.id then f:Hide();return end
  f.specId=spec.id;f.title:SetText(spec.name);f.icon:SetTexture('Interface\\Icons\\'..spec.icon)
  for i,sp in ipairs(spec.spells) do
    local row=f.rows[i]
    local name,_,icon=GetSpellInfo(sp.id)
    row.spellId=sp.id;row.name:SetText(name or sp.name);row.icon:SetTexture(icon or 'Interface\\Icons\\'..sp.icon)
    row:Show()
  end
  f:ClearAllPoints()
  if tree then f:SetPoint('TOPLEFT',tree,'TOPRIGHT',4,0) else f:SetPoint('CENTER') end
  local base=self.base
  if base then f:SetFrameLevel(math.max(f:GetFrameLevel(),base:GetFrameLevel()+20)) end
  f:Show()
  if f.Raise then f:Raise() end
end

-- Target selection is a navigation operation, not talent application.
function T:SelectValaniorTarget(group,name)
  local activeGroup=GetActiveTalentGroup()
  local class=select(2,UnitClass('player'))
  if group~=activeGroup or not V.Classes[class] or not name then return end
  local saved=self.db.global.templates[name]
  if not saved or saved.class~=class or saved.talentGroup or not self:ValidateTemplate(saved) then return end
  local active=self:GetActiveSpec()
  if not active or active.class~=class or active.talentGroup~=group then
    self:Print('Active talents are not available yet. Try again in a moment.');return
  end
  local old=self.db.char.targets[group]
  self.db.char.targets[group]=name
  self:OpenTemplate(active)
  if self.template~=active then self.db.char.targets[group]=old;return end
  self:SetMode('edit')
  return true
end
function T:CanRequestValaniorReset()
  local t=self.template
  return t and not t.pet and t.class==select(2,UnitClass('player')) and V.Classes[t.class] and
      t.talentGroup==GetActiveTalentGroup() and self.mode~='apply' and
      not (InCombatLockdown and InCombatLockdown()) and
      StaticPopupDialogs and StaticPopupDialogs.DIALOG_CONFIRM_RESET_ALL_TALENT and StaticPopup_Show
end
function T:RequestValaniorReset()
  if not self:CanRequestValaniorReset() then return end
  -- The native Valanior Yes/No dialog owns the actual server reset request.
  StaticPopup_Show('DIALOG_CONFIRM_RESET_ALL_TALENT')
  return true
end

-- Search all four trees while preserving actual talent state and click behavior.
function T:RefreshTalentSearch(view)
  local frame=view.frame
  if not frame or not frame.talentSearch then return end
  local c=V.Classes[view.class]
  local search,slabel,clear=frame.talentSearch,frame.talentSearchCount,frame.talentSearchClear
  if not c then
    search:Hide();slabel:Hide();clear:Hide()
    for tab,tree in ipairs(self:UncompressSpellData(view.class) or {}) do
      for index in ipairs(tree) do local b=view:GetUIElement(tab,index);if b then b:SetAlpha(1) end end
    end
    return
  end
  search:Show();slabel:Show();clear:Show()
  local q=search:GetText() or ''
  local active=q:find('%S')~=nil
  local n=0
  for tab,tree in ipairs(c.trees) do
    for index,a in ipairs(tree.talents) do
      local b=view:GetUIElement(tab,index)
      if b then
        local function tooltipText(id,rank)
          local parts={}
          if GetSpellDescription then local ok,desc=pcall(GetSpellDescription,id);if ok and type(desc)=='string' then parts[#parts+1]=desc end end
          local ok,tip=pcall(self.GetTalentDesc,self,view.class,tab,index,rank)
          if ok and type(tip)=='string' then parts[#parts+1]=tip
          elseif ok and type(tip)=='table' then
            for _,line in ipairs(tip) do
              if type(line.left)=='string' then parts[#parts+1]=line.left end
              if type(line.right)=='string' then parts[#parts+1]=line.right end
            end
          end
          return table.concat(parts,' ')
        end
        local match=V.TalentMatches(a,q,GetSpellInfo,tooltipText)
        b:SetAlpha(match and 1 or 0.20)
        if match then n=n+1 end
      end
    end
  end
  slabel:SetText(active and (n..' matches') or 'Search names or effects')
end
