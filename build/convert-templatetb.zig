const std = @import("std");
const Io = std.Io;
const mem = std.mem;
const process = std.process;
const assert = std.debug.assert;
const Allocator = std.mem.Allocator;

fn usage(io: Io) noreturn {
    Io.File.stdout().writeStreamingAll(
        io,
        "usage: zinni-convert-templatetb [input_dir] [output_dir]\n",
    ) catch {};
    process.exit(1);
}

const template_tb_dir_path = "TemplateTb";

pub fn main(init: process.Init) !void {
    const arena = init.arena.allocator();
    const args = try init.minimal.args.toSlice(arena);

    const io = init.io;
    if (args.len != 3) usage(io);

    const inp_dir_path = args[1];
    const inp_dir = try Io.Dir.cwd().openDir(io, inp_dir_path, .{});
    defer inp_dir.close(io);

    const out_dir_path = args[2];
    const out_dir = try Io.Dir.cwd().openDir(io, out_dir_path, .{});
    defer out_dir.close(io);

    const gpa = init.gpa;
    try convertTemplateTbs(io, gpa, inp_dir, out_dir);
}

const template_tb_list: []const struct { []const u8, type } = &.{
    .{ "AvatarBaseTemplateTb", AvatarBaseTemplate },
    .{ "AvatarBattleTemplateTb", AvatarBattleTemplate },
    .{ "AvatarLevelAdvanceTemplateTb", AvatarLevelAdvanceTemplate },
    .{ "AvatarPassiveSkillTemplateTb", AvatarPassiveSkillTemplate },
    .{ "AvatarSpecialAwakenTemplateTb", AvatarSpecialAwakenTemplate },
    .{ "AvatarSkinBaseTemplateTb", AvatarSkinBaseTemplate },
    .{ "AvatarFormTemplateTb", AvatarFormTemplate },
    .{ "UnlockConfigTemplateTb", UnlockConfigTemplate },
    .{ "WeaponTemplateTb", WeaponTemplate },
    .{ "WeaponLevelTemplateTb", WeaponLevelTemplate },
    .{ "WeaponStarTemplateTb", WeaponStarTemplate },
    .{ "EquipmentTemplateTb", EquipmentTemplate },
    .{ "EquipmentLevelTemplateTb", EquipmentLevelTemplate },
    .{ "EquipmentSuitTemplateTb", EquipmentSuitTemplate },
    .{ "TeleportConfigTemplateTb", TeleportConfigTemplate },
    .{ "UrbanAreaMapTemplateTb", UrbanAreaMapTemplate },
    .{ "UrbanAreaMapGroupTemplateTb", UrbanAreaMapGroupTemplate },
    .{ "SectionConfigTemplateTb", SectionConfigTemplate },
    .{ "MainCityObjectTemplateTb", MainCityObjectTemplate },
    .{ "MainCityDefaultObjectTemplateTb", MainCityDefaultObjectTemplate },
    .{ "NPCTransformSplitTb", NpcTransform },
    .{ "ZoneInfoTemplateTb", ZoneInfoTemplate },
    .{ "LayerInfoTemplateTb", LayerInfoTemplate },
    .{ "BattleEventConfigTemplateTb", BattleEventConfigTemplate },
    .{ "PlayTypeMappingTemplateTb", PlayTypeMappingTemplate },
    .{ "HadalZoneQuestTemplateTb", HadalZoneQuestTemplate },
    .{ "ActivityBattleQuestTemplateTb", ActivityBattleQuestTemplate },
    .{ "BuddyBaseTemplateTb", BuddyBaseTemplate },
    .{ "BigScenePortalTemplateTb", BigScenePortalTemplate },
    .{ "CameraStickersTemplateTb", CameraStickersTemplate },
    .{ "PhotoAvatarSpecialGestureTemplateTb", PhotoAvatarSpecialGestureTemplate },
    .{ "PhotoFiltersCfgTemplateTb", PhotoFiltersCfgTemplate },
    .{ "PhotoFrameTemplateTb", PhotoFrameTemplate },
    .{ "DoubleEliteQuestTemplateTb", DoubleEliteQuestTemplate },
    .{ "BossBattleDifficultyTemplateTb", BossBattleDifficultyTemplate },
    .{ "BossBattleQuestTemplateTb", BossBattleQuestTemplate },
};

const AvatarBaseTemplate = struct {
    id: u32,
    code_name: String,
    audio_event_replace_param: String,
    unlockable: bool,

    // TODO: bonus points for build/compile-fbs.zig
    const Fbs = struct {
        id: fbs.Int(u32),
        code_name: fbs.String,
        name: fbs.Discard,
        full_name: fbs.Discard,
        audio_event_replace_param: fbs.String,
        audio_bank: fbs.Discard,
        hit_types: fbs.Discard,
        element_types: fbs.Discard,
        unk_1: fbs.Discard,
        gender: fbs.Discard,
        camp: fbs.Discard,
        unk_2: fbs.Discard,
        unk_3: fbs.Discard,
        unk_4: fbs.Discard,
        unk_5: fbs.Discard,
        unk_6: fbs.Discard,
        unk_7: fbs.Discard,
        unk_8: fbs.Discard,
        unlockable: fbs.Bool,
    };
};

