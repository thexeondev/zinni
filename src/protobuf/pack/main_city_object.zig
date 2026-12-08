const std = @import("std");
const ArrayList = std.ArrayList;

const zinni = @import("../../zinni.zig");
const protobuf = zinni.protobuf;
const gen = zinni.protobuf.gen;
const templates = zinni.templates;
const multi_array = zinni.multi_array;
const StaticIntMap = zinni.StaticIntMap;

pub const NpcInfo = if (protobuf.features.hall_npcs) gen.NpcInfo else void;

pub const Options = struct {
    buffer: *Buffer,
    section_id: u32,
};

pub const Buffer = struct {
    npcs: multi_array.Bounded(Npc, npc_count_max),

    const npc_count_max = templates.MainCityDefaultObject.table.count;

    pub const Npc = struct {
        npc_info: NpcInfo,
        interact_info: if (protobuf.features.hall_npcs) protobuf.KeyValue(u32, gen.InteractInfo) else void,
        interact_target: if (protobuf.features.hall_npcs) gen.InteractTarget else void,
    };

    pub const init: Buffer = .{
        .npcs = .empty,
    };
};

const custom_interact_id_by_object_tag: StaticIntMap(u32, u32) = .initComptime(&.{
    .{ 102302, 15001108 }, // RC
    .{ 102102, 15001109 }, // NH
});

/// Returned slice refers to `options.buffer`.
pub fn pack(options: Options) []NpcInfo {
    for (templates.MainCityDefaultObject.table.items(.tag)) |object_tag| {
        const object_template_index = templates.MainCityObject.table.getIndexByKey(object_tag) orelse
            continue;

        const transform_name = templates.MainCityObject.table.getString(
            templates.MainCityObject.table.items(.create_position)[object_template_index],
        );

        const transform_index = templates.NpcTransform.getIndexByName(transform_name) orelse
            continue;

        const object_section_id = templates.NpcTransform.table.items(.section_id)[transform_index];
        if (object_section_id != options.section_id) continue;

        packOne(
            options.buffer.npcs.addOneAssumeCapacity(),
            object_template_index,
            custom_interact_id_by_object_tag.get(object_tag),
        );
    }

    return options.buffer.npcs.items(.npc_info);
}

fn packOne(
    out: multi_array.Item(Buffer.Npc),
    object_template_index: u32,
    custom_interact_id_maybe: ?u32,
) void {
    const object_tag = templates.MainCityObject.table.items(.tag)[object_template_index];

    const default_interact_ids =
        templates.MainCityObject.table.items(.default_interact_ids)[object_template_index];

    var interacts: ArrayList(protobuf.KeyValue(u32, gen.InteractInfo)) =
        .initBuffer(out.interact_info[0..1]);

    const interact_id_maybe: ?u32 = interact_id: {
        if (custom_interact_id_maybe) |custom|
            break :interact_id custom;

        if (default_interact_ids[0].unwrap()) |default|
            break :interact_id default;

        break :interact_id null;
    };

    if (interact_id_maybe) |interact_id| {
        out.interact_target.* = @fromBackingInt(2); // NPC

        interacts.appendAssumeCapacity(.{
            .key = interact_id,
            .value = .{
                .tag_id = @intCast(object_tag),
                .interact_target_list = out.interact_target[0..1],
                .scale_x = 1,
                .scale_y = 1,
                .scale_z = 1,
                .scale_w = 1,
                .scale_r = 1,
            },
        });
    }

    out.npc_info.* = .{
        .npc_id = object_tag,
        .is_active = true,
        .interacts_info = interacts.items,
    };
}
