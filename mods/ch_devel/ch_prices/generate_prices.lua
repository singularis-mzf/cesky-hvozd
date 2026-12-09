local wanted_groups_source = {
    "bakedclay",
"bone",
"book",
"ch_snow",
"coal",
"display_api",
"drawer",
"dye",
"dye,color_blue",
"dye,color_cyan",
"dye,color_orange",
"element_connecting",
"element_flat",
"flower,color_black",
"flower,color_blue",
"flower,color_brown",
"flower,color_cyan",
"flower,color_dark_green",
"flower,color_dark_grey",
"flower,color_green",
"flower,color_grey",
"flower,color_magenta",
"flower,color_orange",
"flower,color_pink",
"flower,color_red",
"flower,color_violet",
"flower,color_white",
"flower,color_yellow",
"food_apple",
"food_bacon",
"food_baked_potato",
"food_baking_tray",
"food_banana",
"food_beans",
"food_beetroot",
"food_berry",
"food_blackberries",
"food_blackberry",
"food_blueberries",
"food_blueberry",
"food_bowl",
"food_bread",
"food_bread_slice",
"food_butter",
"food_cabbage",
"food_carrot",
"food_cheese",
"food_chicken",
"food_chicken_raw",
"food_chicken_strips",
"food_chili",
"food_chili_pepper",
"food_chocolate",
"food_cocoa",
"food_coconut_milk",
"food_coffee",
"food_corn",
"food_corn_cooked",
"food_cream",
"food_cucumber",
"food_cutting_board",
"food_egg",
"food_egg_fried",
"food_fish",
"food_flour",
"food_garlic_clove",
"food_gelatin",
"food_gooseberry",
"food_grapes",
"food_ham",
"food_honey",
"food_icecream_base",
"food_jam",
"food_juicer",
"food_lemon",
"food_lettuce",
"food_meat",
"food_meat_raw",
"food_milk",
"food_milk_glass",
"food_mint",
"food_mixing_bowl",
"food_mortar_pestle",
"food_mushroom",
"food_oats",
"food_oil",
"food_onion",
"food_orange",
"food_parsley",
"food_pasta",
"food_peas",
"food_pepper",
"food_pepper_ground",
"food_peppercorn",
"food_pineapple",
"food_pineapple_ring",
"food_plate",
"food_pork_raw",
"food_pot",
"food_potato",
"food_pumpkin",
"food_pumpkin_slice",
"food_raspberries",
"food_raspberry",
"food_rhubarb",
"food_rice",
"food_rose_water",
"food_salt",
"food_sandwich",
"food_saucepan",
"food_seaweed",
"food_skillet",
"food_soy",
"food_soy_sauce",
"food_strawberry",
"food_sugar",
"food_sunflower_seeds",
"food_sunflower_seeds_toasted",
"food_tasty_veggie",
"food_toast",
"food_tomato",
"food_vanilla",
"food_water_glass",
"food_wheat",
"geocache_mark",
"ggraffiti_spray_can",
"hiking_turn_blue",
"hiking_turn_green",
"hiking_turn_red",
"hiking_turn_yellow",
"leather",
"leaves",
"led_light_rgb",
"letter",
"marble",
"mesecon_conductor_craftable",
"minitram",
"panel_pole",
"panel_pole_thin",
"pizza_dough",
"plaster",
"sand",
"sapling",
"sausages_meat",
"seed",
"seed_peanut",
"stick",
"stone",
"tar_block",
"thread",
"travelnet",
"tree",
"ts_bench",
"ts_chair",
"ts_small_table",
"ts_table",
"ts_tiny_table",
"vessel",
"vines",
"wall",
"water_bucket",
"water_bucket_wooden",
"wood",
"wood_pile",
"wool",
}
local double_groups = {} -- ["name,condition"] = {group = "name", condition = "condition"}
local wanted_groups = {} -- [group_name] = true

for _, name in ipairs(wanted_groups_source) do
    local index = name:find(",")
    if index == nil then
        wanted_groups[name] = true
    else
        -- double group
        local record = {
            group = name:sub(1, index - 1),
            condition = name:sub(index + 1, -1),
        }
        double_groups[record.group..","..record.condition] = record
        wanted_groups[record.group] = true
    end