const AvatarLevelAdvanceTemplate = struct {
    avatar_id: u32,
    id: u32,
    hp_max: i32,
    attack: i32,
    defence: i32,

    const Fbs = struct {
        avatar_id: fbs.Int(u32),
        id: fbs.Int(u32),
        min_level: fbs.Int(i32),
        max_level: fbs.Int(i32),
        hp_max: fbs.Int(i32),
        unk_5: fbs.Discard,
        unk_6: fbs.Discard,
        attack: fbs.Int(i32),
        defence: fbs.Int(i32),
    };
};

const AvatarPassiveSkillTemplate = struct {
    skill_id: u32,
    avatar_id: u32,
    min_passive_skill_level: u32,
    unlock_passive_skill_level: u32,
    properties: [2]Property,

    const array_defaults = struct {
        pub const properties: Property = .{ .id = 0, .value = 0 };
    };

    const Fbs = struct {
        skill_id: fbs.Int(u32),
        avatar_id: fbs.Int(u32),
        min_avatar_level: fbs.Int(u32),
        min_passive_skill_level: fbs.Int(u32),
        unlock_passive_skill_level: fbs.Int(u32),
        unk_5: fbs.Discard,
        unk_levelup: fbs.Discard,
        unk_7: fbs.Discard,
        unk_8: fbs.Discard,
        unk_9: fbs.Discard,
        unk_10: fbs.Discard,
        properties: fbs.StructArray(Property),
    };
};

const Property = extern struct {
    id: u32,
    value: i32,
};

const AvatarSpecialAwakenTemplate = struct {
    id: u32,
    avatar_id: u32,
    index: u32,

    const Fbs = struct {
        id: fbs.Int(u32),
        skill_ids: fbs.Discard,
        avatar_id: fbs.Int(u32),
        unk_3: fbs.Discard,
        index: fbs.Int(u32),
        unk_5: fbs.Discard,
        upgrade_item_ids: fbs.IntArray(u32),
        ability_desc: fbs.String,
        ability_name: fbs.String,
        level_show_name: fbs.String,
    };
};

