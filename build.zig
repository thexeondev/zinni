const builtin = @import("builtin");

const std = @import("std");
const Io = std.Io;
const mem = std.mem;
const Build = std.Build;

const zig_version: std.SemanticVersion = .{
    .major = 0,
    .minor = 17,
    .patch = 1,
};

comptime {
    const zig_version_equal =
        zig_version.major == builtin.zig_version.major and
        zig_version.minor == builtin.zig_version.minor and
        zig_version.patch == builtin.zig_version.patch;

    if (!zig_version_equal) @compileError(std.fmt.comptimePrint(
        "unsupported zig version: expected {f}, found {f}",
        .{ zig_version, builtin.zig_version },
    ));
}

const build_version: std.SemanticVersion = .{
    .major = 0,
    .minor = 1,
    .patch = 0,
};

const default_remote_assets_url =
    "https://git.xeondev.com/CovenantOfDayat/assets/releases/download/OSPRODWin3.4.0-r2/dist.tar.zst";

const default_remote_protobuf_url =
    "https://git.xeondev.com/CovenantOfDayat/generated/releases/download/OSPRODWin3.4.0-r1/gen.tar.zst";

pub fn build(b: *Build) !void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});
    const fetcher: TarFetcher = .init(b);

    const custom_remote_assets_url_maybe = b.option(
        []const u8,
        "assets-url",
        b.fmt(
            \\Assets tarball download url.
            \\Default: {q}
        , .{default_remote_assets_url}),
    );

    const custom_local_asset_dir_path_maybe = b.option(
        []const u8,
        "assets-dir",
        \\Local assets directory, relative to build root.
        \\When specified, it's used instead of fetching from `assets-url`.
        ,
    );

    const custom_remote_protobuf_url_maybe = b.option(
        []const u8,
        "proto-gen-url",
        b.fmt(
            \\Generated protobuf sources tarball download url.
            \\Default: {q}
        , .{default_remote_protobuf_url}),
    );

    const custom_local_protobuf_gen_dir_maybe = b.option(
        []const u8,
        "proto-gen-dir",
        \\Generated protobuf sources directory, relative to build root.
        \\When specified, it's used instead of fetching from `proto-gen-url`.
        ,
    );

    const assets_base = if (custom_local_asset_dir_path_maybe) |local_dir_path|
        b.path(local_dir_path)
    else
        fetcher.fetch(b, .{
            .url = custom_remote_assets_url_maybe orelse default_remote_assets_url,
            .output_dir_basename = "assets",
        }).path(b, "dist");

    const module = b.addModule("zinni", .{
        .root_source_file = b.path("src/zinni.zig"),
        .target = target,
        .optimize = optimize,
    });
    importFile2(module, "default_version.zon", assets_base.path(b, "version.zon"));

    const protobuf_generated = if (try maybeCompileProto(b)) |generated| compile: {
        const install_file = b.addInstallFile(generated, "gen/generated.zig");
        const step = b.step("proto", "Compile the *.proto sources");
        step.dependOn(&install_file.step);
        break :compile generated;
    } else precompiled: {
        if (custom_local_protobuf_gen_dir_maybe) |local_dir_path|
            break :precompiled b.path(local_dir_path).path(b, "generated.zig");

        const dir = fetcher.fetch(b, .{
            .url = custom_remote_protobuf_url_maybe orelse default_remote_protobuf_url,
            .output_dir_basename = "protobuf",
        });
        break :precompiled dir.path(b, "gen/generated.zig");
    };
    importFile2(module, "protobuf_generated", protobuf_generated);

    const levelworld_bins = try convertLevelWorld(b, assets_base);
    importFile2(module, "ConfigFloor.bin", levelworld_bins.path(b, "/ConfigFloor.bin"));
    importFile2(module, "ConfigGroup.bin", levelworld_bins.path(b, "/ConfigGroup.bin"));

    const textmap_converted = convertTextMap(b, assets_base);
    importFile2(module, "textmap.bin", textmap_converted);

    try convertTemplates(b, assets_base, module);
    importFile(b, module, "defaults/zinni.zon");

    const module_tests = b.addTest(.{ .root_module = module });
    const test_step = b.step("test", "run the tests");
    test_step.dependOn(&b.addRunArtifact(module_tests).step);

    const exe = b.addExecutable(.{
        .name = "zinni",
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/main.zig"),
            .target = target,
            .optimize = optimize,
            .imports = &.{.{ .name = "zinni", .module = module }},
        }),
    });
    importFile(b, exe.root_module, "assets/encryption/client_secret_key.txt");
    importFile(b, exe.root_module, "assets/encryption/initial_vector.bin");
    b.installArtifact(exe);

    const exe_options = b.addOptions();
    exe.root_module.addOptions("build_options", exe_options);

    const version_string = collectVersionStringFromGit(b);
    exe_options.addOption([]const u8, "version", version_string);

    const run_exe = b.addRunArtifact(exe);
    run_exe.addPassthruArgs();
    b.step("serve", "start the server").dependOn(&run_exe.step);
}