end

local known_ui_recipe_types = {}

local function recipe_to_mk(recipe)
	assert(recipe.output)
	assert(type(recipe.output) == "string")
	if recipe.output == "" then
		return nil, false
	end
	local output_stack = ItemStack(recipe.output)
	local output_name = output_stack:get_name()
	local output_count = output_stack:get_count()
	assert(output_count >= 1)
	local items = {}
	local item_to_index = {}
	for j = 1, 9 do
		if type(recipe.items[j]) ~= "nil" then
			local input_name = recipe.items[j]
			if item_to_index[input_name] ~= nil then
				local record = items[item_to_index[input_name]]
				record[2] = (record[2] or 1 / output_count) + 1 / output_count
			else
				table.insert(items, {input_name, 1 / output_count})
				item_to_index[input_name] = #items
			end
		end
	end
	if #items > 0 then
		local parts = {"mk(\"", output_name, "\", {"}
		table.sort(items, function(a, b) return a[1] < b[1] end)
		for i, record in ipairs(items) do
			if i > 1 then
				table.insert(parts, ", {\"")
			else
				table.insert(parts, "{\"")
			end
			table.insert(parts, record[1])
			if record[2] ~= nil and record[2] ~= 1 then
				table.insert(parts, "\", "..record[2].."}")
			else
				table.insert(parts, "\"}")
			end
		end
		table.insert(parts, "})")
		return table.concat(parts), true
	else
		return "-- fix(\"".. output_name.."\", )", false
	end
end

local function combine_recipes(core_recipes, ui_recipes)
	if core_recipes == nil then
		return ui_recipes
	elseif ui_recipes == nil then
		return core_recipes
	else
		core_recipes = table.copy(core_recipes)
		for _, recipe in ipairs(ui_recipes) do
			assert(type(recipe.type) == "string")
			known_ui_recipe_types[recipe.type] = true
			if recipe.type ~= "digging" and recipe.type ~= "digging_chance" then
				table.insert(core_recipes, recipe)
			end
		end
		return core_recipes
	end
end

local function write_rules(f_out, output_name, items, duplicate_protection)
    if #items == 0 then
        return
    end
	local current_row = {output_name, ":"}
    local sorted_items = table.copy(items)
	table.sort(sorted_items, function(a, b) return a[1] < b[1] end)
	for i, record in ipairs(sorted_items) do
		if record[2] ~= nil and record[2] ~= 1 then
			table.insert(current_row, " "..record[2].."*"..record[1])
		else
			table.insert(current_row, " "..record[1])
		end
	end
	table.insert(current_row, "\n")
	current_row = table.concat(current_row)
	if duplicate_protection[current_row] == nil then
		f_out:write(current_row)
		duplicate_protection[current_row] = true
	end
end

local function write_rules_with_groups(f_out, output_name, items, duplicate_protection, groups_in_items, recursion_level)
    assert(groups_in_items)
    local group_index = next(groups_in_items)
    if group_index == nil then
        -- no more groups
        return write_rules(f_out, output_name, items, duplicate_protection)
    end
    local group_members = items[group_index][3]
    assert(type(group_members) == "table")

    if recursion_level == nil then
        recursion_level = 1
    elseif recursion_level > 64 then
        error("Too many levels of recursion in write_rules_with_groups()!")
    end

    -- make local version of `items` and `groups_in_items`
    local group_record = {"", items[group_index][2]}
    items = table.copy(items)
    items[group_index] = group_record
    groups_in_items = table.copy(groups_in_items)
    groups_in_items[group_index] = nil

    -- enumerate group members and write rules for them
    for _, item_name in ipairs(group_members) do
        group_record[1] = item_name
        write_rules_with_groups(f_out, output_name, items, duplicate_protection, groups_in_items, recursion_level + 1)
    end
end