const AvatarBattleTemplate = struct {
    id: u32,
    hp_max: i32,
    health_growth: i32,
    attack: i32,
    attack_growth: i32,
    defence: i32,
    defence_growth: i32,
    crit: i32,
    crit_damage: i32,
    crit_res: i32,
    crit_damage_res: i32,
    pen_rate: i32,
    pen_delta: i32,
    luck: i32,
    stun: i32,
    break_stun: i32,
    element_abnormal_power: i32,
    sp_bar_point: i32,
    sp_recover: i32,
    element_mystery: i32,
    rbl: i32,
    rbl_correction_factor: i32,
    rbl_probability: i32,
    weapon_type: i32,
    base_avatar_id: i32,
    rp_recover: i32,
    rp_max: i32,
    ep_recover: i32,
    ep_max: i32,
    sharp_critical_damage: i32,

    const Fbs = struct {
        id: fbs.Int(u32),
        unk_1: fbs.Discard,
        unk_2: fbs.Discard,
        unk_3: fbs.Discard,
        unk_4: fbs.Discard,
        unk_5: fbs.Discard,
        unk_6: fbs.Discard,
        unk_7: fbs.Discard,
        unk_8: fbs.Discard,
        unk_9: fbs.Discard,
        unk_10: fbs.Discard,
        avatar_piece_id: fbs.Discard,
        unk_12: fbs.Discard,
        unk_13: fbs.Discard,
        hp_max: fbs.Int(i32),
        health_growth: fbs.Int(i32),
        unk_16: fbs.Discard,
        unk_17: fbs.Discard,
        unk_18: fbs.Discard,
        unk_19: fbs.Discard,
        unk_20: fbs.Discard,
        attack: fbs.Int(i32),
        attack_growth: fbs.Int(i32),
        defence: fbs.Int(i32),
        defence_growth: fbs.Int(i32),
        crit: fbs.Int(i32),
        crit_damage: fbs.Int(i32),
        crit_res: fbs.Int(i32),
        crit_damage_res: fbs.Int(i32),
        pen_rate: fbs.Int(i32),
        pen_delta: fbs.Int(i32),
        luck: fbs.Int(i32),
        stun: fbs.Int(i32),
        break_stun: fbs.Int(i32),
        element_abnormal_power: fbs.Int(i32),
        sp_bar_point: fbs.Int(i32),
        sp_recover: fbs.Int(i32),
        element_mystery: fbs.Int(i32),
        rbl: fbs.Int(i32),
        rbl_correction_factor: fbs.Int(i32),
        rbl_probability: fbs.Int(i32),
        unk_41: fbs.Discard,
        unk_42: fbs.Discard,
        unk_43: fbs.Discard,
        unk_44: fbs.Discard,
        unk_45: fbs.Discard,
        unk_46: fbs.Discard,
        unk_47: fbs.Discard,
        unk_48: fbs.Discard,
        unk_49: fbs.Discard,
        unk_50: fbs.Discard,
        unk_51: fbs.Discard,
        unk_52: fbs.Discard,
        unk_53: fbs.Discard,
        unk_54: fbs.Discard,
        unk_55: fbs.Discard,
        unk_56: fbs.Discard,
        unk_57: fbs.Discard,
        unk_58: fbs.Discard,
        unk_59: fbs.Discard,
        unk_60: fbs.Discard,
        unk_61: fbs.Discard,
        unk_62: fbs.Discard,
        unk_63: fbs.Discard,
        unk_64: fbs.Discard,
        unk_65: fbs.Discard,
        unk_66: fbs.Discard,
        tags: fbs.Discard,
        unk_68: fbs.Discard,
        unk_69: fbs.Discard,
        unk_70: fbs.Discard,
        weapon_type: fbs.Int(i32),
        element: fbs.Discard,
        hit_type: fbs.Discard,
        unk_element_camp: fbs.Discard,
        unk_75: fbs.Discard,
        unk_76: fbs.Discard,
        unk_77: fbs.Discard,
        unk_78: fbs.Discard,
        base_avatar_id: fbs.Int(i32),
        unk_80: fbs.Discard,
        rp_max: fbs.Int(i32),
        rp_recover: fbs.Int(i32),
        unk_83: fbs.Discard,
        unk_84: fbs.Discard,
        awake_ids: fbs.Discard,
        root_bone: fbs.Discard,
        unk_87: fbs.Discard,
        ep_recover: fbs.Int(i32),
        ep_max: fbs.Int(i32),
        sharp_critical_damage: fbs.Int(i32),
    };
};

const AvatarSkinBaseTemplate = struct {
    id: u32,
    avatar_id: u32,
    name: String,

    const Fbs = struct {
        id: fbs.Int(u32),
        unk_1: fbs.Discard,
        unk_2: fbs.Discard,
        unk_3: fbs.Discard,
        avatar_id: fbs.Int(u32),
        unk_4: fbs.Discard,
        unk_5: fbs.Discard,
        unk_6: fbs.Discard,
        name: fbs.String,
    };
};

const AvatarFormTemplate = struct {
    id: u32,
    name: String,
    avatar_id: u32,

    const Fbs = struct {
        id: fbs.Int(u32),
        unk_1: fbs.Discard,
        name: fbs.String,
        index: fbs.Int(u32),
        avatar_id: fbs.Int(u32),
    };
};

const BuddyBaseTemplate = struct {
    id: u32,
    team_type: u32,
    ability_id: u32,

    const Fbs = struct {
        id: fbs.Int(u32),
        team_type: fbs.Int(u32),
        unk_2: fbs.Discard,
        unk_3: fbs.Discard,
        unk_4: fbs.Discard,
        unk_5: fbs.Discard,
        unk_6: fbs.Discard,
        unk_7: fbs.Discard,
        unk_8: fbs.Discard,
        unk_9: fbs.Discard,
        ability_id: fbs.Int(u32),
    };
};

const UnlockConfigTemplate = struct {
    id: i32,

    const Fbs = struct {
        id: fbs.Int(i32),
    };
};

const WeaponTemplate = struct {
    id: u32,
    weapon_name: String,
    avatar_id: u32,
    base_property: Property,
    rand_property: Property,

    const Fbs = struct {
        id: fbs.Int(u32),
        weapon_name: fbs.String,
        unk_missing_field: fbs.Discard,
        base_property: fbs.Struct(Property),
        rand_property: fbs.Struct(Property),
        star_limit: fbs.Discard,
        exp_recycle: fbs.Discard,
        weapon_script_config: fbs.Discard,
        weapon_ui_model: fbs.Discard,
        unk_1: fbs.Discard,
        unk_missing_field_2: fbs.Discard,
        unk_weapon_path: fbs.Discard,
        unk_missing_field_3: fbs.Discard,
        refine_initial: fbs.Discard,
        refine_limit: fbs.Discard,
        unk_missing_field_4: fbs.Discard,
        unk_missing_field_5: fbs.Discard,
        unk_string_with_values: fbs.Discard,
        unk_missing_field_6: fbs.Discard,
        unk_2: fbs.Discard,
        weapon_desc: fbs.Discard,
        weapon_release_tag: fbs.Discard,
        unk_empty_string: fbs.Discard,
        avatar_id: fbs.Int(u32),
    };
};

