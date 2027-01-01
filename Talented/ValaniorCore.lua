-- Valanior-only planning and website codec. Canonical website order never changes with client API order.
local V = {Classes = Talented.ValaniorData.classes, fingerprint = Talented.ValaniorData.fingerprint}
Talented.Valanior = V
local byId={}
for class,c in pairs(V.Classes) do byId[c.id]=class end
local function digits(s) return type(s)=='string' and s:match('^%d+$') end
function V.Blank(class)
  local c=V.Classes[class]; if not c then return nil,'Unknown class' end
  local build={class=class}
  for i,tree in ipairs(c.trees) do build[i]={}; for j in ipairs(tree.talents) do build[i][j]=0 end end
  return build
end
function V.Count(t,tab)
  local n=0; if tab then for _,r in ipairs(t[tab] or {}) do n=n+r end else for _,tree in ipairs(t) do for _,r in ipairs(tree) do n=n+r end end end;return n
end
function V.Valid(t)
  local c=type(t)=='table' and V.Classes[t.class]; if not c or #t~=4 then return nil,'Wrong class/tree count' end
  if t.valaniorSpec and not c.specs[t.valaniorSpec] then return nil,'Invalid specialization' end
  local total=0
  for tab,tree in ipairs(c.trees) do
    local ranks=t[tab];if type(ranks)~='table' or #ranks~=#tree.talents then return nil,'Wrong talent count' end
    local rows={}
    for i,a in ipairs(tree.talents) do
      local r=ranks[i];if type(r)~='number' or r%1~=0 or r<0 or r>#a.ranks then return nil,'Invalid rank for '..a.name end
      rows[a.row]=(rows[a.row] or 0)+r; total=total+r
    end
    for i,a in ipairs(tree.talents) do if ranks[i]>0 then
      local earlier=0;for row=1,a.row-1 do earlier=earlier+(rows[row] or 0) end
      if earlier<(a.row-1)*5 then return nil,'Not enough lower-tier points for '..a.name end
      for _,q in ipairs(a.reqs) do if ranks[q.index]<q.rank then return nil,'Missing prerequisite for '..a.name end end
    end end
  end
  if total>c.points then return nil,'Too many talent points' end
  return true
