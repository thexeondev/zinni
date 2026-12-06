const std = @import("std");

const zigie = @import("../zigie.zig");
const Session = zigie.Session;
const protobuf = zigie.protobuf;
const templates = zigie.templates;

pub fn GetBuddyDataCsReq(session: Session(.GetBuddyDataCsReq)) !void {
    var buddy_list_buffer: [templates.BuddyBase.table.count]protobuf.gen.BuddyInfo = undefined;

    return session.respond(.{
        .buddy_list = protobuf.pack.buddyList(&buddy_list_buffer),
    });
}
