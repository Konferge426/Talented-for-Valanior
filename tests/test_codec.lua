Talented={}
dofile('Talented/ValaniorData.lua')
dofile('Talented/ValaniorCore.lua')
local V=Talented.Valanior
local sample='https://valanior.net/calculator?class=2&tab=talents&spec=18&t=-5502501352031320012133010311-35'
local t=assert(V.Import(sample)); assert(t.class=='PALADIN' and t.valaniorSpec==18)
assert(V.Count(t)==61 and V.Count(t,1)==0 and V.Count(t,2)==53 and V.Count(t,3)==8 and V.Count(t,4)==0)
assert(V.Export(t)==sample)
for class,c in pairs(V.Classes) do
 assert(#c.trees==4 and c.points==61)
 local build=V.Blank(class); build[4][1]=1
 local link=assert(V.Export(build));local restored=assert(V.Import(link));assert(restored.class==class and restored[4][1]==1 and V.Count(restored)==1)
 local packed=assert(V.Pack(build));local restored2=assert(V.Unpack(packed));assert(restored2[4][1]==1)
end
for _,link in ipairs({sample..'&class=8',sample:gsub('spec=18','spec=4'),sample:gsub('https://valanior.net','https://example.com'),sample:gsub('550250','950250'),'https://valanior.net/calculator?class=2&tab=talents&t=999','https://valanior.net/calculator?class=99&tab=talents&t=1'}) do assert(not V.Import(link),link) end
local p=V.Blank('PALADIN');p[2][1]=5;assert(V.Valid(p));p[2][1]=6;assert(not V.Valid(p));p[2][1]=0;p[2][#p[2]]=1;assert(not V.Valid(p))
print('Codec and rank validation tests passed')
-- API can return trees and talent positions in a different order; canonical link data is unchanged.
for class,c in pairs(V.Classes) do
  local api={}; local spells={}; local trees=c.trees
  for _,tree in ipairs(trees) do for _,a in ipairs(tree.talents) do spells[a.ranks[1]]=a.name end end
  function api.GetNumTalentTabs() return 4 end
  function api.GetTalentTabInfo(i) return trees[5-i].name end
  function api.GetNumTalents(i) return #trees[5-i].talents end
  function api.GetTalentInfo(i,j) local list=trees[5-i].talents;local a=list[#list-j+1];return a.name,nil,a.row,a.column,0,#a.ranks end
  function api.GetSpellInfo(id) return spells[id] end
  local map=assert(V.LiveMap(class,api));for i,tree in ipairs(trees) do assert(map[i].tab==5-i);for j in ipairs(tree.talents) do assert(map[i].indices[j]==#tree.talents-j+1) end end
  local real=api.GetTalentInfo;function api.GetTalentInfo(i,j) local n,_,r,c,x,m=real(i,j);return n,nil,r,c,x,m+1 end
  assert(not V.LiveMap(class,api))
end
print('All ten classes live-order validation passed')

-- Talent search should match the name and descriptions on any rank, case-insensitively.
local talent={name='Radiant Shield',ranks={10,11}}
local describe=function(id) return id==11 and 'Increases BLOCK chance by 5%.' or 'Reduces damage.' end
assert(V.TalentMatches(talent,'radiant',nil,describe))
assert(V.TalentMatches(talent,'block chance',nil,describe))
assert(V.TalentMatches(talent,'5%',nil,describe))
assert(not V.TalentMatches(talent,'haste',nil,describe))
assert(V.TalentMatches(talent,'  ',nil,describe))
print('Talent name and all-rank tooltip matching passed')
