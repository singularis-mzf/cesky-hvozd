-- split_atc.lua
-- ATC split rail functions
--
-- ATC split rails stops the trains, decouples it and assigns individual ATC commands to each part.
--
-- Data structure (in atc.split_controllers[pts]):
-- {
--  mode = "fixed"|"fc",
--  index = int,
--  command_front = string,
--  command_back = string,
--  line = "...",
--  routingcode = "...",
--  text_inside = "...",
--  text_outside = "",
--  ars = "...",
-- } -- line, routingcode, text_inside and text_outside are applied to both parts of the train

local atc = assert(advtrains.atc)

local MODE_INDEX, MODE_FC = 1, 2

local function ifthenelse(c, t, f)
    if c then return t else return f end
end

local limit_text = atc.limit_text -- internal helper

local function find_split_index_by_fc(train)
    -- najde index prvního vagonu z druhé skupiny vagonů podle FC
    -- příklad:
    --                              v -- výsledek = 6
    --     [0] [1] [2] [3] [4] [5] [6] [7] [8]
    -- FC: ""  ""  "A" "A" ""  ""  "B" "B" ""
    local last_fc
    for i, wagon_id in ipairs(train.trainparts) do
        local wagon_data = advtrains.wagons[wagon_id]
        if wagon_data ~= nil then
            local fc = advtrains.get_cur_fc(wagon_data)
            if fc ~= "" then
                if last_fc == nil then
                    last_fc = fc -- první vagon s FC
                elseif fc ~= last_fc then
                    return i -- nalezen první vagon za koncem skupiny
                -- else: skupina pokračuje
                end
            end
        end
    end
    return nil -- odpovídající vagon nenalezen
end

local function get_custom_state(pos)
    local node = core.get_node(pos)
    local pts = core.pos_to_string(pos)
    local data = atc.split_controllers[pts] or {}
    return {
        pos = pos,
        node_name_f = core.formspec_escape(node.name),
        mode_idx = ifthenelse(mode == "fc", MODE_FC, MODE_INDEX),
        index = tonumber(data.index) or 2,
        command_front = data.command_front or "",
        command_back = data.command_back or "",
        line = data.line or "",
        routingcode = data.routingcode or "",
        text_inside = data.text_inside or "",
        text_outside = data.text_outside or "",
        ars = data.ars or "",
    }
end

local function get_formspec(custom_state)
    local F = core.formspec_escape
    local formspec = {
        ch_core.formspec_header({
            formspec_version = 6,
            size = {12, 12.75},
            auto_background = true,
        }),
		"style[command,command_on;font=mono]"..
		"item_image[0.25,0.25;1,1;"..custom_state.node_name_f.."]"..
		"label[1.4,0.85;rozpojovací obvod ATC]"..
		"button_exit[11,0.25;0.75,0.75;close;X]"..
        "label[0.25,1.95;rozpojit:]"..
        "dropdown[1.25,1.6;4.75,0.75;splitmode;podle čísla vagonu,podle nákladního kódu (FC);"..custom_state.mode_idx..";true]"..
        "field[0.25,2.8;11.5,0.75;command_front;program pro přední část:;"..F(custom_state.command_front).."]"..
        "field[0.25,3.8;11.5,0.75;command_back;program pro zadní část:;"..F(custom_state.command_back).."]"..
        "textarea[0.25,4.8;11.5,0.75;text_inside;nový text uvnitř (5 ř.):;"..F(custom_state.text_inside).."]"..
		"textarea[0.25,5.8;11.5,0.75;text_outside;nový text venku (3 ř.):;"..F(custom_state.text_outside).."]"..
		"field[0.25,7.4;3,0.75;line;nová linka:;"..F(custom_state.line).."]"..
		"field[0.25,8.55;3,0.75;routingcode;nový směr. kód:;"..F(custom_state.routingcode).."]"..
		"textarea[0.25,9.75;3,1.9;ars;vlaky\\, pro které platí:;"..F(custom_state.ars).."]"..
		"label[3.5,7.15;nápověda:]"..
		"tablecolumns[text;text]"..
		"table[3.5,6.75;8.25,4.75;atc_help;"..atc.formspec_help_content..";]",
		"button_exit[0.25,11.75;11.5,0.75;save;Uložit]"..
        "tooltip[splitmode;Kde vlak rozpojit\\: za pevným počtem vagonů/na první hranici mezi nákl. kódy]"..
        "tooltip[index;Počet vagonů přední části vlaku po rozpojení]"..
        "tooltip[command_front;ATC příkaz pro přední část vlaku po rozpojení. Tento se většinou zadává.]"..
        "tooltip[command_back;ATC příkaz pro zadní část vlaku po rozpojení. Pokud má zadní část vlaku zůstat stát\\, není nutný.]"..
		"tooltip[line;Nová linka na odjezdu (pro obě části). Prázdné pole = zachovat stávající linku. Pro smazání linky zadejte znak -]"..
		"tooltip[routingcode;Nový směrový kód na odjezdu (pro obě části). Prázdné pole = zachovat stávající směrový kód. Pro smazání kódu vlaku zadejte znak -]"..
		"tooltip[text_inside;Nastavit text uvnitř vlaku (pro obě části). Prázdné pole = zachovat stávající. - = smazat]"..
		"tooltip[text_outside;Nastavit text vně vlaku (pro obě části). Prázdné pole = zachovat stávající. - = smazat]"..
		"tooltip[ars;Seznam podmínek\\, z nichž musí vlak splnit alespoň jednu\\, aby se zde rozpojil:\nLN {linka}\nRC {směrovací kód}\n"..
		"* = jakýkoliv vlak\n\\# komentář]",
		"button_exit[0.25,11.75;11.5,0.75;save;Uložit]"
    }

    if custom_state.mode_idx == MODE_INDEX then
        table.insert(formspec, "field[6.25,1.6;2.5,0.75;index;vagonů vpředu:;"..F(custom_state.index - 1).."]")
    end
    return table.concat(formspec)