local function resolve_double_group(items_in_group, record)
    local items = items_in_group[record.group]
    local cond = record.condition
    local result = {}
    if items ~= nil then
        for _, item_name in ipairs(items) do
            if core.get_item_group(item_name, cond) > 0 then
                table.insert(result, item_name)
            end
        end
    end
    return result
end

local function add_unknown_item_if_appropriate(unknown_items, item_name, output_name)
	if unknown_items[item_name] then
		return false -- unknown item already known
	end
	if item_name:find("^group:") then
		local group_name = item_name:sub(7, -1)
		if double_groups[group_name] ~= nil then
			return false -- known double group
		end
		if wanted_groups[group_name] then
			return false -- known wanted group
		end
	end
	if core.registered_items[item_name] ~= nil then
		return false -- not an unknown item
	end
	unknown_items[item_name] = output_name
	return true
end

local function read_stack(stack)
	local t = type(stack)
	if t ~= "nil" then
		if t == "string" then
			stack = ItemStack(stack)
			t = type(stack)
		end
		if t == "userdata" then
			local name = stack:get_name()
			local count = stack:get_count()
			if type(name) == "string" and name ~= "" and type(count) == "number" and count > 0 then
				local true_name = core.registered_aliases[name]
				if type(true_name) == "string" and true_name ~= "" then
					name = true_name
				end
				return name, count
			end
		end
	end
	return "", 0
end

local ifthenelse = assert(ch_core.ifthenelse)

local function process_cnc_item(recipeitem, item_name, duplicate_protection, cnc_rules)
	local s = item_name:sub(1, recipeitem:len() + 13)
	if s ~= recipeitem.."_technic_cnc_" then
		core.log("warning", "Unexpected CNC item name: <"..item_name.."> (recipeitem = "..recipeitem..")!")
		return
	end
	if recipeitem == item_name then
		core.log("error", "CNC item "..item_name.." is its own recipeitem!")
		return
	end
	local program, is_double, rule, n
	local rule = item_name..": "..recipeitem
	program = item_name:sub(recipeitem:len() + 14, -1)
	is_double = program:sub(-7, -1) == "_double"
	if is_double then
		program = program:sub(1, -8)
	end
	if core.global_exists("technic_cnc") then
		n = technic_cnc.products[program]
		if n ~= nil and n ~= 0 and n ~= 1 then
			rule = item_name..": "..(1 / n).."*"..recipeitem
		end
	end
	if duplicate_protection[rule] == nil then
		duplicate_protection[rule] = true
		table.insert(cnc_rules, rule)
	end
end


