const std = @import("std");
const http = std.http;
const zstd = std.compress.zstd;
const fatal = std.process.fatal;

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const arena = init.arena.allocator();
    const args_slice = try init.minimal.args.toSlice(arena);
    if (args_slice.len != 3) fatal("usage: fetch-tarball [url] [dest_path]", .{});

    var client: http.Client = .{
        .allocator = init.gpa,
        .io = io,
    };
    defer client.deinit();

    const url_string = args_slice[1];
    const dest_path = args_slice[2];

    var body_allocation: std.Io.Writer.Allocating = .init(init.gpa);
    defer body_allocation.deinit();

    const result = try client.fetch(.{
        .location = .{ .url = url_string },
        .method = .GET,
        .response_writer = &body_allocation.writer,
    });
    if (result.status != .ok) fatal("http response status: {t}", .{result.status});

    var compressed_reader: std.Io.Reader = .fixed(body_allocation.written());
    const decompress_buffer = try arena.alloc(u8, zstd.default_window_len + zstd.block_size_max);
    var decompress: zstd.Decompress = .init(&compressed_reader, decompress_buffer, .{});

    var dest_dir = try std.Io.Dir.createDirPathOpen(.cwd(), io, dest_path, .{});
    defer dest_dir.close(init.io);
    try std.tar.extract(io, dest_dir, &decompress.reader, .{ .mode_mode = .ignore });
}