const WeaponLevelTemplate = struct {
    rarity: u32,
    level: u32,
    rate: u32,
    exp: u32,

    const Fbs = struct {
        rarity: fbs.Int(u32),
        level: fbs.Int(u32),
        rate: fbs.Int(u32),
        exp: fbs.Int(u32),
    };
};

const WeaponStarTemplate = struct {
    rarity: u32,
    star: u32,
    min_level: u32,
    max_level: u32,
    base_rate: u32,
    rand_rate: u32,

    const Fbs = struct {
        rarity: fbs.Int(u32),
        star: fbs.Int(u32),
        min_level: fbs.Int(u32),
        max_level: fbs.Int(u32),
        base_rate: fbs.Int(u32),
        rand_rate: fbs.Int(u32),
    };
};

const EquipmentTemplate = struct {
    id: u32,

    const Fbs = struct {
        id: fbs.Int(u32),
    };
};

const EquipmentLevelTemplate = struct {
    rarity: u32,
    level: u32,
    enhance_rate: i32,

    const Fbs = struct {
        rarity: fbs.Int(u32),
        level: fbs.Int(u32),
        enhance_rate: fbs.Int(i32),
    };
};

const EquipmentSuitTemplate = struct {
    id: u32,
    primary_condition: u32,
    primary_suit_properties: [2]Property,

    const array_defaults = struct {
        const primary_suit_properties: Property = .{ .id = 0, .value = 0 };
    };

    const Fbs = struct {
        id: fbs.Int(u32),
        name: fbs.String,
        primary_condition: fbs.Int(u32),
        unk_3: fbs.Discard,
        primary_suit_ability: fbs.Int(u32),
        primary_description: fbs.String,
        secondary_condition: fbs.Int(u32),
        unk_7: fbs.Discard,
        secondary_suit_ability: fbs.Int(u32),
        secondary_description: fbs.String,
        suit_icon: fbs.String,
        suit_story: fbs.String,
        suit_filter_option: fbs.String,
        suit_item_icon: fbs.String,
        unk_14: fbs.Discard,
        order: fbs.Discard,
        unk_16: fbs.Discard,
        unk_17: fbs.Discard,
        unk_18: fbs.Discard,
        unk_19: fbs.Discard,
        unk_20: fbs.Discard,
        unk_21: fbs.Discard,
        primary_suit_properties: fbs.StructArray(Property),
    };
};

const TeleportConfigTemplate = struct {
    id: i32,
    client_visible: u32,

    const Fbs = struct {
        id: fbs.Int(i32),
        unk_1: fbs.Discard,
        client_visible: fbs.Int(u32),
    };
};

const UrbanAreaMapTemplate = struct {
    id: u32,

    const Fbs = struct {
        id: fbs.Int(u32),
    };
};

const UrbanAreaMapGroupTemplate = struct {
    id: u32,

    const Fbs = struct {
        id: fbs.Int(u32),
    };
};

const SectionConfigTemplate = struct {
    id: u32,
    default_transform: String,
    display_name: String,

    const Fbs = struct {
        id: fbs.Int(u32),
        photo_name: fbs.String,
        tag_name: fbs.String,
        default_transform: fbs.String,
        alternative_transform: fbs.String,
        unk_1: fbs.Discard,
        display_name: fbs.String,
    };
};

const MainCityObjectTemplate = struct {
    id: u32,
    create_position: String,
    default_interact_ids: [2]u32,

    const array_defaults = struct {
        pub const default_interact_ids: u32 = 0;
    };

    const Fbs = struct {
        id: fbs.Int(u32),
        npc_id: fbs.Int(u32),
        create_position: fbs.String,
        create_type: fbs.Discard,
        npc_name: fbs.Discard,
        unk_0: fbs.Discard,
        unk_1: fbs.Discard,
        dialogue: fbs.Discard,
        interact_name: fbs.Discard,
        interact_shape: fbs.Discard,
        interact_scale: fbs.Discard,
        secondary_interact_shape: fbs.Discard,
        secondary_interact_scale: fbs.Discard,
        fan_interact_param: fbs.Discard,
        focus_interact_scale: fbs.Discard,
        unk_2: fbs.Discard,
        unk_3: fbs.Discard,
        unk_4: fbs.Discard,
        unk_5: fbs.Discard,
        unk_6: fbs.Discard,
        unk_7: fbs.Discard,
        unk_8: fbs.Discard,
        unk_9: fbs.Discard,
        unk_10: fbs.Discard,
        unk_11: fbs.Discard,
        unk_12: fbs.Discard,
        unk_13: fbs.Discard,
        unk_14: fbs.Discard,
        unk_15: fbs.Discard,
        unk_16: fbs.Discard,
        unk_17: fbs.Discard,
        unk_18: fbs.Discard,
        unk_19: fbs.Discard,
        unk_20: fbs.Discard,
        unk_21: fbs.Discard,
        unk_22: fbs.Discard,
        unk_23: fbs.Discard,
        unk_24: fbs.Discard,
        unk_25: fbs.Discard,
        unk_26: fbs.Discard,
        unk_27: fbs.Discard,
        default_interact_ids: fbs.IntArray(u32),
    };
};

