const std = @import("std");
const ArrayList = std.ArrayList;

const zigie = @import("../zigie.zig");
const client = zigie.client;
const Player = zigie.Player;
const Session = zigie.Session;
const templates = zigie.templates;
const protobuf = zigie.protobuf;
const gen = zigie.protobuf.gen;
const features = zigie.protobuf.features;

pub fn VideoGetInfoCsReq(session: Session(.VideoGetInfoCsReq)) !void {
    // TODO
    return session.respond(.{});
}

pub fn GetSystemSettingsCsReq(session: Session(.GetSystemSettingsCsReq)) !void {
    const request = try session.decodeBody();

    const keymap_types: []const client.SettingsType = &.{
        .keyboard,
        .mouse,
    };

    comptime var keymap_buffer_size: u32 = 0;
    inline for (keymap_types) |keymap_type| {
        keymap_buffer_size += comptime Player.keymapCountByType(keymap_type);
    }

    var keymap_buffer: [keymap_buffer_size]protobuf.KeyValue(u32, i32) = undefined;
    var keymap_list: ArrayList(protobuf.KeyValue(u32, i32)) = .initBuffer(&keymap_buffer);

    var input_settings_map: [keymap_types.len]protobuf.KeyValue(u32, gen.InputSettings) =
        undefined;

    for (&input_settings_map, keymap_types) |*input_settings_kv, keymap_type| {
        const count_max = Player.keymapCountByType(keymap_type);
        const buffer = keymap_list.addManyAsSliceAssumeCapacity(count_max);
        var list: ArrayList(protobuf.KeyValue(u32, i32)) = .initBuffer(buffer);

        const keymap = session.player.getKeymapByType(keymap_type);
        for (keymap.input, keymap.key) |input, key| {
            list.appendAssumeCapacity(.{
                .key = @backingInt(input),
                .value = key,
            });
        }

        input_settings_kv.* = .{
            .key = @backingInt(keymap_type),
            .value = .{ .input_key_map = list.items },
        };
    }

    return session.respond(.{
        .type = request.type,
        .system_settings = .{
            .input_settings_map = &input_settings_map,
        },
    });
}

const MiscBuffers = struct {
    camera_stickers: if (features.camera_stickers)
        [templates.CameraStickers.table.count]gen.CameraStickersInfo
    else
        void,
    photo_frame: if (features.photo_frame)
        [templates.PhotoFrame.table.count]gen.PhotoFrameInfo
    else
        void,
    avatar_special_gesture: if (features.avatar_special_gesture)
        [templates.PhotoAvatarSpecialGesture.table.count]gen.AvatarSpecialGestureInfo
    else
        void,
    photo_filters: if (features.photo_filters)
        [templates.PhotoFiltersCfg.table.count]gen.PhotoFiltersInfo
    else
        void,
};

pub fn GetMiscDataCsReq(session: Session(.GetMiscDataCsReq)) !void {
    const control_guise_avatar_base = session.player.storage.role.control_guise_avatar;

    const guise_skin_id = if (control_guise_avatar_base.toAvatarId()) |avatar_id| skin: {
        const avatar = session.player.getAvatarById(@backingInt(avatar_id)).?;
        break :skin avatar.skin_id_maybe orelse 0;
    } else 0;

    var misc_data: gen.MiscData = .{
        .unlock = .{
            .unlocked_list = templates.UnlockConfig.table.items(.id),
        },
        .teleport = .{
            .unlocked_list = templates.TeleportConfig.table.items(.id),
        },
        .post_girl = .{
            .show_post_girl_id_list = &.{3510063},
            .post_girl_item_list = &.{.{ .id = 3510063 }},
        },
        .business_card = .{},
        .player_accessory = .{
            .control_guise_avatar_id = session.player.getControlGuiseAvatarId(),
            .control_guise_avatar_skin_id = guise_skin_id,
        },
    };

    var buffers: MiscBuffers = undefined;
    if (features.photo_camera_data) {
        var photo_camera: gen.PhotoCameraData = .{
            .master_mode = session.player.isCameraMasterModeEnabled(),
        };

        if (features.camera_stickers) {
            var camera_stickers: ArrayList(gen.CameraStickersInfo) =
                .initBuffer(&buffers.camera_stickers);

            for (templates.CameraStickers.table.items(.id)) |id|
                camera_stickers.appendAssumeCapacity(.{ .id = id, .is_unlocked = true });

            photo_camera.camera_stickers = camera_stickers.items;
        }

        if (features.photo_frame) {
            var photo_frame: ArrayList(gen.PhotoFrameInfo) =
                .initBuffer(&buffers.photo_frame);

            for (templates.PhotoFrame.table.items(.id)) |id|
                photo_frame.appendAssumeCapacity(.{ .id = id, .is_unlocked = true });

            photo_camera.photo_frame = photo_frame.items;
        }

        if (features.avatar_special_gesture) {
            var avatar_special_gesture: ArrayList(gen.AvatarSpecialGestureInfo) =
                .initBuffer(&buffers.avatar_special_gesture);

            for (templates.PhotoAvatarSpecialGesture.table.items(.id)) |id|
                avatar_special_gesture.appendAssumeCapacity(.{ .id = id, .is_unlocked = true });

            photo_camera.avatar_special_gesture = avatar_special_gesture.items;
        }

        if (features.photo_filters) {
            var photo_filters: ArrayList(gen.PhotoFiltersInfo) =
                .initBuffer(&buffers.photo_filters);

            for (templates.PhotoFiltersCfg.table.items(.id)) |id|
                photo_filters.appendAssumeCapacity(.{ .id = id, .is_unlocked = true });

            photo_camera.photo_filters = photo_filters.items;
        }

        misc_data.photo_camera = photo_camera;
    }

    return session.respond(.{ .data = misc_data });
}

pub fn ModSystemSettingsCsReq(session: Session(.ModSystemSettingsCsReq)) !void {
    const log = std.log.scoped(.ModSystemSettingsCsReq);
    var request = try session.decodeBody();

    if (request.input_settings) |*input_settings| modify_input_settings: {
        const settings_type = std.enums.fromInt(client.SettingsType, request.type) orelse {
            log.debug("unknown type: {d}", .{request.type});
            break :modify_input_settings;
        };

        var builder: Player.KeymapBuilder = .{
            .type = settings_type,
            .buffer = .empty,
        };

        while (try input_settings.input_key_map.next()) |kv| {
            if (kv.value == -1) continue; // unbound key

            if (!builder.put(kv.key, kv.value)) {
                log.debug("invalid or duplicated {t} keymap entry: {any}", .{ settings_type, kv });
                return session.fail(.RET_INVALID_REQUEST_DATA);
            }
        }

        session.player.updateKeymap(&builder);
    }

    return session.success();
}

pub fn CameraMasterModeToggleCsReq(session: Session(.CameraMasterModeToggleCsReq)) !void {
    const request = try session.decodeBody();
    session.player.toggleCameraMasterMode(request.master_mode);
    return session.success();
}
