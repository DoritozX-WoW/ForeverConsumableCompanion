local _, ns = ...
local core = {rows = {}, dirty = {world = true}}
ns.engine = core
local D = ns.data
local regionalNames = D.regionalNames
local plans = D.plans
local planOrder = D.planOrder
local profileIDs = D.profileIDs
local lists = D.lists
local defaults = D.defaults
local classBuffs = D.classBuffs
local classOverlap = D.classOverlap
local statMax = D.statMax
local staminaStat = D.staminaStat
local critStat = D.critStat
local critComponents = D.critComponents
local recommendationStats = D.recommendationStats
local auraIndex = D.auraIndex
local itemAura = D.itemAura
local classLimits = D.classLimits
local supplemental = D.supplemental
local stats = {refresh = 0, broadcasts = 0, talents = 0, items = 0,
    evaluations = 0, stateChanges = 0, cpuMs = 0}
core.stats = stats
local debugEnabled, options = false, {}
local role, class, tree, level, regional
local counts, metadata, pending, failed = {}, {}, {}, {}
local uses, observedMultiUse = {}, {}
local missingIcons = {}
local weapons = {}
local profile,profileID,specRows,displayRules
local restricted, domain = {}, nil

local function unavailable()
    if domain and InCombatLockdown() then restricted[domain] = true end
end

local function readable(v)
    if issecretvalue and issecretvalue(v) then unavailable(); return false end
    return true
end

local function scalar(v, kind)
    if readable(v) and type(v) == kind then return v end
end

local function record(v)
    if not readable(v) or type(v) ~= "table" then return end
    if issecrettable and issecrettable(v) then unavailable(); return end
    return v
end

-- Check the build 71139 secrecy predicate before reading the aura list.
local function auraLocked()
    if ns.preview then return false end
    local check=C_Secrets and C_Secrets.ShouldAurasBeSecret
    if not check then return InCombatLockdown() end
    return scalar(check(),"boolean")~=false
end

local function timedStart()
    if debugEnabled and debugprofilestop then return debugprofilestop() end
end

local function timedEnd(start)
    if start then stats.cpuMs = stats.cpuMs + debugprofilestop() - start end
end


local L

local treeRoles = {
    [11582]="caster", [11594]="caster", [11601]="caster",
    [11328]="caster", [11347]="melee", [11340]="healer",
    [11372]="ranged", [11371]="ranged", [11370]="ranged",
    [11486]="healer", [11541]="tankcaster", [11559]="melee",
    [11608]="healer", [11615]="healer", [11622]="caster",
    [11580]="melee", [11573]="melee", [11572]="melee",
    [11326]="caster", [11363]="melee", [11362]="healer",
    [11629]="caster", [11636]="caster", [11637]="caster",
    [11650]="melee", [11657]="melee", [11670]="tank"
}
local defaultRole = {PRIEST="healer", PALADIN="melee", DRUID="caster", SHAMAN="caster",
    MAGE="caster", WARLOCK="caster", HUNTER="ranged", ROGUE="melee", WARRIOR="melee"}
local overrideRole = {[2]="healer",[3]="caster",[4]="melee",[5]="tank",[6]="ranged",[7]="tankcaster"}

local function talentAPI(fn, ...)
    if debugEnabled then stats.talents = stats.talents + 1 end
    return fn(...)
end

