ch_base.open_mod(minetest.get_current_modname())
local S = minetest.get_translator("morelights_extras")

minetest.register_node("morelights_extras:f_block", {
    description = S("Futuristic Light Block"),
    tiles = {"morelights_extras_f_block.png"},
    paramtype = "light",
    light_source = minetest.LIGHT_MAX,
    groups = {cracky = 2, oddly_breakable_by_hand = 3, handy = 1},
    _mcl_hardness = 0.3,
    sounds = morelights.sounds.glass
})

do
    local def = {
        description = S("Grass Light"),
        tiles = {
            "default_grass.png^(morelights_extras_blocklight.png^[resize:128x128)",
            "default_dirt.png",
            "default_dirt.png^default_grass_side.png"
        },
        paramtype = "light",
        light_source = 12,
        groups = {
            cracky = 2,
            oddly_breakable_by_hand = 3,
            handy = 1,
            soil = 1,
        },
        _mcl_hardness = 0.3,
        sounds = morelights.sounds.glass
    }

    if morelights.game == "mineclone2" then
        -- For MineClone 2, use node coloring to match environment.
        -- See the mcl_core:dirt_with_grass definition in
        -- ITEMS/mcl_core/nodes_base.lua.
        def.tiles = {
            "mcl_core_grass_block_top.png",
            {name = "default_dirt.png", color = "#FFFFFF"}
        }
        def.overlay_tiles = {
            {name = "morelights_extras_blocklight.png", color = "#FFFFFF"},
            "",
            {
                name = "mcl_core_grass_block_side_overlay.png",
                tileable_vertical = false
            }
        }
        def.paramtype2 = "color"
        def.palette = "mcl_core_palette_grass.png"
        def.palette_index = 0
        def.color = "#55aa60"
        def.drop = "morelights_extras:dirt_with_grass"

        def.on_construct = function(pos)
            local node = minetest.get_node(pos)
            if node.param2 == 0 then
                local grass_node = mcl_core.get_grass_block_type(pos)
                if grass_node.param2 ~= 0 then
                    minetest.set_node(pos, {
                        name = "morelights_extras:dirt_with_grass",
                        param2 = grass_node.param2
                    })
                end
            end
        end
    elseif morelights.game == "hades_revisited" then
        -- For Hades Revisited, grass color is seasonal.
        -- See hades_core/dirt.lua, ABM in hades_core/functions.lua.
        def.tiles = {
            "hades_core_grass_cover_colorable.png",
            {name = "default_dirt.png", color = "#FFFFFF"},
        }
        def.overlay_tiles = {
            {name = "morelights_extras_blocklight.png", color = "#FFFFFF"},
            "",
            {
                name = "hades_core_grass_side_cover_colorable.png",
                tileable_vertical = false
            },
        }
        def.paramtype2 = "color"
        def.palette = "hades_core_palette_grass.png"
        def.palette_index = 0
        def.color = "#acef6a"
        -- To enable seasonal grass coloring.
        def.groups.dirt_with_grass = 1
        -- To prevent color retention on digging.
        def.drop = "morelights_extras:dirt_with_grass"

        def.on_place = function(itemstack, placer, pointed_thing)
            local param2 = hades_core.get_seasonal_grass_color_param2()
            return minetest.item_place(itemstack, placer, pointed_thing, param2)
        end
    end

    minetest.register_node("morelights_extras:dirt_with_grass", def)
end

do
    local tile = "default_stone_block.png"
    if morelights.game == "mineclone2" then
        tile = "mcl_stairs_stone_slab_top.png"
    end

    minetest.register_node("morelights_extras:stone_block", {
        description = S("Stone Block Light"),
        tiles = {tile .. "^(morelights_extras_blocklight.png^[resize:64x64)"},
        paramtype = "light",
        light_source = 12,
        groups = {cracky = 2, oddly_breakable_by_hand = 3, handy = 1},
        _mcl_hardness = 0.3,
        sounds = morelights.sounds.glass
    })
end

do
    local tile = "default_sandstone_block.png"
    if morelights.game == "mineclone2" then
        tile = "mcl_core_sandstone_smooth.png"
    elseif morelights.game == "hades_revisited" then
        tile = "default_sandstone.png"
    end

    minetest.register_node("morelights_extras:sandstone_block", {
        description = S("Sandstone Block Light"),
        tiles = {tile .. "^(morelights_extras_blocklight.png^[resize:32x32)"},
        paramtype = "light",
        light_source = 12,
        groups = {cracky = 2, oddly_breakable_by_hand = 3, handy = 1},
        _mcl_hardness = 0.3,
        sounds = morelights.sounds.glass
    })