const MainCityDefaultObjectTemplate = struct {
    id: u32,

    const Fbs = struct {
        id: fbs.Int(u32),
        primary_condition: fbs.String,
        secondary_condition: fbs.String,
    };
};

const NpcTransform = struct {
    name_hash: u64,
    section_id: u32,

    const Fbs = struct {
        name_hash: fbs.Int(u64),
        unk_1: fbs.Int(u32),
        section_id: fbs.Int(u32),
    };
};

const ZoneInfoTemplate = struct {
    id: u32,
    layer_id: u32,
    layer_index: u32,
    group_id: u32,
    entrance_id: u32,
    sub_layer_index: u32,

    const Fbs = struct {
        id: fbs.Int(u32),
        friendly_name: fbs.String,
        on_schedule: fbs.Bool,
        name: fbs.String,
        layer_id: fbs.Int(u32),
        layer_index: fbs.Int(u32),
        unk_6: fbs.Discard,
        unk_7: fbs.Discard,
        unk_8: fbs.Discard,
        group_id: fbs.Int(u32),
        base_zone_id: fbs.Int(u32),
        entrance_id: fbs.Int(u32),
        unk_12: fbs.Discard,
        time_period_list: fbs.Discard,
        unk_13: fbs.Discard,
        sub_layer_index: fbs.Int(u32),
        unk_15: fbs.Discard,
    };
};

const LayerInfoTemplate = struct {
    id: u32,
    room_ids: [2]u32,

    const array_defaults = struct {
        pub const room_ids: u32 = 0;
    };

    const Fbs = struct {
        id: fbs.Int(u32),
        unk_1: fbs.Discard,
        unk_2: fbs.Discard,
        unk_3: fbs.Discard,
        unk_4: fbs.Discard,
        unk_5: fbs.Discard,
        unk_6: fbs.Discard,
        unk_7: fbs.Discard,
        monster_level: fbs.Discard,
        unk_9: fbs.Discard,
        unk_10: fbs.Discard,
        battle_failed_text: fbs.Discard,
        goal_type: fbs.Discard,
        unk_11: fbs.Discard,
        unk_12: fbs.Discard,
        unk_13: fbs.Discard,
        room_ids: fbs.IntArray(u32),
    };
};

const BattleEventConfigTemplate = struct {
    id: u32,
    local_play_type: u32,

    const Fbs = struct {
        id: fbs.Int(u32),
        level_design_id: fbs.Int(u32),
        unk_1: fbs.Discard,
        unk_2: fbs.Discard,
        unk_3: fbs.Discard,
        local_play_type: fbs.Int(u32),
    };
};

const PlayTypeMappingTemplate = struct {
    id: u32,
    local_play_type: u32,

    const Fbs = struct {
        id: fbs.Int(u32),
        local_play_type: fbs.Int(u32),
    };
};

const HadalZoneQuestTemplate = struct {
    id: u32,
    layer_id: u32,

    const Fbs = struct {
        id: fbs.Int(u32),
        layer_id: fbs.Int(u32),
    };
};

const ActivityBattleQuestTemplate = struct {
    id: u32,
    battle_event_id: u32,

    const Fbs = struct {
        id: fbs.Int(u32),
        battle_event_id: fbs.Int(u32),
    };
};

const BigScenePortalTemplate = struct {
    id: u32,
    area_id: u32,

    const Fbs = struct {
        id: fbs.Int(u32),
        unk_2: fbs.Discard,
        unk_3: fbs.Discard,
        unk_4: fbs.Discard,
        unk_5: fbs.Discard,
        unk_6: fbs.Discard,
        unk_7: fbs.Discard,
        unk_8: fbs.Discard,
        area_id: fbs.Int(u32),
    };
};

const CameraStickersTemplate = struct {
    id: u32,

    const Fbs = struct {
        id: fbs.Int(u32),
    };
};

const PhotoAvatarSpecialGestureTemplate = struct {
    id: u32,

    const Fbs = struct {
        id: fbs.Int(u32),
    };
};

const PhotoFiltersCfgTemplate = struct {
    id: u32,

    const Fbs = struct {
        id: fbs.Int(u32),
    };
};

