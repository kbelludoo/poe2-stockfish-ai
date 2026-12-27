-- Stockfish PoE 2 — Ponte auxiliar Lua carregada dentro do PobLuaHost (PoB2 headless).
-- NAO modifica nenhum arquivo da instalacao do PoB2 nem bridge.lua.
-- Expoe global sf_dispatch(json_text) com:
--   - sf_dump_catalog : exporta arvore real (latestTreeVersion), gemas, suportes, bases e uniques
--   - sf_eval_build   : avalia XML no motor real CalcOffence/CalcDefence e gera exportCode

local json = require "dkjson"

local function safe_num(v)
	if type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge then
		return v
	end
	return 0
end

local function b64url_encode(data)
	local b = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_'
	return ((data:gsub('.', function(x)
		local r, bin = '', x:byte()
		for i = 8, 1, -1 do
			r = r .. (bin % 2 ^ i - bin % 2 ^ (i - 1) > 0 and '1' or '0')
		end
		return r
	end) .. '0000'):gsub('%d%d%d?%d?%d?%d?', function(x)
		if #x < 6 then return '' end
		local c = 0
		for i = 1, 6 do
			c = c + (x:sub(i, i) == '1' and 2 ^ (6 - i) or 0)
		end
		return b:sub(c + 1, c + 1)
	end) .. ({ '', '==', '=' })[#data % 3 + 1]):gsub('=', '')
end

local function get_tree_obj()
	local m = __mainObject__ and __mainObject__.main
	if not m then return nil, "none" end
	local tv = latestTreeVersion or "0_1"
	local t = m.tree and m.tree[tv]
	if not t and build and build.spec and build.spec.tree then
		t = build.spec.tree
		tv = build.spec.treeVersion or tv
	end
	if not t and m.tree then
		for k, v in pairs(m.tree) do
			if type(v) == "table" and v.nodes then
				t = v
				tv = tostring(k)
				break
			end
		end
	end
	return t, tv
end

local function to_id_list(tbl)
	local out = {}
	if type(tbl) == "table" then
		for _, v in ipairs(tbl) do
			local n = tonumber(v)
			if n then out[#out + 1] = n end
		end
	end
	return out
end

local function copy_tags(tags)
	local out = {}
	if type(tags) == "table" then
		for k, v in pairs(tags) do
			if v == true then out[#out + 1] = tostring(k) end
		end
	end
	table.sort(out)
	return out
end

local function dump_catalog()
	local tree, tv = get_tree_obj()
	if not tree or not tree.nodes then
		return { ok = false, error = "PoB2 tree nao encontrada" }
	end

	-- Classes (PoB2 XML usa classId 0-based)
	local classes_out = {}
	if type(tree.classes) == "table" then
		for idx, cls in pairs(tree.classes) do
			if type(cls) == "table" and cls.name then
				local cid = tonumber(idx) or 0
				-- Em PoB2 tree.classes pode ser 0-based ou 1-based; normalizar abaixo se tiver [0]
				local ascs = {}
				if type(cls.ascendancies) == "table" then
					for aidx, asc in pairs(cls.ascendancies) do
						if type(asc) == "table" and asc.name then
							local aStart = nil
							if asc.startNodeId then aStart = tonumber(asc.startNodeId) end
							ascs[#ascs + 1] = {
								id = tonumber(aidx) or 0,
								name = tostring(asc.name),
								startNodeId = aStart or 0,
							}
						end
					end
				end
				table.sort(ascs, function(a, b) return a.id < b.id end)
				classes_out[#classes_out + 1] = {
					id = cid,
					name = tostring(cls.name),
					startNodeId = tonumber(cls.startNodeId) or 0,
					ascendancies = ascs,
				}
			end
		end
	end
	table.sort(classes_out, function(a, b) return a.id < b.id end)

	-- Descobrir startNodeId / ascendClassStart se faltarem no objeto class
	local class_start_by_name = {}
	local asc_start_by_name = {}
	for nid, node in pairs(tree.nodes) do
		if type(node) == "table" then
			local id = tonumber(node.id) or tonumber(nid)
			if id then
				if node.type == "ClassStart" and node.classesStart then
					for _, cname in ipairs(node.classesStart) do
						class_start_by_name[tostring(cname)] = id
					end
				end
				if node.type == "AscendClassStart" and node.ascendancyName then
					asc_start_by_name[tostring(node.ascendancyName)] = id
				end
			end
		end
	end
	for _, cls in ipairs(classes_out) do
		if cls.startNodeId == 0 and class_start_by_name[cls.name] then
			cls.startNodeId = class_start_by_name[cls.name]
		end
		for _, asc in ipairs(cls.ascendancies) do
			if asc.startNodeId == 0 and asc_start_by_name[asc.name] then
				asc.startNodeId = asc_start_by_name[asc.name]
			end
		end
	end

	-- Nos + adjacencia bidirecional
	local adj = {}
	local nodes_meta = {}
	local function add_edge(a, b)
		if not a or not b or a == b then return end
		adj[a] = adj[a] or {}
		adj[a][b] = true
		adj[b] = adj[b] or {}
		adj[b][a] = true
	end

	for nid, node in pairs(tree.nodes) do
		local id = tonumber(node.id) or tonumber(nid)
		if id and type(node) == "table" then
			if type(node.linkedId) == "table" then
				for _, lid in ipairs(node.linkedId) do
					local ln = tonumber(lid)
					if ln then add_edge(id, ln) end
				end
			end
			if type(node.out) == "table" then
				for _, lid in ipairs(node.out) do
					local ln = tonumber(lid)
					if ln then add_edge(id, ln) end
				end
			end
			if type(node["in"]) == "table" then
				for _, lid in ipairs(node["in"]) do
					local ln = tonumber(lid)
					if ln then add_edge(id, ln) end
				end
			end
			if type(node.linked) == "table" then
				for _, lnode in ipairs(node.linked) do
					local ln = type(lnode) == "table" and tonumber(lnode.id) or tonumber(lnode)
					if ln then add_edge(id, ln) end
				end
			end
			nodes_meta[id] = node
		end
	end

	local nodes_out = {}
	for id, node in pairs(nodes_meta) do
		local ntype = tostring(node.type or "Normal")
		local sd = {}
		if type(node.sd) == "table" then
			for _, line in ipairs(node.sd) do
				if type(line) == "string" and #line > 0 then
					sd[#sd + 1] = line
				end
			end
		end
		local linked = {}
		if adj[id] then
			for lid, _ in pairs(adj[id]) do
				if nodes_meta[lid] then
					linked[#linked + 1] = lid
				end
			end
			table.sort(linked)
		end
		nodes_out[#nodes_out + 1] = {
			id = id,
			name = tostring(node.name or ""),
			type = ntype,
			ascendancyName = node.ascendancyName and tostring(node.ascendancyName) or "",
			isKeystone = (ntype == "Keystone") or (node.isKeystone == true),
			isNotable = (ntype == "Notable") or (node.isNotable == true),
			isJewelSocket = (ntype == "Socket") or (node.isJewelSocket == true),
			isAttribute = (node.isAttribute == true) or (node.name == "Attribute"),
			sd = sd,
			linked = linked,
		}
	end
	table.sort(nodes_out, function(a, b) return a.id < b.id end)

	-- Gemas ativas e suportes reais
	local active_skills = {}
	local support_gems = {}
	local seen_active = {}
	local seen_sup = {}
	local gems_tbl = data and data.gems or {}
	local skills_tbl = data and data.skills or {}

	for gemId, g in pairs(gems_tbl) do
		if type(g) == "table" and g.name and g.grantedEffectId then
			local tags = g.tags or {}
			local ge = skills_tbl[g.grantedEffectId]
			local is_sup = (tags.support == true) or (ge and ge.support == true) or (g.gemType == "Support")
			local is_active = (tags.grants_active_skill == true) or (ge and not ge.support)
			local tag_list = copy_tags(tags)
			local req_str = safe_num(g.reqStr)
			local req_dex = safe_num(g.reqDex)
			local req_int = safe_num(g.reqInt)
			local max_lvl = safe_num(g.naturalMaxLevel)
			if max_lvl <= 0 then max_lvl = 20 end
			local gem_req_lvl = 1
			if ge and type(ge.levels) == "table" then
				local min_lv = 999
				for _, lv_tbl in pairs(ge.levels) do
					if type(lv_tbl) == "table" and type(lv_tbl.levelRequirement) == "number" and lv_tbl.levelRequirement > 0 and lv_tbl.levelRequirement < min_lv then
						min_lv = lv_tbl.levelRequirement
					end
				end
				if min_lv < 999 then
					gem_req_lvl = min_lv
				end
			elseif type(g.reqLevel) == "number" and g.reqLevel > 0 then
				gem_req_lvl = g.reqLevel
			end
			if is_sup and not seen_sup[g.grantedEffectId] then
				seen_sup[g.grantedEffectId] = true
				local req_tags = {}
				if ge and type(ge.requireSkillTypes) == "table" then
					for _, st in ipairs(ge.requireSkillTypes) do
						req_tags[#req_tags + 1] = tostring(st)
					end
				end
				support_gems[#support_gems + 1] = {
					name = tostring(g.name),
					gemId = tostring(gemId),
					skillId = tostring(g.grantedEffectId),
					tagString = tostring(g.tagString or ""),
					tags = tag_list,
					reqStr = req_str,
					reqDex = req_dex,
					reqInt = req_int,
					reqLevel = gem_req_lvl,
					maxLevel = max_lvl,
					gemFamily = ge and ge.gemFamily and tostring(ge.gemFamily) or "",
					requireSkillTypes = req_tags,
				}
			elseif is_active and not is_sup and not seen_active[g.grantedEffectId] then
				-- Pula gemas de sistema/ocultas
				if not (ge and ge.hidden) then
					seen_active[g.grantedEffectId] = true
					local wtypes = {}
					if ge and type(ge.weaponTypes) == "table" then
						for wk, wv in pairs(ge.weaponTypes) do
							if wv then wtypes[#wtypes + 1] = tostring(wk) end
						end
						table.sort(wtypes)
					end
					local sub_ids = { g.grantedEffectId }
					if g.additionalGrantedEffectId1 and skills_tbl[g.additionalGrantedEffectId1] then
						sub_ids[#sub_ids + 1] = g.additionalGrantedEffectId1
					end
					if g.additionalGrantedEffectId2 and skills_tbl[g.additionalGrantedEffectId2] then
						sub_ids[#sub_ids + 1] = g.additionalGrantedEffectId2
					end
					local function inspect_effect(eff)
						if type(eff) ~= "table" then return false, 0 end
						local no_dmg = false
						local function check_stats(st)
							if type(st) == "table" then
								for _, sv in ipairs(st) do
									if sv == "base_deal_no_damage" then no_dmg = true end
								end
							end
						end
						check_stats(eff.stats)
						if type(eff.statSets) == "table" and eff.statSets[1] then
							check_stats(eff.statSets[1].stats)
						end
						local mult = 0
						if type(eff.levels) == "table" then
							local lv = eff.levels[20]
							if type(lv) == "table" and type(lv.baseMultiplier) == "number" then
								mult = lv.baseMultiplier
							else
								local best_lv = -1
								for k, v in pairs(eff.levels) do
									local kn = tonumber(k)
									if kn and kn <= 20 and kn > best_lv and type(v) == "table" and type(v.baseMultiplier) == "number" then
										best_lv = kn
										mult = v.baseMultiplier
									end
								end
							end
						end
						return (not no_dmg), mult
					end
					local best_sub_idx = 1
					local best_sub_id = tostring(g.grantedEffectId)
					local best_mult = 0
					local d1, m1 = inspect_effect(ge)
					if d1 then best_mult = m1 end
					if #sub_ids > 1 then
						for sidx = 1, #sub_ids do
							local se = skills_tbl[sub_ids[sidx]]
							local deals, smult = inspect_effect(se)
							if deals and ((not d1 and sidx > 1 and smult >= 0) or smult > best_mult) then
								if (not d1) or (smult > best_mult * 1.15) then
									best_sub_idx = sidx
									best_sub_id = tostring(sub_ids[sidx])
									best_mult = smult
									d1 = true
								end
							end
						end
					end
					local best_stat_set_idx = 1
					if ge and type(ge.statSets) == "table" and #ge.statSets > 1 then
						local function stat_set_no_dmg(ss)
							if type(ss) == "table" and type(ss.stats) == "table" then
								for _, sv in ipairs(ss.stats) do
									if sv == "base_deal_no_damage" then return true end
								end
							end
							return false
						end
						if stat_set_no_dmg(ge.statSets[1]) then
							for ssi = 2, #ge.statSets do
								if not stat_set_no_dmg(ge.statSets[ssi]) then
									best_stat_set_idx = ssi
									break
								end
							end
						end
					end
					active_skills[#active_skills + 1] = {
						name = tostring(g.name),
						gemId = tostring(gemId),
						skillId = tostring(g.grantedEffectId),
						gemType = tostring(g.gemType or ""),
						tagString = tostring(g.tagString or ""),
						tags = tag_list,
						reqStr = req_str,
						reqDex = req_dex,
						reqInt = req_int,
						reqLevel = gem_req_lvl,
						maxLevel = max_lvl,
						subSkillCount = #sub_ids,
						bestSubSkillIdx = best_sub_idx,
						bestSubSkillId = best_sub_id,
						bestStatSetIdx = best_stat_set_idx,
						baseMultiplierLv20 = best_mult,
						isMinion = (tags.minion == true) or (tags.persistent == true and tostring(g.name):find("Skelet") ~= nil),
						isSpell = (tags.spell == true),
						isAttack = (tags.attack == true),
						isChannel = (tags.channelling == true),
						isTotem = (tags.totem == true),
						isTrigger = (tags.trigger == true),
						isPersistent = (tags.persistent == true),
						weaponTypes = wtypes,
					}
				end
			end
		end
	end
	table.sort(active_skills, function(a, b) return a.name < b.name end)
	table.sort(support_gems, function(a, b) return a.name < b.name end)

	-- 100% das bases de item nao-ocultas do PoB2 1.0 (incluindo Jewel, Flask, Charm, Talisman, Sword, Axe, Claw, Dagger, Flail, etc.)
	local bases_out = {}
	local bases_tbl = data and data.itemBases or {}
	for bkey, b in pairs(bases_tbl) do
		local display_name = (type(b) == "table" and b.name) and tostring(b.name) or tostring(bkey)
		if type(b) == "table" and b.type and not b.hidden and not display_name:find("^Metadata/") then
			local req = b.req or {}
			local arm = b.armour or {}
			local wep = b.weapon or {}
			local pdps = 0
			if wep.PhysicalMin and wep.PhysicalMax and wep.AttackRateBase then
				pdps = ((wep.PhysicalMin + wep.PhysicalMax) * 0.5) * wep.AttackRateBase
			end
			bases_out[#bases_out + 1] = {
				name = display_name,
				type = tostring(b.type or ""),
				subType = tostring(b.subType or ""),
				reqLevel = safe_num(req.level),
				reqStr = safe_num(req.str),
				reqDex = safe_num(req.dex),
				reqInt = safe_num(req.int),
				armour = safe_num(arm.ArmourBaseMin or arm.ArmourBaseMax or arm.Armour),
				evasion = safe_num(arm.EvasionBaseMin or arm.EvasionBaseMax or arm.Evasion),
				es = safe_num(arm.EnergyShieldBaseMin or arm.EnergyShieldBaseMax or arm.EnergyShield),
				block = safe_num(arm.BlockChance),
				spirit = safe_num(b.implicit and tostring(b.implicit):match("(%d+) to Spirit") or 0),
				physDps = math.floor(pdps + 0.5),
				implicit = b.implicit and tostring(b.implicit) or "",
			}
		end
	end
	table.sort(bases_out, function(a, b)
		if a.type ~= b.type then return a.type < b.type end
		return a.reqLevel > b.reqLevel
	end)

	-- 100% dos Uniques reais do PoB2 1.0 (incluindo Unique Jewels, Unique Flasks, Unique Charms e Talismans!)
	local uniques_out = {}
	local slot_map = {
		["Helmet"] = "Helmet", ["Body Armour"] = "Body Armour", ["Gloves"] = "Gloves",
		["Boots"] = "Boots", ["Amulet"] = "Amulet", ["Ring"] = "Ring 1", ["Belt"] = "Belt",
		["Shield"] = "Weapon 2", ["Focus"] = "Weapon 2", ["Buckler"] = "Weapon 2", ["Quiver"] = "Weapon 2",
		["Sceptre"] = "Weapon 1", ["Wand"] = "Weapon 1", ["Staff"] = "Weapon 1", ["Talisman"] = "Weapon 1",
		["Bow"] = "Weapon 1", ["Crossbow"] = "Weapon 1", ["Quarterstaff"] = "Weapon 1",
		["Two Hand Mace"] = "Weapon 1", ["One Hand Mace"] = "Weapon 1", ["Spear"] = "Weapon 1",
		["Two Hand Sword"] = "Weapon 1", ["One Hand Sword"] = "Weapon 1",
		["Two Hand Axe"] = "Weapon 1", ["One Hand Axe"] = "Weapon 1",
		["Dagger"] = "Weapon 1", ["Claw"] = "Weapon 1", ["Flail"] = "Weapon 1",
		["Trap Tool"] = "Weapon 1", ["Socketless Boots"] = "Boots",
		["Jewel"] = "Jewel", ["Flask"] = "Flask 1", ["Charm"] = "Charm 1",
	}
	local uni_cats = 0
	local uni_raw_count = 0
	local uni_skipped = 0
	local uni_jewels_count = 0
	local uni_flasks_charms_count = 0
	if type(data and data.uniques) == "table" then
		for cat, list in pairs(data.uniques) do
			if type(list) == "table" and cat ~= "fishing" then
				uni_cats = uni_cats + 1
				for _, raw in ipairs(list) do
					if type(raw) == "string" and #raw > 10 then
						uni_raw_count = uni_raw_count + 1
						local full_raw = raw:match("^Rarity:") and raw or ("Rarity: UNIQUE\n" .. raw)
						local ok_it, it = pcall(function()
							local obj = new("Item")
							obj:ParseRaw(full_raw)
							return obj
						end)
						if ok_it and it and it.name and it.baseName then
							local mappedSlot = slot_map[it.type]
							if mappedSlot == "Flask 1" then
								local bnLow = tostring(it.baseName):lower()
								if bnLow:find("mana") then mappedSlot = "Flask 2" end
							end
							if mappedSlot then
								if #uniques_out < 5000 then
									if mappedSlot == "Jewel" then uni_jewels_count = uni_jewels_count + 1 end
									if mappedSlot:find("^Flask") or mappedSlot:find("^Charm") then uni_flasks_charms_count = uni_flasks_charms_count + 1 end
									uniques_out[#uniques_out + 1] = {
										name = tostring(it.name),
										base = tostring(it.baseName),
										itemType = tostring(it.type),
										slot = mappedSlot,
										reqLevel = safe_num(it.requirements and it.requirements.level),
										raw = full_raw,
									}
								end
							else
								uni_skipped = uni_skipped + 1
								if uni_skipped <= 10 then
									io.stderr:write("UNI_SKIP type=" .. tostring(it.type) .. " name=" .. tostring(it.name) .. "\n")
								end
							end
						else
							uni_skipped = uni_skipped + 1
							if uni_skipped <= 10 then
								io.stderr:write("UNI_SKIP parse_fail raw_head=" .. tostring(raw:match("^[^\r\n]+")) .. "\n")
							end
						end
					end
				end
			end
		end
	end
	if #uniques_out == 0 then
		io.stderr:write("UNI_DIAG cats=" .. tostring(uni_cats) .. " raw_count=" .. tostring(uni_raw_count) .. " has_data_uniques=" .. tostring(data and data.uniques ~= nil) .. "\n")
	end
	table.sort(uniques_out, function(a, b) return a.name < b.name end)

	-- Contagem completa e top-tiers reais de TODAS as tabelas data.itemMods / essences / emotions / bosses / mapMods
	local function count_tbl(t)
		if type(t) ~= "table" then return 0 end
		local c = 0
		for _ in pairs(t) do c = c + 1 end
		return c
	end
	local function extract_top_mod_groups(mod_tbl, max_groups)
		local by_group = {}
		if type(mod_tbl) ~= "table" then return {}, 0 end
		local total = 0
		for _, m in pairs(mod_tbl) do
			if type(m) == "table" and m[1] and (m.type == "Prefix" or m.type == "Suffix") then
				total = total + 1
				local grp = tostring(m.group or m[1])
				local lvl = safe_num(m.level)
				local prev = by_group[grp]
				if (not prev) or lvl > prev.level then
					local wks = {}
					if type(m.weightKey) == "table" and type(m.weightVal) == "table" then
						for wi, wk in ipairs(m.weightKey) do
							if safe_num(m.weightVal[wi]) > 0 then
								wks[#wks + 1] = tostring(wk)
							end
						end
					end
					by_group[grp] = {
						group = grp,
						type = tostring(m.type),
						affix = tostring(m.affix or ""),
						level = lvl,
						stat = tostring(m[1]),
						weightKeys = wks,
					}
				end
			end
		end
		local list = {}
		for _, v in pairs(by_group) do list[#list + 1] = v end
		table.sort(list, function(a, b) return a.group < b.group end)
		if max_groups and #list > max_groups then
			local trimmed = {}
			for i = 1, max_groups do trimmed[i] = list[i] end
			return trimmed, #list
		end
		return list, #list
	end

	local function extract_special_mods(mod_tbl, max_mods)
		local out = {}
		if type(mod_tbl) ~= "table" then return out end
		local seen = {}
		local function roll_mid(txt)
			return txt:gsub("%((%-?%d+%.?%d*)%-(%-?%d+%.?%d*)%)", function(a, b)
				local na, nb = tonumber(a), tonumber(b)
				if not na or not nb then return a end
				local mid = (na + nb) * 0.5
				if math.abs(mid - math.floor(mid + 0.5)) < 0.001 then
					return tostring(math.floor(mid + 0.5))
				end
				return string.format("%.1f", mid)
			end)
		end
		local keys = {}
		for k in pairs(mod_tbl) do keys[#keys + 1] = k end
		table.sort(keys)
		for _, k in ipairs(keys) do
			local m = mod_tbl[k]
			if type(m) == "table" and type(m[1]) == "string" then
				local txt = roll_mid(m[1])
				local low = txt:lower()
				local is_good = (low:find("increased ") or low:find("additional physical damage reduction") or
				                 low:find("to level of") or low:find("maximum .* resistance") or
				                 low:find("to maximum life") or low:find("to maximum energy shield") or
				                 low:find("critical") or low:find("attack speed") or low:find("cast speed") or
				                 low:find("chance to block") or low:find("damage taken") or low:find("as extra")) and
				                (not low:find("reduced "))
				if is_good and (not seen[txt]) then
					seen[txt] = true
					local wks = {}
					if type(m.weightKey) == "table" and type(m.weightVal) == "table" then
						for wi, wk in ipairs(m.weightKey) do
							if safe_num(m.weightVal[wi]) > 0 then
								wks[#wks + 1] = tostring(wk)
							end
						end
					end
					if #wks > 0 then
						out[#out + 1] = {
							name = tostring(k),
							modType = tostring(m.type or ""),
							text = txt,
							weightKeys = wks,
						}
						if max_mods and #out >= max_mods then break end
					end
				end
			end
		end
		return out
	end

	local im = (data and type(data.itemMods) == "table") and data.itemMods or {}
	local item_mods_count = count_tbl(im.Item)
	local jewel_mods_count = count_tbl(im.Jewel)
	local flask_mods_count = count_tbl(im.Flask)
	local charm_mods_count = count_tbl(im.Charm)
	local rune_mods_count = count_tbl(im.Runes)
	local corr_mods_count = count_tbl(im.Corruption)
	local desc_mods_count = count_tbl(im.Desecrated)
	local excl_mods_count = count_tbl(im.Exclusive)
	local coin_mods_count = count_tbl(im["Prospero's Coin"])
	local limb_mods_count = count_tbl(im.IncursionLimb)
	local bloodmarked_mods_count = count_tbl(im.Bloodmarked)
	local known_mod_keys = {
		["Item"] = true, ["Jewel"] = true, ["Flask"] = true, ["Charm"] = true,
		["Runes"] = true, ["Corruption"] = true, ["Desecrated"] = true, ["Exclusive"] = true,
		["Prospero's Coin"] = true, ["IncursionLimb"] = true, ["Bloodmarked"] = true,
	}
	local other_mods_count = 0
	for k, v in pairs(im) do
		if not known_mod_keys[k] and type(v) == "table" then
			other_mods_count = other_mods_count + count_tbl(v)
		end
	end
	local mods_total = item_mods_count + jewel_mods_count + flask_mods_count + charm_mods_count +
	                   rune_mods_count + corr_mods_count + desc_mods_count + excl_mods_count +
	                   coin_mods_count + limb_mods_count + bloodmarked_mods_count + other_mods_count
	local item_top_tiers, item_mod_groups = extract_top_mod_groups(im.Item, 600)
	local jewel_top_tiers, jewel_mod_groups = extract_top_mod_groups(im.Jewel, 300)
	local corr_mods_pool = extract_special_mods(im.Corruption, 80)
	local desc_mods_pool = extract_special_mods(im.Desecrated, 80)
	local blood_mods_pool = extract_special_mods(im.Bloodmarked, 80)

	local full_stats = {
		itemModsTotal = mods_total,
		itemMods = item_mods_count,
		itemModGroups = item_mod_groups,
		jewelMods = jewel_mods_count,
		jewelModGroups = jewel_mod_groups,
		flaskMods = flask_mods_count,
		charmMods = charm_mods_count,
		runeMods = rune_mods_count,
		corruptionMods = corr_mods_count,
		desecratedMods = desc_mods_count,
		exclusiveMods = excl_mods_count,
		coinMods = coin_mods_count,
		incursionLimbMods = limb_mods_count,
		bloodmarkedMods = bloodmarked_mods_count,
		otherMods = other_mods_count,
		essencesCount = count_tbl(data and data.essences),
		emotionsCount = count_tbl(data and data.emotions),
		bossesCount = count_tbl(data and data.bosses),
		mapModsCount = count_tbl(data and data.mapMods),
		uniqueJewelsCount = uni_jewels_count,
		uniqueFlasksCharmsCount = uni_flasks_charms_count,
		uniqueSkippedCount = uni_skipped,
	}

	return {
		ok = true,
		treeVersion = tostring(tv),
		classes = classes_out,
		nodes = nodes_out,
		activeSkills = active_skills,
		supportGems = support_gems,
		bases = bases_out,
		uniques = uniques_out,
		fullCatalogStats = full_stats,
		itemModTopTiers = item_top_tiers,
		jewelModTopTiers = jewel_top_tiers,
		corruptedModsPool = corr_mods_pool,
		desecratedModsPool = desc_mods_pool,
		bloodmarkedModsPool = blood_mods_pool,
	}
end

local eval_counter = 0

local function eval_build(params)
	eval_counter = eval_counter + 1
	if (eval_counter % 20) == 0 then
		collectgarbage("collect")
	end
	local xml = params and params.xml
	if type(xml) ~= "string" or #xml < 20 then
		return { ok = false, error = "XML vazio ou invalido" }
	end
	local name = (params and params.name) or "Stockfish"
	local ok_ld, err_ld = pcall(loadBuildFromXML, xml, name)
	build = __mainObject__.main.modes["BUILD"]
	if not build or not build.calcsTab then
		return { ok = false, error = "build.calcsTab indisponivel" }
	end
	local bo_ok, bo_err = true, nil
	for _ = 1, 2 do
		local lv = build.characterLevel
		build.buildFlag = true
		local rf_ok, rf_err = pcall(runCallback, "OnFrame")
		if not rf_ok then bo_ok, bo_err = false, rf_err end
		if build.characterLevel == lv and not build.buildFlag then
			break
		end
	end
	local out = build.calcsTab.mainOutput or {}
	if safe_num(out.Life) == 0 and type(build.calcsTab.BuildOutput) == "function" then
		bo_ok, bo_err = pcall(function() build.calcsTab:BuildOutput() end)
		out = build.calcsTab.mainOutput or {}
	end
	if not bo_ok then
		io.stderr:write("EVAL_WARN: " .. tostring(bo_err) .. "\n")
	end
	local function max_dps_field(tbl, prefix)
		local keys = { "FullDPS", "CombinedDPS", "TotalDPS", "TotalDotDPS", "AverageDamage" }
		local best_v, best_k = 0, prefix .. "none"
		for _, k in ipairs(keys) do
			local v = safe_num(tbl[k])
			if v > best_v then
				best_v = v
				best_k = prefix .. k
			end
		end
		return best_v, best_k
	end
	local player_dps, player_dps_metric = max_dps_field(out, "")
	local minion_dps, minion_dps_metric = 0, "Minion.none"
	local active_minions = math.max(0, safe_num(out.ActiveMinionLimit))
	if active_minions == 0 and build.calcsTab.mainEnv and build.calcsTab.mainEnv.player and build.calcsTab.mainEnv.player.mainSkill then
		local ms_m = build.calcsTab.mainEnv.player.mainSkill
		local src_inst = ms_m.activeEffect and ms_m.activeEffect.srcInstance
		local gcnt = src_inst and safe_num(src_inst.count) or 0
		if gcnt > 1 and type(out.Minion) == "table" then
			active_minions = gcnt
		end
	end
	if type(out.Minion) == "table" then
		local m_one, m_metric = max_dps_field(out.Minion, "Minion.")
		local mult = active_minions > 0 and active_minions or 1
		minion_dps = m_one * mult
		minion_dps_metric = m_metric
	end
	local eff_dps = math.max(player_dps, minion_dps)
	local dps_source = (minion_dps > player_dps and minion_dps > 0) and "minion" or "player"
	local dps_metric = (dps_source == "minion") and minion_dps_metric or player_dps_metric

	local ward_unmet = false
	local env = build.calcsTab.mainEnv
	if env and env.player and env.player.mainSkill then
		local ms = env.player.mainSkill
		local ge_main = ms.activeEffect and ms.activeEffect.grantedEffect
		local main_id = ge_main and tostring(ge_main.id or "") or ""
		local main_nm = ge_main and tostring(ge_main.name or "") or ""
		if (main_id:find("Wardbound", 1, true) or main_nm:find("Wardbound", 1, true)) and safe_num(out.Ward) <= 0 then
			minion_dps = 0
			active_minions = 0
			eff_dps = player_dps
			dps_source = "player"
			ward_unmet = true
		end
	end

	local active_supports = {}
	if env and env.player and env.player.mainSkill then
		local ms = env.player.mainSkill
		if type(ms.effectList) == "table" then
			for idx, eff in ipairs(ms.effectList) do
				if idx > 1 and eff.grantedEffect and eff.grantedEffect.name then
					active_supports[#active_supports + 1] = tostring(eff.grantedEffect.name)
				end
			end
		end
	end

	local export_code = ""
	if type(Deflate) == "function" then
		local ok_d, comp = pcall(Deflate, xml)
		if ok_d and type(comp) == "string" and #comp > 0 then
			export_code = b64url_encode(comp)
		end
	end

	local passive_used, asc_used, ws1_used, ws2_used = 0, 0, 0, 0
	if build.spec and type(build.spec.CountAllocNodes) == "function" then
		local ok_cn, u, au, _sau, _sock, w1, w2 = pcall(function()
			return build.spec:CountAllocNodes()
		end)
		if ok_cn then
			passive_used = safe_num(u)
			asc_used = safe_num(au)
			ws1_used = safe_num(w1)
			ws2_used = safe_num(w2)
		end
	end
	local eff_passive = passive_used - math.min(ws1_used, ws2_used)

	local is_ci = (out.ChaosInoculation == true)
	local eff_chaos_res = is_ci and 100 or safe_num(out.ChaosResist)

	-- Extensoes aditivas de fisica real de combate (gameplay_sim.nim)
	local main_skill_name, main_skill_id = "", ""
	local skill_tags_set = {}
	local skill_tags = {}
	if env and env.player and env.player.mainSkill then
		local ms = env.player.mainSkill
		local ge_main = ms.activeEffect and ms.activeEffect.grantedEffect
		if ge_main then
			main_skill_name = tostring(ge_main.name or "")
			main_skill_id = tostring(ge_main.id or "")
			if type(ge_main.skillTypes) == "table" then
				for k, v in pairs(ge_main.skillTypes) do
					if v == true then
						local tk = tostring(k)
						if not skill_tags_set[tk] then
							skill_tags_set[tk] = true
							skill_tags[#skill_tags + 1] = tk
						end
					end
				end
			end
		end
		if type(ms.skillFlags) == "table" then
			for k, v in pairs(ms.skillFlags) do
				if v == true then
					local tk = tostring(k)
					if not skill_tags_set[tk] then
						skill_tags_set[tk] = true
						skill_tags[#skill_tags + 1] = tk
					end
				end
			end
		end
	end
	table.sort(skill_tags)

	local minion_life, minion_speed, minion_avg_dmg = 0, 0, 0
	if dps_source == "minion" and type(out.Minion) == "table" then
		minion_life = safe_num(out.Minion.Life)
		minion_speed = safe_num(out.Minion.Speed or out.Minion.HitSpeed)
		minion_avg_dmg = safe_num(out.Minion.AverageDamage)
	end

	local aux_skills_set = {}
	local aux_skills = {}
	if build.skillsTab and type(build.skillsTab.socketGroupList) == "table" then
		for _, grp in ipairs(build.skillsTab.socketGroupList) do
			if type(grp) == "table" and grp.enabled ~= false and type(grp.gemList) == "table" then
				for _, gem in ipairs(grp.gemList) do
					if type(gem) == "table" and gem.enabled ~= false then
						local gname = tostring(gem.nameSpec or (gem.gemData and gem.gemData.name) or "")
						local is_sup = (gem.gemData and gem.gemData.grantedEffect and gem.gemData.grantedEffect.support == true) or
							(gem.skillId and tostring(gem.skillId):find("^Support") ~= nil)
						if #gname > 0 and not is_sup and not aux_skills_set[gname] then
							aux_skills_set[gname] = true
							aux_skills[#aux_skills + 1] = gname
						end
					end
				end
			end
		end
	end
	table.sort(aux_skills)

	return {
		ok = true,
		effectiveDps = eff_dps,
		dpsSource = dps_source,
		dpsMetric = dps_metric,
		playerDps = player_dps,
		minionDps = minion_dps,
		activeMinions = active_minions,
		minionLife = minion_life,
		minionSpeed = minion_speed,
		minionAvgDamage = minion_avg_dmg,
		totalEhp = safe_num(out.TotalEHP),
		life = safe_num(out.Life),
		es = safe_num(out.EnergyShield),
		armour = safe_num(out.Armour),
		evasion = safe_num(out.Evasion),
		blockChance = safe_num(out.BlockChance),
		maxHitPhys = safe_num(out.PhysicalMaximumHitTaken),
		maxHitFire = safe_num(out.FireMaximumHitTaken),
		maxHitCold = safe_num(out.ColdMaximumHitTaken),
		maxHitLight = safe_num(out.LightningMaximumHitTaken),
		maxHitChaos = safe_num(out.ChaosMaximumHitTaken),
		fireRes = safe_num(out.FireResist),
		coldRes = safe_num(out.ColdResist),
		lightRes = safe_num(out.LightningResist),
		chaosRes = eff_chaos_res,
		chaosInoculation = is_ci,
		wardCostUnmet = ward_unmet,
		spirit = safe_num(out.Spirit),
		spiritUnreserved = safe_num(out.SpiritUnreserved),
		mana = safe_num(out.Mana),
		manaUnreserved = safe_num(out.ManaUnreserved),
		manaCost = safe_num(out.ManaCost),
		lifeCost = safe_num(out.LifeCost),
		manaRegen = safe_num(out.ManaRegenRecovery or out.ManaRegen),
		manaLeechRate = safe_num(out.ManaLeechGainRate),
		lifeLeechRate = safe_num(out.LifeLeechGainRate),
		str = safe_num(out.Str),
		dex = safe_num(out.Dex),
		int = safe_num(out.Int),
		moveSpeedMod = safe_num(out.MovementSpeedMod),
		averageDamage = safe_num(out.AverageDamage),
		speed = safe_num(out.Speed or out.HitSpeed),
		cooldown = safe_num(out.SkillCooldown or out.Cooldown),
		castTime = safe_num(out.Time),
		aoeRadius = safe_num(out.AreaOfEffectRadiusMetres or out.AreaOfEffectRadius),
		projectileCount = safe_num(out.ProjectileCount),
		stunThreshold = safe_num(out.StunThreshold),
		critChance = safe_num(out.CritChance),
		critMultiplier = safe_num(out.CritMultiplier),
		physDmgReduction = safe_num(out.PhysicalDamageReduction),
		evadeChance = safe_num(out.EvadeChance),
		lifeRegen = safe_num(out.LifeRegenRecovery or out.LifeRegen),
		esRegen = safe_num(out.EnergyShieldRegenRecovery or out.EnergyShieldRegen),
		esRecharge = safe_num(out.EnergyShieldRecharge),
		esRechargeDelay = safe_num(out.EnergyShieldRechargeDelay),
		mainSkillName = main_skill_name,
		mainSkillId = main_skill_id,
		skillTags = skill_tags,
		auxSkills = aux_skills,
		passivePointsUsed = passive_used,
		ascPointsUsed = asc_used,
		weaponSet1Used = ws1_used,
		weaponSet2Used = ws2_used,
		effectivePassivePoints = eff_passive,
		activeSupports = active_supports,
		exportCode = export_code,
	}
end

function sf_dispatch(json_text)
	local req = json.decode(json_text)
	local ok, res = xpcall(function()
		local m = req and req.method
		if m == "sf_dump_catalog" then
			return dump_catalog()
		elseif m == "sf_eval_build" then
			return eval_build(req.params)
		else
			return { ok = false, error = "unknown sf method: " .. tostring(m) }
		end
	end, function(err)
		return { ok = false, error = tostring(err) }
	end)
	if ok then
		return json.encode(res)
	end
	return json.encode({ ok = false, error = tostring(res) })
end

return true