const TarFetcher = struct {
    exe: *Build.Step.Compile,

    fn init(b: *Build) TarFetcher {
        return .{
            .exe = b.addExecutable(.{
                .name = "zinni-fetch-tarball",
                .root_module = b.createModule(.{
                    .root_source_file = b.path("build/fetch-tarball.zig"),
                    .target = b.graph.host,
                    .optimize = .safe,
                }),
            }),
        };
    }

    const FetchOptions = struct {
        url: []const u8,
        output_dir_basename: []const u8,
    };

    fn fetch(tf: TarFetcher, b: *Build, options: FetchOptions) Build.LazyPath {
        const run = b.addRunArtifact(tf.exe);
        run.expectExitCode(0);
        run.addArg(options.url);
        return run.addOutputDirectoryArg2(options.output_dir_basename, .{});
    }
};

fn importFile(b: *Build, module: *Build.Module, path: []const u8) void {
    module.addAnonymousImport(path, .{ .root_source_file = b.path(path) });
}

fn importFile2(module: *Build.Module, import_name: []const u8, path: Build.LazyPath) void {
    module.addAnonymousImport(import_name, .{ .root_source_file = path });
}

const template_tbs: []const []const u8 = &.{
    "ActivityBattleQuestTemplateTb",
    "AvatarBaseTemplateTb",
    "AvatarBattleTemplateTb",
    "AvatarFormTemplateTb",
    "AvatarLevelAdvanceTemplateTb",
    "AvatarPassiveSkillTemplateTb",
    "AvatarSkinBaseTemplateTb",
    "AvatarSpecialAwakenTemplateTb",
    "BattleEventConfigTemplateTb",
    "BigScenePortalTemplateTb",
    "BossBattleDifficultyTemplateTb",
    "BossBattleQuestTemplateTb",
    "BuddyBaseTemplateTb",
    "CameraStickersTemplateTb",
    "DoubleEliteQuestTemplateTb",
    "EquipmentLevelTemplateTb",
    "EquipmentSuitTemplateTb",
    "EquipmentTemplateTb",
    "HadalZoneQuestTemplateTb",
    "LayerInfoTemplateTb",
    "MainCityDefaultObjectTemplateTb",
    "MainCityObjectTemplateTb",
    "NPCTransformSplitTb",
    "PhotoAvatarSpecialGestureTemplateTb",
    "PhotoFiltersCfgTemplateTb",
    "PhotoFrameTemplateTb",
    "PlayTypeMappingTemplateTb",
    "SectionConfigTemplateTb",
    "TeleportConfigTemplateTb",
    "UnlockConfigTemplateTb",
    "UrbanAreaMapGroupTemplateTb",
    "UrbanAreaMapTemplateTb",
    "WeaponLevelTemplateTb",
    "WeaponStarTemplateTb",
    "WeaponTemplateTb",
    "ZoneInfoTemplateTb",
};