end
function V.Decode(class,code,spec)
  local t,err=V.Blank(class); if not t then return nil,err end
  if spec and spec~=0 then t.valaniorSpec=spec end
  if type(code)~='string' or not code:match('^[0-5%-]*$') then return nil,'Invalid talent code' end
  local parts={}; for v in (code..'-'):gmatch('(.-)%-') do parts[#parts+1]=v end
  if #parts>4 then return nil,'Too many trees' end
  for k,part in ipairs(parts) do
    if #part>#t[k] then return nil,'Too many talents in tree '..k end
    for i=1,#part do t[k][i]=tonumber(part:sub(i,i)) end
  end
  local ok,why=V.Valid(t);if not ok then return nil,why end;return t
end
function V.Encode(t)
  local ok,why=V.Valid(t);if not ok then return nil,why end
  local parts={};for tab,ranks in ipairs(t) do parts[tab]=table.concat(ranks):gsub('0+$','') end
  return (table.concat(parts,'-'):gsub('%-+$',''))
end
local function decodeParam(x)
  if x:find('[+]') then return nil end
  x=x:gsub('%%(%x%x)',function(hex)return string.char(tonumber(hex,16)) end)
  if x:find('%%') then return nil end;return x
end
function V.Import(url)
  if type(url)~='string' or #url>4096 then return nil,'Invalid URL' end
  url=url:match('^%s*(.-)%s*$')
  local host,query=url:match('^https://([^/]+)/calculator%?([^#]*)$')
  if host~='valanior.net' and host~='www.valanior.net' then return nil,'Use a Valanior calculator URL' end
  local params={};for part in query:gmatch('[^&]+') do
    local k,v=part:match('^([^=]+)=(.*)$');if not k or params[k]~=nil then return nil,'Invalid URL parameters' end
    v=decodeParam(v); if v==nil then return nil,'Invalid URL encoding' end; params[k]=v
  end
  if not digits(params.class) or not byId[tonumber(params.class)] then return nil,'Unknown class' end
  if params.spec and not digits(params.spec) then return nil,'Invalid specialization' end
  if params.tab~='talents' and params.t==nil then return nil,'Not a talent build' end
  return V.Decode(byId[tonumber(params.class)],params.t or '',tonumber(params.spec))
end
function V.Export(t)
  local code,err=V.Encode(t);if not code then return nil,err end
  local c=V.Classes[t.class];local spec=t.valaniorSpec
  if not spec then local best,high=nil,0; for tab,tree in ipairs(c.trees) do local points=V.Count(t,tab); if points>high then best,high=tree.spec,points elseif points==high then best=nil end end;spec=best end
  return 'https://valanior.net/calculator?class='..c.id..'&tab=talents'..(spec and '&spec='..spec or '')..(code~='' and '&t='..code or '')
end
function V.Pack(t)
  local code,why=V.Encode(t);if not code then return nil,why end
  return ('V1:%s:%d:%d:%s'):format(V.fingerprint,V.Classes[t.class].id,t.valaniorSpec or 0,code)
end
function V.Unpack(code)
  if type(code)~='string' then return nil,'Invalid template' end
  local hash,id,spec,talents=code:match('^V1:([a-f0-9]+):(%d+):(%d+):([0-5%-]*)$')
  if hash~=V.fingerprint or not byId[tonumber(id)] then return nil,'Template data version mismatch' end
  return V.Decode(byId[tonumber(id)],talents,tonumber(spec))
end
function V.ClassOf(code)
 local t=V.Unpack(code);return t and t.class
end
-- Use only positions, names from live spell IDs and exact maximum ranks. Never guess API ordering.
function V.LiveMap(class,api,inspect,group)
  local c=V.Classes[class];if not c or api.GetNumTalentTabs(inspect,false)~=4 then return nil,'Four live talent trees not available' end
  local liveTabs={}; for i=1,4 do local name=api.GetTalentTabInfo(i,inspect,false,group);if not name or liveTabs[name] then return nil,'Ambiguous live tree' end;liveTabs[name]=i end
  local map={}
  for tab,tree in ipairs(c.trees) do
    local live=liveTabs[tree.name];if not live or api.GetNumTalents(live,inspect,false)~=#tree.talents then return nil,'Live tree differs: '..tree.name end
    local positions={};for i=1,#tree.talents do
      local name,_,row,col,_,ranks=api.GetTalentInfo(live,i,inspect,false,group)
      if not name or not row or not col or positions[row..':'..col] then return nil,'Ambiguous live talent' end
      positions[row..':'..col]={index=i,name=name,ranks=ranks}
    end
    map[tab]={tab=live,indices={}}
    for index,a in ipairs(tree.talents) do
      local x=positions[a.row..':'..a.column];local name=api.GetSpellInfo(a.ranks[1]);
      if not x or not name or x.name~=name or x.ranks~=#a.ranks then return nil,'Live talent differs: '..a.name end
      map[tab].indices[index]=x.index
    end
  end
  return map
end

-- Match literal text in every rank, not only the currently learned rank.
function V.TalentMatches(talent, query, spellInfo, description)
  query=tostring(query or ''):match('^%s*(.-)%s*$'):lower()
  if query=='' then return true end
  local function match(value) return type(value)=='string' and value:lower():find(query,1,true)~=nil end
  if match(talent.name) then return true end
  for rank,id in ipairs(talent.ranks or {}) do
    if spellInfo then local ok,name=pcall(spellInfo,id);if ok and match(name) then return true end end
    if description then local ok,desc=pcall(description,id,rank);if ok and match(desc) then return true end end
  end
  return false
end