local function generovat_ceny(name, params)
	local mks = {}
	local item_names = {}
    local items_in_group = {} -- [group_name] = {item_name, ...}
	local duplicate_protection = {}
	local cnc_rules = {}
    for group_name, _ in pairs(wanted_groups) do
        items_in_group[group_name] = {}
    end
    print("DEBUG: processing registered items...")
	for item_name, item_def in pairs(core.registered_items) do
		if item_name:find(":") then
			table.insert(item_names, item_name)
            local g = item_def.groups
            if type(g) == "table" then
                -- process item groups (only wanted groups)
                for k, v in pairs(g) do
                    if wanted_groups[k] and type(v) == "number" and v > 0 then
                        local list = items_in_group[k]
                        if list == nil then
                            items_in_group[k] = {item_name}
                        else
                            table.insert(list, item_name)
                        end
                    end
                end
			else
				print("DEBUG: unexpected type of item_def.groups: "..dump2({item_name = item_name, item_def = item_def, ["type()"] = type(g)}))
            end
			if type(item_def._technic_cnc_recipeitem) == "string" and core.registered_items[item_def._technic_cnc_recipeitem] then
				process_cnc_item(item_def._technic_cnc_recipeitem, item_name, duplicate_protection, cnc_rules)
			end
		end
	end
	table.sort(item_names)
    print("DEBUG: registered items processed and sorted; will write ch_prices_all-items.txt...")
	local f_out = io.open(core.get_worldpath().."/ch_prices_all-items.txt", "w")
	f_out:write(table.concat(item_names, "\n"))
	f_out:write("\n")
	f_out:flush()
	f_out:close()
    print("DEBUG: write ch_prices_all-items.txt written; will process rules...")
	f_out = io.open(core.get_worldpath().."/ch_prices_rules.txt", "w")
	if cnc_rules[1] ~= nil then
		table.insert(cnc_rules, "")
		cnc_rules = table.concat(cnc_rules, "\n")
		f_out:write(cnc_rules)
	end
	local unknown_items = {}
	for _, output_name in ipairs(item_names) do
		local recipes = core.get_all_craft_recipes(output_name)
		local ui_recipes = unified_inventory.get_recipe_list(output_name)
		recipes = combine_recipes(recipes, ui_recipes)
		if recipes ~= nil then
			for i, recipe in ipairs(recipes) do
				if recipe.output ~= "" and recipe.type ~= "fuel" and recipe.type ~= "toolrepair" then
					local output_name, output_count = read_stack(recipe.output)
					assert(output_count > 0)
					-- print("DEBUG: recipe = "..dump2(recipe))
					-- print("DEBUG: output_stack = "..recipe.output.." [type="..type(recipe.output).."]")
					local items = {}
					local item_to_index = {}
					local multiplier = 1
					if recipe.type == "cooking" then
						multiplier = 1.75
					end
					for j = 1, 9 do
						local input_name, input_count = read_stack(recipe.items[j])
						if input_count > 0 then
							assert(input_name)
							if item_to_index[input_name] ~= nil then
								-- existing item
								local record = items[item_to_index[input_name] ]
								record[2] = record[2] + multiplier * input_count / output_count
							else
								-- new item
								table.insert(items, {input_name, multiplier * input_count / output_count})
								item_to_index[input_name] = #items
							end
							add_unknown_item_if_appropriate(unknown_items, input_name, output_name)
						end
					end
                    local groups_in_items = {}
                    local empty_group_in_items = false
                    for j, record in ipairs(items) do
                        if record[1]:find("^group:") then
                            -- item is a group!
                            local group_name = record[1]:sub(7, -1) -- strip "group:"
                            local double_group_record = double_groups[group_name]
                            if double_group_record ~= nil then
                                -- a double group!
                                -- print("DEBUG: > "..group_name.." is a double group!")
                                record[3] = resolve_double_group(items_in_group, double_group_record)
                                groups_in_items[j] = group_name
                            elseif items_in_group[group_name] ~= nil then
                                -- a known group
                                -- print("DEBUG: > "..group_name.." is a known group!")
                                record[3] = items_in_group[group_name]
                                groups_in_items[j] = group_name
                            else
                                -- print("DEBUG: > "..record[1].." is an unknown group!")
                                -- an unknown group!
                                core.log("warning", "An unknown group found in generate_prices(): "..group_name)
                            end
                            if type(record[3]) == "table" and next(record[3]) == nil then
                                core.log("warning", "An empty group found in generate_prices(): "..group_name)
                                empty_group_in_items = true
                            end
                        end
                    end
                    if empty_group_in_items then
                        -- empty group between items => no output
                    elseif next(groups_in_items) ~= nil then
                        -- one or more groups between items => resolve
                        write_rules_with_groups(f_out, output_name, items, duplicate_protection, groups_in_items)
                    else
                        -- no groups among items => write directly
                        write_rules(f_out, output_name, items, duplicate_protection)
                    end
				end
			end
		end
	end
	f_out:flush()
	f_out:close()
	print("DEBUG: rules written")
	if next(unknown_items) ~= nil then
		f_out = io.open(core.get_worldpath().."/ch_prices_unknown-items.txt", "w")
		for input_name, output_name in pairs(unknown_items) do
			f_out:write("\""..input_name.."\" (output = "..output_name..")\n")
		end
		f_out:flush()
		f_out:close()
	end
	return true, "Vygenerováno."
end

core.register_chatcommand("generovat_ceny", {
	params = "",
	description = "Vygeneruje data pro soubor ch_prices.lua pro mód ch_prices.",
	privs = {server = true},
	func = generovat_ceny,
})
