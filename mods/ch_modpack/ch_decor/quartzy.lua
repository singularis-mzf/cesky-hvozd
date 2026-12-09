local has_unifiedyes = core.get_modpath("unifieddyes")
local ifthenelse = assert(ch_core.ifthenelse)

local textures = {
    {
        name = "quartzy_brick_white",
        description = "ozdobné lakované cihly",
        texture_override = "[combine:64x64:0,0=quartzy_brick_white.png:32,0=quartzy_brick_white.png:0,32=quartzy_brick_white.png:32,32=quartzy_brick_white.png",
        allow_r90 = true,
        recipe = {
            {"dye:red", "dye:green", "dye:blue"},
            {"default:stonebrick", "default:stonebrick", "default:stonebrick"},
            {"", "", ""},
        },
        output_count = 3,
    }, {
        name = "quartzy_chiseled_white_side",
        description = "ozdobná lakovaná mozaika",
        allow_r90 = true,
        recipe = {
            {"dye:red", "dye:green", "dye:blue"},
            {"ch_extras:tile1", "ch_extras:tile1", "ch_extras:tile1"},
            {"", "", ""},
        },
        output_count = 3,
    }, {
        name = "quartzy_pillar_white_side",
        description = "ozdobné lakované linky",
        allow_r90 = true,
        recipe = {
            {"darkage:chalk_powder", "default:stone", "darkage:chalk_powder"},
            {"darkage:chalk_powder", "default:stone", "darkage:chalk_powder"},
            {"darkage:chalk_powder", "default:stone", "darkage:chalk_powder"},
        },
        output_count = 3,
    }, {
        name = "quartzy_chiseled_white_top",
        description = "ozdobné lakované spirály",
        recipe = {
            {"moreblocks:circle_stone_bricks", "moreblocks:circle_stone_bricks", "moreblocks:circle_stone_bricks"},
            {"dye:red", "dye:green", "dye:blue"},
            {"moreblocks:circle_stone_bricks", "moreblocks:circle_stone_bricks", "moreblocks:circle_stone_bricks"},
        },
        output_count = 6,
    }, {
        name = "quartzy_pillar_white_top",
        description = "ozdobný lakovaný terč",
        recipe = {
            {"dye:red", "dye:green", "dye:blue"},
            {"moreblocks:circle_stone_bricks", "moreblocks:circle_stone_bricks", "moreblocks:circle_stone_bricks"},
            {"moreblocks:circle_stone_bricks", "moreblocks:circle_stone_bricks", "moreblocks:circle_stone_bricks"},
        },
        output_count = 6,
    }
}

local color_params, colorwallmounted_params = {}, {}
if has_unifiedyes then
    color_params = {}
else
    color_params = {paramtype2 = "none"}
end

local function set_palette(def, variant)
    -- no color support
    if variant == "colorwallmounted" then
        def.paramtype2 = "wallmounted"
    elseif variant == "extended" then
        def.paramtype2 = "none"
    else
        error("Unsupported variant: "..variant.."!")
    end
end

if has_unifiedyes then
    set_palette = function(def, variant)
        if variant == "colorwallmounted" then
            def.paramtype2 = "colorwallmounted"
            def.palette = "unifieddyes_palette_colorwallmounted.png"
        elseif variant == "extended" then
            def.paramtype2 = "color"
            def.palette = "unifieddyes_palette_extended.png"
        else
            error("Unsupported variant: "..variant.."!")
        end
        def.on_construct = unifieddyes.on_construct
        def.on_dig = unifieddyes.on_dig
        local g = def.groups
        if type(g) == "table" then
            g.ud_param2_colorable = 1
        end
    end
end

local slab_nodebox = {type = "fixed", fixed = {-0.5, -0.5, -0.5, 0.5, -0.5 + 1/32, 0.5}}
local selection_box = {type = "fixed", fixed = {-0.5, -0.5, -0.5, 0.5, -0.5 + 1/16, 0.5}}
-- local paramtype2_wallmounted = ifthenelse(has_unifiedyes, "colorwallmounted", "wallmounted")

for _, tdef in ipairs(textures) do
    local name = assert(tdef.name)
    local desc = assert(tdef.description)
    local tex = tdef.texture_override or tdef.name..".png"
    local common_def = {
        groups = {cracky = 3},
        is_ground_content = false,
        sounds = default.node_sound_stone_defaults(),
        drawtype = "normal",
    }
    local defs, recipes = {}, {}
    local def
    -- 1. normal full block
    def = table.copy(common_def)
    set_palette(def, "extended")
    def.description = desc.." (plný blok)"
    def.tiles = {{name = tex, backface_culling = true}}
    defs["ch_decor:"..name] = def
    if tdef.recipe then
        table.insert(recipes, {
            output = "ch_decor:"..name.." "..(tdef.output_count or 1),
            recipe = tdef.recipe,
        })
    end

    -- 2. rotated full block
    if tdef.allow_r90 then
        def = table.copy(common_def)
        set_palette(def, "extended")
        def.description = desc.." (plný blok R90)"
        def.tiles = {{name = tex.."^[transformR90", backface_culling = true}}
        local g = table.copy(common_def.groups)
        def.groups = g
        g.not_in_creative_inventory = 1
        def.drop = {items = {{items = {"ch_decor:"..name}, inherit_color = true}}}
        defs["ch_decor:"..name.."_r90"] = def
    end

    -- 3. normal slab
    def = common_def -- last one, no need to copy
    set_palette(def, "colorwallmounted")
    def.description = desc.." (deska)"
    def.tiles = {{name = tex, backface_culling = true}}
    def.drawtype = "nodebox"
    def.node_box = slab_nodebox
    def.selection_box = selection_box
    def.paramtype = "light"
    def.sunlight_propagates = true
    defs["ch_decor:"..name.."_slab"] = def

    table.insert(recipes, {
        output = "ch_decor:"..name.."_slab 9",
        recipe = {{"ch_decor:"..name}},
    })
    local row = {"ch_decor:"..name.."_slab", "ch_decor:"..name.."_slab", "ch_decor:"..name.."_slab"}
    table.insert(recipes, {
        output = "ch_decor:"..name,
        recipe = {row, row, row},
    })

    ch_core.register_nodes({}, defs, recipes)

    if tdef.allow_r90 then
        ch_core.register_shape_selector_group({
            nodes = {"ch_decor:"..name, "ch_decor:"..name.."_r90"},
            columns = 2,
        })
    end
end