end

local a = morelights.craft_items

ch_core.register_nodes({
    drawtype = "nodebox",
    walkable = false,
    tiles = {"morelights_metal_dark.png"},
    overlay_tiles = {"", "morelights_extras_stairlight.png", "", "", "morelights_extras_stairlight.png"},
    inventory_image = "morelights_extras_stairlight_inv.png",
    wield_image = "morelights_extras_stairlight_inv.png",
    paramtype = "light",
    paramtype2 = "facedir",
    light_source = 10,
    sunlight_propagates = true,
    _mcl_hardness = 0.15,
    node_placement_prediction = "",
    sounds = morelights.sounds.glass,

    on_construct = function(pos)
        core.get_meta(pos):set_string("infotext", S("Stair Light (place on stairs)"))
    end,
    on_place = function(itemstack, placer, pointed_thing, ...)
        if pointed_thing.type == "node" then
            local new_above = vector.offset(pointed_thing.under, 0, 1, 0)
            if core.get_node_or_nil(new_above) ~= nil then
                pointed_thing.above = new_above
            end
        end
        return core.item_place_node(itemstack, placer, pointed_thing, ...)
    end,
}, {
    ["morelights_extras:stairlight"] = {
        description = S("Stair Light 2 (place on stairs)"),
        node_box = {
            type = "fixed",
            fixed = {-1/4, -13/16, -1/16, 1/4, -11/16, 0}
        },
        selection_box = {
            type = "fixed",
            fixed = {
                {-1/4, -13/16, -1/16, 1/4, -11/16, 0},
                {-1/8, -1/8, -1/16, 1/8, 1/8, 1/16},
            }
        },
        groups = {cracky = 2, oddly_breakable_by_hand = 3, handy = 1},
    },
    ["morelights_extras:stairlight_3"] = {
        description = S("Stair Light 3 (place on stairs)"),
        overlay_tiles = {"", "[combine:16x16:0,-1=morelights_extras_stairlight.png", "", "", "[combine:16x16:0,-1=morelights_extras_stairlight.png"},
        node_box = {
            type = "fixed",
            fixed = {-1/4, -13/16 + 1/16, -1/16 + 0.16666, 1/4, -11/16 + 1 /16, 0 + 0.16666}
        },
        selection_box = {
            type = "fixed",
            fixed = {
                {-1/4, -13/16 + 1/16, -1/16 + 0.16666, 1/4, -11/16 + 1/16, 0 + 0.16666},
                {-1/8, -1/8, -1/16, 1/8, 1/8, 1/16},
            }
        },
        groups = {cracky = 2, oddly_breakable_by_hand = 3, handy = 1},
    },
}, {
    {
        output = "morelights_extras:stairlight_3",
        recipe = {
            {a.steel, "morelights:bulb", a.steel}
        }
    }, {
        output = "morelights_extras:stairlight_3",
        recipe = {{"morelights_extras:stairlight"}},
    }, {
        output = "morelights_extras:stairlight",
        recipe = {{"morelights_extras:stairlight_3"}},
    }
})

ch_core.register_shape_selector_group({
    nodes = {"morelights_extras:stairlight", "morelights_extras:stairlight_3"},
    columns = 2,
})

--
-- Craft recipes
--


minetest.register_craft({
    output = "morelights_extras:f_block",
    recipe = {
        {a.crystal_fragment, a.steel, a.crystal_fragment},
        {a.glass_pane, "morelights:bulb", a.glass_pane},
        {a.crystal_fragment, a.steel, a.crystal_fragment}
    }
})

minetest.register_craft({
    output = "morelights_extras:dirt_with_grass",
    recipe = {
        {"", a.glass_pane, ""},
        {"", "morelights:bulb", ""},
        {a.grass, a.dirt, ""}
    }
})

minetest.register_craft({
    output = "morelights_extras:stone_block",
    recipe = {
        {"", a.glass_pane, ""},
        {"", "morelights:bulb", ""},
        {"", a.stone_block, ""}
    }
})

minetest.register_craft({
    output = "morelights_extras:sandstone_block",
    recipe = {
        {"", a.glass_pane, ""},
        {"", "morelights:bulb", ""},
        {"", a.sandstone_block, ""}
    }
})

ch_base.close_mod(minetest.get_current_modname())
