const std = @import("std");

pub fn build(b: *std.Build) void {
    const au_zig = b.addModule("au_zig", .{
        .root_source_file = b.path("src/root.zig"),
    });

    if (@This() != @import("root").root) return;

    const optimize = b.standardOptimizeOption(.{});
    const test_step = b.step("test", "Check the Audio Unit ABI for every supported target");

    const translate_c = b.dependencyStep(test_step, "translate_c", .{}) orelse return;
    const Translator = (b.lazyImport(@This(), "translate_c") orelse return).Translator;

    const header = b.addWriteFiles().add("au.h", "#include <AudioToolbox/AudioToolbox.h>\n");
    for (targets) |query| {
        const target = b.resolveTargetQuery(query);
        const translator: Translator = .init(b, translate_c, .{
            .name = "au",
            .c_source_file = header,
            .target = target,
            .optimize = optimize,
            .char_signedness = null,
        });
        const tests = b.addTest(.{
            .root_module = b.createModule(.{
                .root_source_file = b.path("tests/root.zig"),
                .target = target,
                .optimize = optimize,
                .imports = &.{
                    .{ .name = "au_zig", .module = au_zig },
                    .{ .name = "au_c", .module = translator.mod },
                },
            }),
        });
        test_step.dependOn(&tests.step);
    }
}

const targets = [_]std.Target.Query{
    .{ .cpu_arch = .x86_64 },
    .{ .cpu_arch = .aarch64 },
};