const PhotoFrameTemplate = struct {
    id: u32,

    const Fbs = struct {
        unk_0: fbs.Discard,
        unk_1: fbs.Discard,
        thumbnail_path: fbs.Discard,
        inner_asset_path: fbs.Discard,
        outer_asset_path: fbs.Discard,
        id: fbs.Int(u32),
    };
};

const DoubleEliteQuestTemplate = struct {
    id: u32,
    battle_event_id: u32,

    const Fbs = struct {
        id: fbs.Int(u32),
        unk_1: fbs.Discard,
        unk_2: fbs.Discard,
        unk_3: fbs.Discard,
        unk_4: fbs.Discard,
        unk_5: fbs.Discard,
        unk_6: fbs.Discard,
        unk_7: fbs.Discard,
        unk_8: fbs.Discard,
        unk_9: fbs.Discard,
        unk_10: fbs.Discard,
        unk_11: fbs.Discard,
        unk_12: fbs.Discard,
        unk_13: fbs.Discard,
        unk_14: fbs.Discard,
        unk_15: fbs.Discard,
        unk_16: fbs.Discard,
        battle_event_id: fbs.Int(u32),
    };
};

const BossBattleDifficultyTemplate = struct {
    id: u32,
    battle_type: u32,

    const Fbs = struct {
        id: fbs.Int(u32),
        battle_type: fbs.Int(u32),
    };
};

const BossBattleQuestTemplate = struct {
    id: u32,
    battle_event_id: u32,

    const Fbs = struct {
        id: fbs.Int(u32),
        unk_1: fbs.Discard,
        battle_event_id: fbs.Int(u32),
    };
};

fn fieldsOrderedByAlignment(comptime T: type) bool {
    const field_types = @typeInfo(T).@"struct".field_types;
    comptime var prev_alignment = @alignOf(BackingType(field_types[0]));

    inline for (field_types[1..]) |FieldType| {
        const alignment = @alignOf(BackingType(FieldType));
        if (prev_alignment < alignment) return false;
        prev_alignment = alignment;
    }

    return true;
}

fn convertTemplateTbs(io: Io, gpa: Allocator, inp_dir: Io.Dir, out_dir: Io.Dir) !void {
    var arena_instance: std.heap.ArenaAllocator = .init(gpa);
    defer arena_instance.deinit();
    const arena = arena_instance.allocator();

    var out_write_buffer: [4096]u8 = undefined;

    inline for (template_tb_list) |template_tb_entry| {
        defer _ = arena_instance.reset(.retain_capacity);
        const file_name_stem, const Template = template_tb_entry;
        const file_name_bin = file_name_stem ++ ".bin";

        const inp_bytes = try inp_dir.readFileAlloc(io, file_name_bin, gpa, .unlimited);
        defer gpa.free(inp_bytes);

        const Root = struct { data: []const fbs.Table(Template.Fbs) };
        const parsed = try parseFlatbuffer(Root, arena, inp_bytes);

        const out_file = try out_dir.createFile(io, file_name_stem, .{});
        defer out_file.close(io);

        var out_file_writer = out_file.writer(io, &out_write_buffer);
        convertTemplateList(
            arena,
            Template,
            inp_bytes,
            parsed.data,
            &out_file_writer.interface,
        ) catch |err| switch (err) {
            error.WriteFailed => return out_file_writer.err.?,
            else => |e| return e,
        };
    }
}