end

local function formspec_callback(custom_state, player, formname, fields)
    local pos = custom_state.pos
    if advtrains.is_protected(pos, player:get_player_name()) then
        core.record_protection_violation(pos, player:get_player_name())
        return
    end

    for _, k in ipairs({"command_front", "command_back", "line", "routingcode", "text_inside", "text_outside", "ars"}) do
        if fields[k] ~= nil then
            custom_state[k] = fields[k]
        end
    end
    if fields.index ~= nil then
        local index = tonumber(fields.index)
        if index ~= nil and index == math.floor(index) and index >= 1 then
            custom_state.index = index + 1
        end
    end
    if fields.splitmode ~= nil then
        custom_state.mode_idx = ifthenelse(fields.splitmode == "1", 1, 2)
        if not fields.save then
            -- reshow the formspec
            return get_formspec(custom_state)
        end
    end
    local pts = core.pos_to_string(pos)
    local index_as_number = tonumber(custom_state.index)
    local data = {
        mode = ifthenelse(custom_state.mode_idx == 2, "fc", "fixed"),
        index = ifthenelse(index_as_number ~= nil and index_as_number == math.floor(index_as_number) and index_as_number >= 2,
            index_as_number, 2),
        command_front = assert(custom_state.command_front),
        command_back = assert(custom_state.command_back),
        line = assert(custom_state.line),
        routingcode = assert(custom_state.routingcode),
        text_inside = atc.limit_text(custom_state.text_inside, 5),
        text_outside = atc.limit_text(custom_state.text_outside, 3),
        ars = custom_state.ars,
    }
    atc.split_controllers[pts] = data
    local meta = core.get_meta(pos)
    if meta then
        meta:set_string("infotext", "ATC rozpojovací obvod: "..ifthenelse(custom_state.mode_idx == 2,
            "podle nákladního kódu", "za "..((tonumber(data.index) or 0) - 1)..". vagonem")..
            "\nPřední část: "..data.command_front.."\nZadní část: "..data.command_back)
    end
end

function advtrains.split_atc_function(def, preset, diff, preset, suffix, rotation)
    return {
	    after_place_node = function(pos)
            local meta = core.get_meta(pos)
	        if meta then
		        meta:set_string("infotext", attrans("ATC split rail, unconfigured."))
	        end
        end,
		after_dig_node=function(pos)
			advtrains.invalidate_all_paths(pos)
			advtrains.ndb.clear(pos)
			local pts=core.pos_to_string(pos)
			atc.split_controllers[pts]=nil
		end,
		on_rightclick = function(pos, node, clicker, itemstack, pointed_thing)
			if advtrains.is_protected(pos, clicker:get_player_name()) then
				minetest.record_protection_violation(pos, clicker:get_player_name())
				return
			end
			local custom_state = get_custom_state(pos)
			ch_core.show_formspec(clicker, "advtrains:split_atc", get_formspec(custom_state), formspec_callback, custom_state, {})
		end,
		advtrains = {
			on_train_enter = function(pos, train_id, train, index)
				if train.path_cn[index] ~= 1 then
					return -- opposite direction
				end
                local pts = core.pos_to_string(pos)
                local data = atc.split_controllers[pts]
                if data == nil then
                    return
                end
				if advtrains.interlocking ~= nil then
				 	ars = advtrains.interlocking.text_to_ars(data.ars or "") or {default = true}
					if not (ars.default or advtrains.interlocking.ars_check_rule_match(ars, train)) then
						return -- ARS does not match
					end
				end
	            local split_index
	            if data.mode == "fc" then
		            split_index = find_fc_split_index(train)
	            else
		            split_index = data.index
                    if split_index == nil or split_index < 2 or split_index > #train.trainparts then
                        split_index = nil
                    end
                end
                if split_index == nil then
                    atlog("Split rail at ", pts, ": Train", train_id, "is too short for splitting.")
                    return
                end
				local function apply_change(old_value, change)
					if change == "-" then return nil elseif change == "" then return old_value else return change end
				end
				train.line = apply_change(train.line, data.line or "")
				train.routingcode = apply_change(train.routingcode, data.routingcode or "")
				train.text_inside = apply_change(train.text_inside, data.text_inside or "")
				train.text_outside = apply_change(train.text_outside, data.text_outside or "")
                local command = "BB W Spl"
                if (data.command_front or "") ~= "" then
                    command = command.." "..data.command_front
                end
                atc.train_set_command(train, command, true)
                train.split_atc = {
                    pts = pts,
                    mode = data.mode,
                    index = assert(split_index),
                    command_back = data.command_back or "",
                }
                atprint("Split rail at", pts, ": Train", train_id, "will split at wagon", split_index)
			end,
		},
	}
end