fn maybeCompileProto(b: *Build) !?Build.LazyPath {
    b.dependOnDirectoryContents(b.path("."));

    b.root.access(b.graph.io, "proto", .{}) catch return null;
    b.dependOnDirectoryContents(b.path("proto"));

    const compiler = b.addExecutable(.{
        .name = "zinni-compile-proto",
        .root_module = b.createModule(.{
            .root_source_file = b.path("build/compile-proto.zig"),
            .target = b.graph.host,
            .optimize = .debug,
        }),
    });
    const run = b.addRunArtifact(compiler);
    run.expectExitCode(0);

    const proto_dir = try b.root.openDir(b.graph.io, "proto", .{ .iterate = true });
    defer proto_dir.close(b.graph.io);

    var entries = proto_dir.iterateAssumeFirstIteration();
    while (try entries.next(b.graph.io)) |entry| {
        if (entry.kind != .file or
            !mem.endsWith(u8, entry.name, ".proto")) continue;

        const path = b.fmt("proto/{s}", .{entry.name});
        run.addFileArg2(b.path(path), .{});
    }

    return run.captureStdOut(.{ .basename = "generated.zig" });
}

fn convertTextMap(b: *Build, assets_base: Build.LazyPath) Build.LazyPath {
    const converter = b.addExecutable(.{
        .name = "zinni-convert-textmap",
        .root_module = b.createModule(.{
            .root_source_file = b.path("build/convert-textmap.zig"),
            .target = b.graph.host,
            .optimize = .debug,
        }),
    });
    const convert = b.addRunArtifact(converter);
    convert.expectExitCode(0);
    convert.addFileArg2(assets_base.path(b, "TextMap/TextMap_EnTemplateTb.bin"), .{});

    return convert.captureStdOut(.{ .basename = "textmap.bin" });
}

fn convertLevelWorld(b: *Build, assets_base: Build.LazyPath) !Build.LazyPath {
    const converter = b.addExecutable(.{
        .name = "zinni-convert-levelworld",
        .root_module = b.createModule(.{
            .root_source_file = b.path("build/convert-levelworld.zig"),
            .target = b.graph.host,
            // `debug` mode impacts performance way too much for this one,
            // meanwhile `safe` compiles for a while.
            // `small` compiles relatively fast and is magnitudes faster than `debug`.
            .optimize = .small,
        }),
    });
    const convert = b.addRunArtifact(converter);
    convert.expectExitCode(0);
    convert.addDirectoryArg2(assets_base.path(b, "LevelWorld"), .{});
    return convert.addOutputDirectoryArg2("LevelWorld", .{});
}

fn convertTemplates(b: *Build, assets_base: Build.LazyPath, zinni_module: *Build.Module) !void {
    const template_tb_dir = assets_base.path(b, "TemplateTb");

    const converter = b.addExecutable(.{
        .name = "zinni-convert-templatetb",
        .root_module = b.createModule(.{
            .root_source_file = b.path("build/convert-templatetb.zig"),
            .target = b.graph.host,
            .optimize = .debug,
        }),
    });
    const convert = b.addRunArtifact(converter);
    convert.expectExitCode(0);
    convert.addDirectoryArg2(template_tb_dir, .{});
    const converted_dir = convert.addOutputDirectoryArg2("TemplateTb", .{});

    for (template_tbs) |name| {
        importFile2(zinni_module, name, converted_dir.path(b, name));
    }
}

fn collectVersionStringFromGit(b: *Build) []const u8 {
    const version_string = b.fmt(
        "{d}.{d}.{d}",
        .{ build_version.major, build_version.minor, build_version.patch },
    );

    b.root.access(b.graph.io, ".git/logs/HEAD", .{ .read = true }) catch
        return version_string;

    b.dependOnFileMetadata(b.path(".git/logs/HEAD"));

    var code: u8 = undefined;
    const commit_height_untrimmed = b.runAllowFail(&[_][]const u8{
        "git",
        "-C", b.fmt("{f}", .{b.root}), // affects the --git-dir argument
        "--git-dir", ".git", // affected by the -C argument
        "rev-list", "--count", "HEAD", //
    }, &code, .ignore) catch return version_string;
    const commit_height = mem.trim(u8, commit_height_untrimmed, "\n\r");

    const commit_hash_untrimmed = b.runAllowFail(&[_][]const u8{
        "git",
        "-C", b.fmt("{f}", .{b.root}), // affects the --git-dir argument
        "--git-dir", ".git", // affected by the -C argument
        "rev-parse", "--short", "HEAD", //
    }, &code, .ignore) catch return version_string;
    const commit_hash = mem.trim(u8, commit_hash_untrimmed, "\n\r");

    return b.fmt("{s}-dev.{s}+{s}", .{ version_string, commit_height, commit_hash });
}