const fbs = struct {
    pub fn Table(comptime S: type) type {
        return struct {
            base: usize,
            fields: S,

            pub const Struct = S;
        };
    }

    pub const Discard = struct {
        offset: u16,
    };

    pub fn Int(comptime T: type) type {
        return struct {
            offset: u16,

            pub fn read(int: @This(), buffer: []const u8, table_base: usize) T {
                if (int.offset == 0) return 0;
                const ptr = buffer[table_base + int.offset ..][0..@sizeOf(T)];
                return mem.readInt(T, ptr, .little);
            }
        };
    }

    pub fn IntArray(comptime T: type) type {
        return struct {
            offset: u16,

            pub fn copyInto(
                array: @This(),
                buffer: []const u8,
                table_base: usize,
                into: []T,
            ) void {
                if (array.offset == 0) return;

                const payload_offset_ptr = buffer[table_base + array.offset ..][0..4];
                const payload_offset = mem.readInt(i32, payload_offset_ptr, .little);
                const payload_pos: usize = @intCast(@as(
                    isize,
                    @intCast(table_base + array.offset),
                ) + payload_offset);

                const count_ptr = buffer[payload_pos..][0..@sizeOf(u32)];
                const count = mem.readInt(u32, count_ptr, .little);

                assert(count <= into.len);

                const items_base = buffer[payload_pos + @sizeOf(u32) ..];
                for (into[0..count], 0..count) |*dest, index| {
                    const item_ptr = items_base[@sizeOf(T) * index ..][0..@sizeOf(T)];
                    dest.* = mem.readInt(u32, item_ptr, .little);
                }
            }
        };
    }

    pub const String = struct {
        offset: u16,

        pub fn read(string: *const fbs.String, buffer: []const u8, table_base: usize) []const u8 {
            if (string.offset == 0) return "";

            const payload_offset_ptr = buffer[table_base + string.offset ..][0..4];
            const payload_offset = mem.readInt(i32, payload_offset_ptr, .little);

            const payload =
                buffer[@intCast(@as(isize, @intCast(table_base + string.offset)) + payload_offset)..];
            const len = mem.readInt(u32, payload[0..4], .little);
            return payload[4..][0..len];
        }
    };

    pub const Bool = struct {
        offset: u16,

        pub fn read(@"bool": *const Bool, buffer: []const u8, table_base: usize) bool {
            if (@"bool".offset == 0) return false;
            return buffer[table_base + @"bool".offset] != 0;
        }
    };

    pub fn Struct(comptime T: type) type {
        return struct {
            offset: u16,

            pub fn read(
                @"struct": *const @This(),
                buffer: []const u8,
                table_base: usize,
            ) T {
                var cursor = buffer[table_base + @"struct".offset ..];
                var result: T = undefined;

                inline for (
                    @typeInfo(T).@"struct".field_names,
                    @typeInfo(T).@"struct".field_types,
                ) |field_name, FieldType| {
                    assert(@typeInfo(FieldType) == .int); // TODO

                    defer cursor = cursor[@sizeOf(FieldType)..];
                    @field(result, field_name) = mem.readInt(
                        FieldType,
                        cursor[0..@sizeOf(FieldType)],
                        .little,
                    );
                }

                return result;
            }
        };
    }

    pub fn StructArray(comptime T: type) type {
        return struct {
            offset: u16,

            pub fn copyInto(
                @"struct": *const @This(),
                buffer: []const u8,
                table_base: usize,
                into: []T,
            ) void {
                if (@"struct".offset == 0) return;

                const payload_offset_ptr = buffer[table_base + @"struct".offset ..][0..4];
                const payload_offset = mem.readInt(i32, payload_offset_ptr, .little);
                const payload_pos: usize = @intCast(@as(
                    isize,
                    @intCast(table_base + @"struct".offset),
                ) + payload_offset);

                const count_ptr = buffer[payload_pos..][0..@sizeOf(u32)];
                const count = mem.readInt(u32, count_ptr, .little);

                assert(count <= into.len);

                const items_base = buffer[payload_pos + @sizeOf(u32) ..];
                for (into[0..count], 0..count) |*dest, index| {
                    var cursor = items_base[@sizeOf(T) * index ..];

                    inline for (
                        @typeInfo(T).@"struct".field_names,
                        @typeInfo(T).@"struct".field_types,
                    ) |field_name, FieldType| {
                        assert(@typeInfo(FieldType) == .int); // TODO

                        defer cursor = cursor[@sizeOf(FieldType)..];
                        @field(dest, field_name) = mem.readInt(
                            FieldType,
                            cursor[0..@sizeOf(FieldType)],
                            .little,
                        );
                    }
                }
            }
        };
    }
};

fn parseFlatbuffer(comptime Root: type, arena: Allocator, bytes: []const u8) Allocator.Error!Root {
    const root_offset: u31 = @intCast(mem.readInt(i32, bytes[0..4], .little));
    const root_vtable_offset = root_offset - mem.readInt(i32, bytes[root_offset..][0..4], .little);
    comptime assert(@typeInfo(Root).@"struct".field_names.len == 1); // TODO

    const first_field_offset = mem.readInt(
        u16,
        bytes[@intCast(root_vtable_offset + 2)..][0..2],
        .little,
    );

    const Slice = @typeInfo(Root).@"struct".field_types[0];
    const Item = @typeInfo(Slice).pointer.child;
    const Struct = Item.Struct;

    const item_count_offset: usize = @intCast(root_offset + first_field_offset);
    const item_count = mem.readInt(u32, bytes[item_count_offset..][0..4], .little);
    const items_base = item_count_offset + @sizeOf(u32);

    const items_slice = try arena.alloc(Item, item_count);
    for (items_slice, 0..) |*item, item_index| {
        const item_slot = items_base + item_index * @sizeOf(u32);
        const item_offset = mem.readInt(u32, bytes[item_slot..][0..4], .little);

        item.base = item_slot + item_offset;

        const vtable_sub_ptr = bytes[item_slot + item_offset ..][0..4];
        const item_vtable_sub = mem.readInt(i32, vtable_sub_ptr, .little);
        const item_vtable_base =
            bytes[@intCast(@as(isize, @intCast(item_slot + item_offset)) - item_vtable_sub)..];

        const item_vtable_size = mem.readInt(u16, item_vtable_base[0..2], .little);

        inline for (@typeInfo(Struct).@"struct".field_names, 0..) |field_name, field_index| {
            const offset_pos = 4 + field_index * @sizeOf(u16);

            if (offset_pos + @sizeOf(u16) > item_vtable_size) {
                @field(item.fields, field_name) = .{ .offset = 0 };
            } else {
                const field_offset =
                    mem.readInt(u16, item_vtable_base[offset_pos..][0..2], .little);

                @field(item.fields, field_name) = .{ .offset = field_offset };
            }
        }
    }

    return .{ .data = items_slice };
}

