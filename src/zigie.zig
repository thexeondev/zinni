const std = @import("std");

pub const cli = @import("cli.zig");
pub const Configuration = @import("Configuration.zig");
pub const http = @import("http.zig");
pub const sdk = @import("sdk.zig");
pub const rsa = @import("rsa.zig");
pub const dispatch = @import("dispatch.zig");
pub const protobuf = @import("protobuf.zig");
pub const Command = @import("Command.zig");
pub const random = @import("random.zig");
pub const commands = @import("commands.zig");
pub const templates = @import("templates.zig");
pub const Player = @import("Player.zig");
pub const multi_array = @import("multi_array.zig");
pub const StaticIntMap = @import("static_int_map.zig").StaticIntMap;
pub const IntMultiSet = @import("int_multi_set.zig").IntMultiSet;
pub const battle = @import("battle.zig");
pub const assets = @import("assets.zig");
pub const client = @import("client.zig");

pub const session = @import("session.zig");

pub fn Session(comptime message_name_literal: @EnumLiteral()) type {
    return *session.Typed(message_name_literal);
}

test {
    std.testing.refAllDecls(@This());
}