local function talentTree()
    if ns.preview then return ns.preview.tree end
    if not (C_ClassTalents and C_ClassTalents.GetActiveConfigID and C_Traits and
        C_Traits.GetConfigInfo and C_Traits.GetGroupDisplayInfoByTreeID and
        C_Traits.GetGroupCurrencyInfo) then return end
    local id = scalar(talentAPI(C_ClassTalents.GetActiveConfigID), "number")
    local config = id and record(talentAPI(C_Traits.GetConfigInfo, id))
    local trees = config and record(config.treeIDs)
    local first = trees and scalar(trees[1], "number")
    local groups = first and record(talentAPI(C_Traits.GetGroupDisplayInfoByTreeID, first))
    if not groups then return end
    local ids = {}
    for _, entry in ipairs(groups) do
        local g = record(entry) and scalar(entry.groupID, "number")
        if treeRoles[g] then ids[#ids + 1] = g end
    end
    if #ids == 0 then return end
    local rows = record(talentAPI(C_Traits.GetGroupCurrencyInfo, id, ids))
    local best, points = nil, 0
    for _, entry in ipairs(rows or {}) do
        local row = record(entry)
        local g = row and scalar(row.traitNodeGroupID, "number")
        local currencies = row and record(row.currencyInfos)
        local currency = currencies and record(currencies[1])
        local spent = currency and scalar(currency.spent, "number")
        if g and spent and spent > 0 and (spent > points or (spent == points and g < best)) then
            best, points = g, spent
        end
    end
    return best
end

local function playerPower()
    if ns.preview then return ns.preview.power end
    return UnitPowerType and scalar(UnitPowerType("player"),"number")
end

local shadowPresent, shadowInstance, automaticRole
local function currentRole()
    local value = treeRoles[tree] or defaultRole[class]
    if not ns.preview and class == "PRIEST" and C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID then
        if auraLocked() or (C_Secrets and C_Secrets.ShouldSpellAuraBeSecret
            and scalar(C_Secrets.ShouldSpellAuraBeSecret(15473),"boolean")~=false) then
            restricted.form = true
        else
            local raw=C_UnitAuras.GetPlayerAuraBySpellID(15473)
            local aura=record(raw)
            if aura or (readable(raw) and raw==nil) then
                shadowPresent = aura ~= nil
                shadowInstance = aura and scalar(aura.auraInstanceID,"number")
            else
                restricted.form=true
            end
        end
        if shadowPresent then value="caster" end
    end
    if tree == 11347 and playerPower() == 1 then
        value = "tank"
    end
    automaticRole=value
    return overrideRole[options.roleMode] or value
end

local function affectsShadow(update)
    if class ~= "PRIEST" then return false end
    if not record(update) or not readable(update.isFullUpdate) or update.isFullUpdate then return true end
    local added, removed = update.addedAuras, update.removedAuraInstanceIDs
    if not readable(added) or not readable(removed) then return true end
    if added then
        if not record(added) then return true end
        for _, aura in ipairs(added) do
            local spell = record(aura) and scalar(aura.spellId, "number")
            if not spell or spell == 15473 then return true end
        end
    end
    if removed and shadowPresent then
        if not shadowInstance or not record(removed) then return true end
        for _, instance in ipairs(removed) do
            if not readable(instance) or instance == shadowInstance then return true end
        end
    end
    return false
end

local blade = {[0]=true,[1]=true,[6]=true,[7]=true,[8]=true,[15]=true}
local blunt = {[4]=true,[5]=true,[10]=true,[13]=true}
local classIDs = {WARRIOR=1,PALADIN=2,HUNTER=3,ROGUE=4,PRIEST=5,SHAMAN=7,MAGE=8,WARLOCK=9,DRUID=11}
local function profileFor(selected)
    if not selected or not class then return end
    local key=tostring(tree).."/"..selected
    return profileIDs[key] or defaults[class.."/"..selected] or defaults["*/"..selected],ns.recommendations.profiles[key]
end

local function currentProfile()
    profileID,displayRules=profileFor(role)
    specRows = (options.roleMode or 1)==1 and displayRules or nil
    return plans[profileID]
end

local function eligible(cfg,selected)
    if class=="ROGUE" or class=="WARRIOR" then
        if cfg.label=="manaPotion" or cfg.label=="manaOil" or cfg.label=="intellect"
            or cfg.label=="mp5" or cfg.label=="spirit" then return false end
    end
    if cfg.slot then
        local sub = weapons[cfg.slot]
        if sub == nil then return false end
        if cfg.label=="elemental" and not blade[sub] and not blunt[sub] then return false end
        if cfg.weapon == "sharpen" and not blade[sub] then return false end
        if cfg.weapon == "weight" and not blunt[sub] then return false end
    end
    if cfg.label=="elemental" and (selected=="caster" or selected=="healer") and not options.crossWeaponOptions then return false end
    if cfg.mode == "buff" then return true end
    if cfg.regional then return false end
    if cfg.optional and not options.showArthas then return false end

    return true
end

-- Use only aura spell IDs verified against Forever items and buffs.
local instances,effects,activeCoverage,groupEffects={},{},{},{}
local classAmounts,topSource,secondAmount={},{},{}
local foodEffect
local effectUnknown=true
local partialEffects=false

local function invalidateEffects()
    if effectUnknown then return end
    effectUnknown,partialEffects=true,false
    wipe(instances); wipe(effects); wipe(activeCoverage); wipe(groupEffects)
    wipe(classAmounts); wipe(topSource); wipe(secondAmount)
    foodEffect=nil
end

local spellName = C_Spell and C_Spell.GetSpellName or GetSpellInfo
local function isWellFed(spell)
    return ns.recommendations.foodAuras[spell]
end

local function effectEvent(update)
    if effectUnknown or not record(update) or not readable(update.isFullUpdate) or update.isFullUpdate then return true end
    local function changed(values, added)
        if not readable(values) then return true end
        local list=record(values)
        if values~=nil and not list then return true end
        for _,v in ipairs(list or {}) do
            if added then
                if not record(v) then return true end
                local spell=scalar(v.spellId,"number")
                if not readable(v.spellId) or not readable(v.name) or classBuffs[spell] or auraIndex[spell] or isWellFed(spell) then return true end
            elseif partialEffects or not readable(v) or instances[v] then return true end
        end
    end
    return changed(update.addedAuras,true) or changed(update.removedAuraInstanceIDs)
        or changed(update.updatedAuraInstanceIDs)
end

local function newer(a,b)
    return not b or (a.expires or 0)>(b.expires or 0)
        or ((a.expires or 0)==(b.expires or 0) and (a.spell or 0)<(b.spell or 0))
end

-- Native duration objects use real seconds and frame-clock end times. Skip conversion when access is restricted.
local function readTimer(aura,instance,effect)
    local duration=scalar(aura.duration,"number")
    local expires=scalar(aura.expirationTime,"number")
    local rate=scalar(aura.timeMod,"number")
    local source="AuraData"
    if core.taintLog then
        effect.rawDuration,effect.rawExpires,effect.rawRate=duration,expires,rate
    end
    if not duration or not expires or not readable(aura.timeMod) then
        effect.timeUnknown=true
    elseif duration>0 and instance and not ns.preview and C_UnitAuras.GetAuraDuration then
        local timer=C_UnitAuras.GetAuraDuration("player",instance)
        if readable(timer) and timer and timer.GetEndTime and timer.GetTotalDuration then
            source="RealTime"
            if scalar(timer:HasSecretValues(),"boolean")==false then
                duration=scalar(timer:GetTotalDuration(),"number")
                expires=scalar(timer:GetEndTime(),"number")
            else
                duration,expires=nil,nil
            end
            effect.timeUnknown=not duration or not expires
        else
            effect.timeUnknown=true
        end
    elseif duration>0 and rate~=1 then
        effect.timeUnknown=true
    end
    if not effect.timeUnknown and duration and expires and duration>0 and expires>0 then
        effect.duration,effect.expires=duration,expires
    end
    if core.taintLog then
        effect.clockSource=source
        local now=GetTime()
        ns.adapter.diagnostic(L.trace:format(tostring(effect.name or effect.spell), tostring(effect.spell), source,
            tostring(effect.rawDuration), tostring(effect.rawExpires), tostring(effect.rawRate), tostring(now),
            tostring(effect.expires and effect.expires-now), tostring(effect.rawExpires and effect.rawExpires-now),
            effect.duration and "Cooldown" or "-", tostring(effect.duration), tostring(effect.expires),
            tostring(effect.expires and options.expiryWarning>0 and effect.expires-options.expiryWarning)))
    end
end

local function refreshEffects()
    if auraLocked() then invalidateEffects();return end
    local get=ns.preview and ns.preview.auraAt or C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
    if not get then invalidateEffects();return end
    local nextInstances,nextEffects,nextCoverage,nextGroups,nextFood={},{},{},{},nil
    local nextClass,source,runner={},{},{}
    local partial=false
    local check=not ns.preview and C_Secrets and C_Secrets.ShouldUnitAuraIndexBeSecret
    for index=1,255 do
        local aura
        if check and scalar(check("player",index,"HELPFUL"),"boolean")~=false then
            partial=true
        else
            local raw=get("player",index,"HELPFUL")
            if readable(raw) and raw==nil then break end
            aura=record(raw)
        end
        if not aura or not readable(aura.spellId) or not readable(aura.name) then partial=true end
        local spell=aura and scalar(aura.spellId,"number")
        local name=aura and scalar(aura.name,"string")
        local info=auraIndex[spell]
        local classBuff=classBuffs[spell]
        if classBuff then
            local stat,amount=classBuff[1],classBuff[2]
            nextClass[stat]=math.max(nextClass[stat] or 0,amount)
            local instance=scalar(aura.auraInstanceID,"number")
            if instance then nextInstances[instance]=true else partial=true end
        elseif info or isWellFed(spell) then
            local instance=scalar(aura.auraInstanceID,"number")
            if instance then nextInstances[instance]=true else partial=true end
            local effect={name=name or (spellName and spell and scalar(spellName(spell),"string")),icon=scalar(aura.icon,"number"),spell=spell,external=info and info.external}
            readTimer(aura,instance,effect)
            if isWellFed(spell) and newer(effect,nextFood) then nextFood=effect end
            if info then
                if info.group then
                    local previous=nextGroups[info.group]
                    if (effect.external and not (previous and previous.external))
                        or (not (previous and previous.external) and newer(effect,previous)) then
                        nextGroups[info.group]=effect
                    end
                end
                for stat,amount in pairs(info.stats) do
                    local best=nextCoverage[stat] or 0
                    if amount>best then
                        runner[stat],nextCoverage[stat],source[stat]=best,amount,spell
                    elseif spell~=source[stat] then
                        runner[stat]=math.max(runner[stat] or 0,amount)
                    end
                end
                for _,node in ipairs(info.nodes) do
                    if newer(effect,nextEffects[node]) then nextEffects[node]=effect end
                end
            end
        end
    end
    instances,effects,activeCoverage,groupEffects,foodEffect=nextInstances,nextEffects,nextCoverage,nextGroups,nextFood
    classAmounts,topSource,secondAmount=nextClass,source,runner
    effectUnknown,partialEffects=false,partial
end

local function itemAPI(fn, ...)
    if debugEnabled then stats.items = stats.items + 1 end
    return fn(...)
end

local function itemCount(id,includeUses)
    if ns.preview then return ns.preview:itemCount(id,includeUses) end
    return scalar(itemAPI(C_Item.GetItemCount,id,false,includeUses,false,false),"number")
end

local function stock(id)
    if counts[id] == nil then
        counts[id] = itemCount(id,false) or false
    end
    return counts[id]
end

-- The Forever item API sums actual charges across matching bag instances with includeUses.
-- Keep physical counts separate: availability, priority and item bindings use those counts.
local function readUses(id)
    local count = counts[id]
    if count and count > 0 and uses[id] == nil then
        local total = itemCount(id,true)
        uses[id] = total and total >= count and total == math.floor(total) and total or false
        if not ns.preview and uses[id] and total > count then observedMultiUse[id] = true end
    end
    return uses[id]
end

local function displayStock(row)
    local first = row.first or (row.packed and row.recommended)
    row.stacks = first and (readUses(first) or counts[first]) or 0
    if row.second then readUses(row.second) end
end

function core.chargeStock(id)
    return D.multiUse[id] or observedMultiUse[id] or uses[id] == false, uses[id]
end

local function readItem(id)
    local name, _, quality, _, required = itemAPI(C_Item.GetItemInfo, id)
    name, required = scalar(name, "string"), scalar(required, "number")
    if name and required then
        local icon = itemAPI(C_Item.GetItemIconByID, id)
        metadata[id] = {name=name, required=required, quality=scalar(quality,"number"), icon=scalar(icon,"number") or scalar(icon,"string")}
        missingIcons[id] = not metadata[id].icon or nil
        return metadata[id]
    end
end

local function itemData(id)
    if metadata[id] then return metadata[id] end
    if pending[id] or failed[id] then return end
    local item = readItem(id)
    if item then return item end
    pending[id] = true
    itemAPI(C_Item.RequestLoadItemDataByID, id)
end

local function usable(id,slot)
    local mask=slot and ns.recommendations.weaponMasks[id]
    if mask then
        local sub=weapons[slot]
        if not sub or sub<0 or math.floor(mask/2^sub)%2~=1 then return false end
    end
    if ns.recommendations.phase[id]=="blocked" then return false end
    local allowed = classLimits[id]
    if not allowed then return true end
    local match = false
    for _,v in ipairs(allowed) do if classIDs[class]==v then match=true; break end end
    if not match then return false end
    if class=="DRUID" then
        local power = playerPower()
        if id==7676 then return power==3 end
        if id==13442 or id==5633 or id==5631 then return power==1 end
    end
    return true
end

-- Deduplicate recommendations by stat gain. Buff exclusivity is tracked separately.
local function statPriority(stat)
    if stat==53 then return role=="ranged" and 1 or 0 end
    if stat==4 and role=="ranged" then return 0 end
    if stat==staminaStat then return (role=="tank" or role=="tankcaster") and 1 or 0.2 end
    local entry=profile and profile[stat]
    if entry then return (128-entry%128)/128 end
    return 0
end

local function coveredAmount(id,stat,covered,renew)
    local amount=covered[stat] or 0
    if renew and topSource[stat]==renew and amount==(activeCoverage[stat] or 0) then
        amount=secondAmount[stat] or 0
    end
    if classAmounts[stat] and classOverlap[id] and classOverlap[id][stat] then
        return math.max(amount,classAmounts[stat])
    end
    return amount
end

local function addsRecommendation(id,covered,renew)
    local amounts=recommendationStats[id]
    if not amounts then return true end
    for stat,amount in pairs(amounts) do
        if statPriority(stat)>0 and amount>coveredAmount(id,stat,covered,renew) then return true end
    end
    return false
end

-- Rank equal-tier crit elixirs by remaining benefit after class buffs, preserving preset order on ties.
local function needsCritRanking()
    for _,stat in ipairs(critComponents) do
        if activeCoverage[stat] or classAmounts[stat] then return true end
    end
    return false
end

local function remainingScore(id,covered)
    local score=0
    for stat,amount in pairs(recommendationStats[id]) do
        score=score+statPriority(stat)*math.max(0,amount-coveredAmount(id,stat,covered,nil))/statMax[stat]
    end
    return score
end

local function enabled(row,id)
    if row.cfg.exclusive=="rum" then
        local active=groupEffects.rum
        -- Keep only the matching refresh action, even after the last drink is consumed.
        if active and itemAura[id]~=active.spell then return false end
        if id==18284 and not active and not profile[27] and (stock(id) or 0)==0 then return false end
    end
    local category=ns.displayClass(row.cfg,role,row.displayRules,id,profileID)
    if category=="showCombat" and (options.combatSubset=="burst" or options.combatSubset=="emergency")
        and options.combatSubset~=row.cfg.kind then return false end
    return category=="core" or options[category]==true
end

local function natural(id)
    return id and id>=274273 and id<=274276
end

local function choose(row,covered,preferredAura,reorder,occupied)
    local list,slot=row.list,row.cfg.slot
    local first, second, unknown, matching, packed
    local best,backup=-1,-1
    for _,id in ipairs(list) do
        local renew=preferredAura and itemAura[id]==preferredAura and preferredAura
        if enabled(row,id) and not (occupied and occupied[ns.recommendations.groups[id]]) and (not covered or addsRecommendation(id,covered,renew)) and usable(id,slot) then
            local count = stock(id)
            if count == false then
                unknown = true
            elseif count > 0 then
                local item = itemData(id)
                if not item then
                    unknown = true
                elseif item.required <= level then
                    if natural(id) and not regional and options.regionalMode~=2 then
                        if options.showMissing and not packed then packed=id end
                    elseif preferredAura and itemAura[id]==preferredAura and not matching then
                        matching=id
                    elseif reorder then
                        local score=remainingScore(id,covered)
                        if score>best then
                            second,backup,first,best=first,best,id,score
                        elseif score>backup then
                            second,backup=id,score
                        end
                    elseif not first then
                        first=id
                    elseif not second then
                        second=id
                    end
                    if matching and first and not reorder then return matching,first end
                    if second and not preferredAura and not reorder then break end
                end
            end
        end
    end
    if matching then return matching,first end
    if first or unknown or row.cfg.carriedOnly or not options.showMissing then return first,second end
    if packed then return nil,nil,packed end
    local shopping,shoppingScore=nil,-1
    -- Keep shopping suggestions separate from stock so missing items never become click actions.
    for _,id in ipairs(list) do
        local source=supplemental[id]
        -- Quest requirements apply only to acquisition hints.
        if (not natural(id) or stock(id)==0) and enabled(row,id) and not (occupied and occupied[ns.recommendations.groups[id]]) and (not source or level>=source.obtainLevel)
            and (not covered or addsRecommendation(id,covered)) and usable(id,slot) then
            local item=itemData(id)
            if not item then return nil,nil,shopping end
            if item.required<=level then
                if not reorder then return nil,nil,item.icon and id or nil end
                local score=remainingScore(id,covered)
                if item.icon and score>shoppingScore then shopping,shoppingScore=id,score end
            end
        end
    end
    return nil,nil,shopping
end

-- Collect other candidates on hover; the action bindings determine what each click uses.
function core.eachAlternative(row,visit)
    if not row.list then return end
    local stone=row.elementalAlternative
    if stone then visit(stone,metadata[stone].name,stock(stone)) end
    for _,id in ipairs(row.list) do
        if id~=row.first and id~=row.second and id~=row.recommended and enabled(row,id)
            and usable(id,row.cfg.slot) and addsRecommendation(id,activeCoverage) then
            local count=stock(id)
            if count and (count>0 or row.cfg.index==6 or (options.showMissing and not row.cfg.carriedOnly and (not supplemental[id] or level>=supplemental[id].obtainLevel))) then
                local item=itemData(id)
                if item and item.required<=level then visit(id,item.name,count) end
            end
        end
    end
end

local function playerClass(unit)
    local _, token = UnitClass(unit)
    return scalar(token, "string")
end

local waitingWeapons = {}
local function weaponType(slot)
    waitingWeapons[slot] = nil
    if ns.preview then return ns.preview.weapons[slot] end
    local link = scalar(GetInventoryItemLink("player", slot), "string")
    if link then
        local _, _, _, _, _, kind, sub = itemAPI(C_Item.GetItemInfoInstant, link)
        kind = scalar(kind, "number")
        if kind then
            if kind == 2 and readable(sub) and sub ~= 20 then return scalar(sub,"number") or -1 end
            return
        end
    end
    if GetInventoryItemID then
        waitingWeapons[slot] = scalar(itemAPI(GetInventoryItemID,"player",slot),"number")
    end
end

-- Prefer verified Hyjal map IDs and fall back to zone names when instances lack map data.
local function inRegion()
    if GetInstanceInfo then
        local _,instanceType,_,_,_,_,_,mapID=GetInstanceInfo()
        mapID=scalar(mapID,"number")
        if mapID==2981 or mapID==3052 then return true end
        instanceType=scalar(instanceType,"string")
        if mapID==534 or (mapID and mapID>0 and (instanceType=="raid" or instanceType=="party")) then return false end
    end
    local map = C_Map and C_Map.GetBestMapForUnit and scalar(C_Map.GetBestMapForUnit("player"), "number")
    for _ = 1, 8 do
        if map == 2482 then return true end
        if not map or map == 0 or not C_Map.GetMapInfo then break end
        local info = record(C_Map.GetMapInfo(map))
        map = info and scalar(info.parentMapID, "number")
    end
    local info = C_Map and C_Map.GetMapInfo and record(C_Map.GetMapInfo(2482))
    local nativeName = info and scalar(info.name,"string")
    local real = GetRealZoneText and scalar(GetRealZoneText(),"string")
    local zone = GetZoneText and scalar(GetZoneText(),"string")
    return regionalNames[real] or regionalNames[zone] or (nativeName and (nativeName==real or nativeName==zone))
end
-- Camelot character-sheet skill lines; a missing weapon or restricted field leaves the guide order intact.
local skillLines={[0]=44,[1]=172,[2]=45,[3]=46,[4]=54,[5]=160,[6]=229,[7]=43,[8]=55,[10]=136,[13]=162,[15]=173,[16]=176,[18]=226}
local function handGap(slot,target,rating,modifier)
    if not (C_SkillInfo and C_SkillInfo.GetSkillLineInfoByID and GetInventoryItemID and C_Item.GetItemInfoInstant) then return end
    local id=scalar(GetInventoryItemID("player",slot),"number")
    if not id then return end
    local _,_,_,_,_,kind,sub=C_Item.GetItemInfoInstant(id)
    local line=scalar(kind,"number")==2 and skillLines[scalar(sub,"number")]
    local info=line and record(C_SkillInfo.GetSkillLineInfoByID(line))
    local skill=info and scalar(info.rank,"number")
    local bonus=info and scalar(info.modifier,"number")
    if not skill or not bonus or not modifier then return end
    local flat=scalar(modifier(),"number")
    if not flat then return end
    local diff=target*5-skill-bonus
    return 5+diff*(diff>10 and 0.2 or 0.1)-rating-flat
end

local function hitGain()
    if ns.preview or InCombatLockdown() or effectUnknown or partialEffects or not (UnitCanAttack and UnitIsPlayer and GetCombatRatingBonus)
        or scalar(UnitCanAttack("player","target"),"boolean")~=true or scalar(UnitIsPlayer("target"),"boolean")~=false then return end
    local target=scalar(UnitLevel("target"),"number")
    if target==-1 and level==60 then target=63 end
    if not target or target<1 then return end
    local gap
    if role=="caster" and CR_HIT_SPELL and GetSpellHitModifier then
        local rating=scalar(GetCombatRatingBonus(CR_HIT_SPELL),"number")
        local flat=scalar(GetSpellHitModifier(),"number")
        local diff=target-level
        if rating and flat then gap=(diff>=3 and 17 or math.max(0,4+diff))-rating-flat end
    elseif role=="ranged" and CR_HIT_RANGED then
        local rating=scalar(GetCombatRatingBonus(CR_HIT_RANGED),"number")
        if rating then gap=handGap(18,target,rating,GetRangedHitModifier) end
    elseif role=="melee" and class=="ROGUE" and CR_HIT_MELEE then
        local rating=scalar(GetCombatRatingBonus(CR_HIT_MELEE),"number")
        if rating then
            gap=handGap(16,target,rating,GetHitModifier)
            if weapons[17] then
                local off=handGap(17,target,rating,GetOffhandHitModifier)
                if not gap or not off then return end
                gap=math.max(gap,off)+19
            end
        end
    end
    if gap then
        if regional and effects[6] and effects[6].spell==1293740 then gap=gap+2 end
        return math.max(0,math.min(2,gap))
    end
end

local function flaskRules(rules,planID)
    if not rules then
        -- Manual roles may differ from the active tree. Equivalent plans use a stable representative.
        local representative
        for key,id in pairs(profileIDs) do
            if id==planID and (not representative or key<representative) then representative=key end
        end
        local rows=ns.recommendations.profiles[representative]
        rules=rows and rows[6]
    end
    return rules
end

local function flaskList(row)
    local rules=flaskRules(row.displayRules,profileID)
    row.hitGain=hitGain()
    row.inFlaskRegion=regional==true
    local order={}
    local capped
    for _,id in ipairs(rules and rules.order or row.list or {}) do
        if not natural(id) or options.regionalMode~=3 then
            if id==274273 and row.hitGain==0 then capped=id else order[#order+1]=id end
        end
    end
    if capped then order[#order+1]=capped end
    return order
end

local function itemList(rules,entry)
    return rules and ((level==60 and rules.measured) or rules.order) or entry and lists[math.floor(entry/128)]
end

-- Resolve a shopping filter without changing the live panel's role or bindings.
function core.shoppingPreset(mode)
    return class,tree,overrideRole[mode] or automaticRole
end

function core.eachProfileItem(mode,visit)
    local _,_,selected=core.shoppingPreset(mode)
    local planID,rules=profileFor(selected)
    local plan=plans[planID]
    if not plan or ns.preview then return end
    for index,cfg in ipairs(D.database) do
        if cfg.mode~="buff" and eligible(cfg,selected) then
            local rule=rules and rules[index]
            local list=itemList(mode==1 and rule,plan[index])
            if index==6 then
                local flask=flaskRules(rule,planID)
                list=flask and flask.order or list
            end
            for _,id in ipairs(list or {}) do
                if usable(id,cfg.slot) and (not natural(id) or options.regionalMode~=3) then visit(id) end
            end
        end
    end
end

local function evaluate(row)
    if debugEnabled then stats.evaluations = stats.evaluations + 1 end
    local cfg=row.cfg
    local entry=profile and profile[cfg.index]
    row.rules=specRows and specRows[cfg.index]
    row.displayRules=displayRules and displayRules[cfg.index]
    row.list=itemList(row.rules,entry)
    if cfg.index==6 then row.list=flaskList(row) end
    row.priority=entry and entry%128 or 99
    row.offer,row.alt,row.purchase,row.effect,row.reason=nil,nil,nil,nil,nil
    local allowed=eligible(cfg,role)
    row.activeCoat,row.coatItem,row.packed=nil,nil,nil
    -- Only offer chili to shadow priests when carried or already active.
    if cfg.index==51 and role=="caster" then
        local count=stock(12217)
        allowed=allowed and (effects[51]~=nil or (count and count>0))
    end
    local support=D.chiliSupport[profileID]
    if support and support[cfg.index] then
        local chili=stock(12217)
        allowed=allowed and (effects[51]~=nil or (chili and chili>0))
    end
    row.available=allowed
    if cfg.mode~="buff" then
        local groupEffect=groupEffects[cfg.exclusive]
        local effect=effects[cfg.index] or (cfg.kind=="food" and foodEffect)
        if cfg.index==4 and role=="ranged" and effect and not auraIndex[effect.spell].stats[53] then effect=nil end
        if groupEffect and (effect~=groupEffect) then effect=nil end
        local effectItem
        if effect and row.list then
            for _,id in ipairs(row.list) do
                if itemAura[id]==effect.spell then effectItem=id; break end
            end
        end
        row.effectItem=effectItem
        if effect and allowed and enabled(row,effectItem) and (entry or cfg.kind=="flask") then
            row.effect=effect
            row.reason=effect.external and L.zanza
                or (cfg.kind=="food" and L.fed or L.active)
        end
        -- Resolve the active buff separately from items available for use.
        if allowed and (entry or row.rules) and (not groupEffect or row.effect==groupEffect) and not (effect and effect.external) then
            row.offer,row.alt,row.purchase=choose(row,nil,row.effect and row.effect.spell,nil,nil)
            if cfg.exclusive=="rum" and row.effect then row.purchase=nil end
            if natural(row.purchase) and (stock(row.purchase) or 0)>0 then
                row.packed=true
                row.reason=row.reason or L.flaskPacked
            end
            if cfg.slot then
                local coat,item=ns.matchingCoating(row)
                if item then row.activeCoat,row.coatItem=coat,item end
            end
            if row.activeCoat then row.purchase=nil end
        end
        row.available=row.activeCoat~=nil or row.effect~=nil or row.offer~=nil or row.purchase~=nil
    end
    row.detected=row.effect
    row.ready=true
end

local function coverItem(id,covered)
    local amounts=recommendationStats[id]
    if not amounts then return end
    for index,amount in pairs(amounts) do covered[index]=math.max(covered[index] or 0,amount) end
end

-- Group ordinary elixirs by stat and resolve exclusive groups separately.
local function resolve()
    local winners,scores,covered={},{},{}
    for index,amount in pairs(activeCoverage) do covered[index]=amount end
    local owners={}
    for _,index in ipairs(planOrder[profileID] or {}) do
        local row=core.rows[index]
        local effect=row and row.detected
        if effect then
            local owner=owners[effect]
            if not owner or (itemAura[row.offer]==effect.spell and itemAura[owner.offer]~=effect.spell) then
                owners[effect]=row
            end
        end
    end
    local occupied={}
    for _,index in ipairs(planOrder[profileID] or {}) do
        local row=core.rows[index]
        if row then
            row.effect=owners[row.detected]==row and row.detected or nil
            row.selected,row.alternative,row.shopping=row.offer,row.alt,row.purchase
            local renew=row.effect and row.effect.spell
            local reorder=index==20 or (index==critStat and needsCritRanking())
            if occupied[ns.recommendations.groups[row.offer]] or occupied[ns.recommendations.groups[row.alt]]
                or (reorder and (row.offer or row.purchase)) or (row.offer and not addsRecommendation(row.offer,covered,itemAura[row.offer]==renew and renew))
                or (row.alt and not addsRecommendation(row.alt,covered,itemAura[row.alt]==renew and renew)) then
                row.selected,row.alternative,row.shopping=choose(row,covered,renew,reorder,occupied)
            end
            local group=ns.recommendations.groups[row.selected]
            if group then occupied[group]=true end
            if row.selected and not row.effect then coverItem(row.selected,covered) end
        end
    end
    for _,index in ipairs(planOrder[profileID] or {}) do
        local row=core.rows[index]
        if row and row.shopping and not row.effect then
            if occupied[ns.recommendations.groups[row.shopping]] or not addsRecommendation(row.shopping,covered) then
                local _,_,fallback=choose(row,covered,nil,index==20 or (index==critStat and needsCritRanking()),occupied)
                row.shopping=fallback
            end
            local group=ns.recommendations.groups[row.shopping]
            if group then occupied[group]=true end
            coverItem(row.shopping,covered)
        end
    end
    for _,row in pairs(core.rows) do
        local effect=row.effect
        row.group=row.cfg.imbue and ("imbue"..row.cfg.slot) or row.cfg.exclusive or (effect and effect.spell)
        if row.available and row.group then
            local score=row.priority+((effect or row.activeCoat) and 0 or row.offer and 1000 or 2000)
            if row.cfg.slot and not effect and not row.activeCoat and row.rules then
                local pick=row.offer or row.purchase
                if row.rules.tiers[pick]=="Preset" then score=score-128 end
            end
            local g=row.group
            if not winners[g] or score<scores[g] or (score==scores[g] and row.cfg.index<winners[g].cfg.index) then
                winners[g],scores[g]=row,score
            end
        end
    end
    for _,row in pairs(core.rows) do
        local show=row.available and (not row.group or winners[row.group]==row)
        local first,second,purchase=row.offer,row.alt,row.purchase
        if row.cfg.kind=="long" then
            first,second,purchase=row.selected,row.alternative,row.shopping
            if not row.effect then show=show and (first~=nil or purchase~=nil) end
        end
        first,second,purchase=show and first or nil,show and second or nil,show and purchase or nil
        -- The elemental stone competes for the same hand, but has its own list and enchant timer.
        -- Reuse that row's eligibility checks without replacing an existing binding.
        row.elementalAlternative=nil
        if show and row.cfg.kind=="coat" and not row.cfg.imbue and row.cfg.label~="elemental"
            and (role=="melee" or role=="tank" or role=="tankcaster") then
            local stone=core.rows[row.cfg.slot==16 and 17 or 18]
            if first and not second and stone.offer then
                second=stone.offer
            else
                row.elementalAlternative=stone.offer or stone.purchase
            end
        end
        row.category=ns.displayClass(row.cfg,role,row.displayRules,(row.effect and row.effectItem) or first or purchase,profileID)
        row.show,row.first,row.second,row.recommended=show,first,second,purchase
        local tracksBuff=row.cfg.kind=="long" or row.cfg.kind=="food" or row.cfg.kind=="flask"
            or row.cfg.kind=="special" or row.cfg.tracksEffect
        row.missing=purchase~=nil and not row.packed and not row.effect and not first and not (tracksBuff and (effectUnknown or partialEffects))
        local item,effect=(row.coatItem and itemData(row.coatItem)) or metadata[first or purchase],row.effect
        row.name=effect and (effect.name or L.known:format(effect.spell)) or item and item.name or L[row.cfg.label]
        row.icon=effect and (effect.icon or row.cfg.icon or 134400) or item and item.icon or row.cfg.icon or 134400
        displayStock(row)
    end
end

local routing = {
    PLAYER_ENTERING_WORLD="world", GROUP_ROSTER_UPDATE="roster", BAG_UPDATE_DELAYED="bag", ITEM_COUNT_CHANGED="bag",
    PLAYER_REGEN_DISABLED="lock", PLAYER_LEVEL_UP="level", PLAYER_EQUIPMENT_CHANGED="weapon", PLAYER_REGEN_ENABLED="regen",
    TRAIT_CONFIG_UPDATED="talent", PLAYER_TALENT_UPDATE="talent", ACTIVE_TALENT_GROUP_CHANGED="talent",
    UPDATE_SHAPESHIFT_FORM="form", UNIT_AURA="form", UNIT_DISPLAYPOWER="form",
    PLAYER_TARGET_CHANGED="flask", COMBAT_RATING_UPDATE="flask", UNIT_STATS="flask", SKILL_LINES_CHANGED="flask",
    ZONE_CHANGED="zone", ZONE_CHANGED_INDOORS="zone", ZONE_CHANGED_NEW_AREA="zone",
    GET_ITEM_INFO_RECEIVED="info", WEAPON_ENCHANT_CHANGED="enchant", WEAPON_SLOT_CHANGED="enchant"
}
-- Register additional Forever events only when the client supports them.
if C_EventUtils and C_EventUtils.IsEventValid then
    routing.ACTIVE_COMBAT_CONFIG_CHANGED = "talent"
    routing.PLAYER_SPECIALIZATION_CHANGED = "talent"
end


core.routing = routing
local wasInRaid

function core.collect(name, arg, success)
    local flag = routing[name]
    if ns.preview and flag~="info" and flag~="regen" and flag~="lock" then return end
    if flag=="roster" then
        -- Roster changes are frequent. Only crossing the raid boundary changes visibility.
        if not ns.config.hideOutsideRaid or wasInRaid==(not not IsInRaid()) then return end
        if not wasInRaid then core.dirty.effects,core.dirty.enchant=true,true end
        return true
    end
    if name=="UNIT_STATS" and scalar(arg,"string")~="player" then return end
    if name == "ITEM_COUNT_CHANGED" then
        local id = scalar(arg,"number")
        if id and counts[id] == nil then return end
    end
    if name == "PLAYER_SPECIALIZATION_CHANGED" and readable(arg) and arg and arg ~= "player" then return end
    if name == "UNIT_AURA" then
        if auraLocked() then
            restricted.effects=true
            if class=="PRIEST" then restricted.form=true end
            if effectUnknown then return end
            core.dirty.effects=true
            return true
        end
        local effect = restricted.effects or effectEvent(success)
        restricted.effects=nil
        if effect then core.dirty.effects = true end
        local form=restricted.form or affectsShadow(success)
        restricted.form=nil
        if not form then
            return effect
        end
    end
    if name == "PLAYER_ENTERING_WORLD" and class and scalar(arg,"boolean") == false
        and scalar(success,"boolean") == false then flag = "zone"; core.dirty.form = true end
    if name == "UNIT_DISPLAYPOWER" and class ~= "DRUID" then return end
    if flag == "info" then
        local id = scalar(arg,"number")
        if not id then return end
        local tracked = pending[id] or missingIcons[id]
        for slot = 16, 17 do
            if waitingWeapons[slot] == id then core.dirty[slot] = true; tracked = true end
        end
        if not tracked then return end
        if pending[id] or missingIcons[id] then
            core.dirty.loaded = core.dirty.loaded or {}
            core.dirty.loaded[id] = scalar(success,"boolean") ~= false
        end
    elseif flag == "weapon" then
        local slot = scalar(arg,"number")
        core.dirty.flask=true
        if slot and slot ~= 16 and slot ~= 17 then return true end
        if slot then core.dirty[slot] = true else core.dirty.weapon = true end
    elseif flag == "level" then
        core.dirty.newLevel = scalar(arg,"number")
    end
    if flag ~= "weapon" and flag ~= "info" then core.dirty[flag] = true end
    return true
end

local function usesReceivedItem(list, loaded)
    if not loaded or not list then return false end
    for _, id in ipairs(list) do if loaded[id] ~= nil then return true end end
    return false
end

function core.update(adapter)
    local cfg = ns.preview and ns.preview.options or adapter.settings()
    wasInRaid=cfg.hideOutsideRaid and not not IsInRaid() or false
    local d = core.dirty
    core.dirty = {}
    local previousLanguage = L
    L = adapter.locale()
    local languageChanged = previousLanguage ~= L
    if ns.preview and languageChanged then ns.refreshPreviewLanguage() end
    local optionsChanged = d.config
    options = cfg
    core.taintLog = cfg.taintDiagnostics
    debugEnabled = cfg.performanceDebug == true
    local start = timedStart()
    if debugEnabled then stats.refresh = stats.refresh + 1 end
    if d.regen then
        d.effects=true
        for flag in pairs(restricted) do d[flag] = true end
        if restricted.bag then wipe(pending); wipe(metadata); wipe(missingIcons) end
        wipe(restricted)
    end
    if d.world then
        domain = "world"
        class = ns.preview and ns.preview.class or playerClass("player")
        wipe(pending)
        wipe(metadata)
        wipe(missingIcons)
    end
    domain = "bag"
    if d.world or d.bag or d.enchant or d.regen then wipe(uses) end
    if d.world then wipe(counts); wipe(failed)
    elseif d.bag then
        local changed = next(failed) or next(pending) or next(missingIcons) or d.regen
        local partial=not changed and {} or nil
        wipe(failed)
        -- Recount only items inspected by the previous priority calculation.
        for id,before in pairs(counts) do
            local count=itemCount(id,false) or false
            counts[id]=count
            if (count==false)~=(before==false) or ((count or 0)>0)~= ((before or 0)>0) then
                changed=true
                if partial then partial[id]=true end
            end
        end
        if changed then d.bagItems=partial end
        if not changed then
            d.bag=nil
            if not next(d) and not languageChanged and not optionsChanged then
                for _,row in pairs(core.rows) do
                    if row.show then
                        displayStock(row)
                    end
                end
                domain=nil
                timedEnd(start)
                return
            end
        end
    end
    for id, success in pairs(d.loaded or {}) do
        pending[id] = nil
        if not success or not readItem(id) then failed[id] = true end
    end
    if d.bag then
        for id in pairs(missingIcons) do if not (d.loaded and d.loaded[id] ~= nil) then readItem(id) end end
        for id in pairs(pending) do if readItem(id) then pending[id] = nil end end
    end
    domain = "talent"
    if d.world or d.talent then tree = talentTree() end
    local previousRole,previousProfile = role,profile
    domain = "form"
    if d.world or d.talent or d.form or optionsChanged then role = currentRole() end
    if d.world or d.talent or d.form or optionsChanged then profile=currentProfile() end
    if previousProfile~=profile or optionsChanged then wipe(counts) end
    domain = "level"
    if d.world or d.level then level = ns.preview and 60 or d.newLevel or scalar(UnitLevel("player"),"number") or 1 end
    domain = "zone"
    if d.world or d.zone then regional = not ns.preview and inRegion() end
    domain = "weapon"
    for slot = 16, 17 do
        if d.world or d.weapon or d[slot] then weapons[slot] = weaponType(slot) end
        if d.world or d.weapon or d[slot] or d.enchant or d.lock or d.regen then
            core.coatings[slot] = ns.readCoating(slot, core.coatings[slot])
        end
    end

    domain = "effects"
    if d.lock then d.effects=true end
    if d.world or d.effects then refreshEffects() end
    domain = "bag"
    local all = languageChanged or d.world or d.talent or optionsChanged or previousRole ~= role
    for _, row in pairs(core.rows) do
        local rule = row.cfg
        local needs = not row.ready or all or ((d.level or (d.bag and (not d.bagItems or usesReceivedItem(row.list,d.bagItems)))) and rule.mode ~= "buff")
            or (d.bag and rule.index==51)
            or (d.bag and D.chiliSupport[profileID] and D.chiliSupport[profileID][rule.index])
            or (d.form and rule.kind=="burst") or (d.effects and (rule.kind=="food" or rule.kind=="long" or rule.kind=="special" or rule.kind=="flask" or (rule.kind=="burst" and rule.tracksEffect)))
            or (rule.index==6 and (d.zone or d.flask or d.weapon or d[16] or d[17]))
            or (rule.slot and (d.weapon or d[rule.slot] or d.enchant or d.regen or d.lock)) or usesReceivedItem(row.list,d.loaded)
        if needs then evaluate(row) end
    end
    resolve()
    if d.world and not ns.preview then ns.previewDisarmed=nil end
    domain = nil
    timedEnd(start)
end


for index, rule in ipairs(D.database) do
    core.rows[index] = {cfg = rule, key = rule.label .. index}
end
core.coatings = {}
core.metadata, core.counts = metadata, counts
core.readable, core.scalar, core.record = readable, scalar, record
function core.partial()
    return effectUnknown or partialEffects
end
function core.resetInputs()
    core.dirty={world=true}
    wipe(restricted)
    shadowPresent,shadowInstance=nil,nil
    wipe(core.coatings)
end

function core.preset()
    return class, tree, role
end

-- Return numeric gains for both hosts to format.
function core.gains(id, effect)
    local result = {}
    if not recommendationStats[id] or (effect and itemAura[id]==effect.spell) then return result end
    for stat,amount in pairs(recommendationStats[id]) do
        if statPriority(stat)>0 then
            local previous = coveredAmount(id,stat,activeCoverage)
            result[stat] = {previous=previous, amount=amount, delta=math.max(0,amount-previous)}
        end
    end
    return result
end