const String = enum(u32) {
    empty = std.math.maxInt(u32),
    _,

    const Table = struct {
        interned: std.array_hash_map.String(String),
        bytes: std.ArrayList(u8),

        pub const init: Table = .{
            .interned = .empty,
            .bytes = .empty,
        };

        pub fn put(
            table: *String.Table,
            gpa: Allocator,
            slice: []const u8,
        ) Allocator.Error!String {
            if (slice.len == 0) return .empty;

            if (table.interned.get(slice)) |string| {
                assert(string != .empty);
                return string;
            }

            try table.bytes.ensureUnusedCapacity(gpa, slice.len + 1);
            try table.interned.ensureUnusedCapacity(gpa, 1);
            errdefer comptime unreachable;

            const string: String = @fromBackingInt(@intCast(table.bytes.items.len));
            assert(string != .empty); // overflow

            table.bytes.appendSliceAssumeCapacity(slice);
            table.bytes.appendAssumeCapacity(0);
            table.interned.putAssumeCapacity(slice, string);
            return string;
        }
    };
};

fn BackingType(comptime T: type) type {
    return switch (T) {
        []const u8 => String,
        else => T,
    };
}

/// The output is the following:
/// HEADER: item count (u32), `Offsets` (an u32 for each field)
/// PAYLOAD: struct-of-arrays, []const u8 are indices into `STRING_TABLE`
/// STRING_TABLE: zero-terminated-strings
fn convertTemplateList(
    arena: Allocator,
    comptime Template: type,
    buffer_fbs: []const u8,
    list_fbs: []const fbs.Table(Template.Fbs),
    output: *Io.Writer,
) !void {
    comptime assert(fieldsOrderedByAlignment(Template));

    const field_types = @typeInfo(Template).@"struct".field_types;
    const field_names = @typeInfo(Template).@"struct".field_names;
    const Offsets = @Struct(.@"extern", null, field_names, &@splat(u32), &@splat(.{}));
    const item_count: u32 = @intCast(list_fbs.len);

    var offsets: Offsets = undefined;

    var position: u32 = 0;
    inline for (field_types, field_names) |FieldType, field_name| {
        @field(offsets, field_name) = position;
        position += @sizeOf(BackingType(FieldType)) * item_count;
    }

    var string_table: String.Table = .init;
    const struct_of_arrays = try arena.alloc([]const u8, field_names.len);

    inline for (field_types, field_names, struct_of_arrays) |FieldType, field_name, *array| {
        const field_values = try arena.alloc(BackingType(FieldType), item_count);

        for (list_fbs, field_values) |template_fbs, *field_value| {
            const fbs_field = @field(template_fbs.fields, field_name);

            switch (FieldType) {
                String => {
                    const slice = fbs_field.read(buffer_fbs, template_fbs.base);
                    field_value.* = try string_table.put(arena, slice);
                },
                else => switch (@typeInfo(FieldType)) {
                    .int, .bool, .float, .@"struct" => {
                        field_value.* = fbs_field.read(buffer_fbs, template_fbs.base);
                    },
                    .array => {
                        const default_value = @field(Template.array_defaults, field_name);
                        @memset(field_value, default_value);

                        fbs_field.copyInto(buffer_fbs, template_fbs.base, field_value);
                    },
                    else => @compileError("Unsupported field type: " ++ @typeName(FieldType)),
                },
            }
        }

        array.* = @ptrCast(field_values);
    }

    const first_field_alignment = @alignOf(BackingType(field_types[0]));
    const post_header = @sizeOf(u32) + @sizeOf(Offsets);
    const post_header_aligned = mem.alignForward(usize, post_header, first_field_alignment);
    const post_header_padding = post_header_aligned - post_header;

    try output.writeAll(@ptrCast(&item_count)); // item count
    try output.writeAll(@ptrCast(&offsets));
    try output.splatByteAll(0, post_header_padding);
    try output.writeVecAll(struct_of_arrays);
    try output.writeAll(string_table.bytes.items);
    try output.flush();
}
