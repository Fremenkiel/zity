const std = @import("std");

// Although this function looks imperative, it does not perform the build
// directly and instead it mutates the build graph (`b`) that will be then
// executed by an external runner. The functions in `std.Build` implement a DSL
// for defining build steps and express dependencies between them, allowing the
// build runner to parallelize the build automatically (and the cache system to
// know when a step doesn't need to be re-run).
pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{
        .preferred_optimize_mode = .ReleaseSafe,
    });

    const mod = b.addModule("zity", .{
        .root_source_file = b.path("src/root.zig"),
        .target = target,
        .optimize = optimize,
    });

    const lib = b.addLibrary(.{
        .name = "zity",
        .root_module = mod,
        .linkage = .static,
    });

    b.installArtifact(lib);

    if (b.option(bool, "tests", "Enable tests using the bundled C++ reference") orelse false) {
        const test_mod = b.createModule(.{
            .root_source_file = b.path("src/root.zig"),
            .target = target,
            .optimize = optimize,
        });
        test_mod.linkLibrary(buildLibCityhash102(b, target, optimize));

        const lib_tests = b.addTest(.{
            .root_module = test_mod,
            .use_llvm = true,
        });
        const run_lib_tests = b.addRunArtifact(lib_tests);

        const test_step = b.step("test", "Run library tests");
        test_step.dependOn(&run_lib_tests.step);
    }
}

fn buildLibCityhash102(
    b: *std.Build,
    target: std.Build.ResolvedTarget,
    optimize: std.builtin.OptimizeMode,
) *std.Build.Step.Compile {
    const mod = b.createModule(.{
        .target = target,
        .optimize = optimize,
        .link_libc = true,
        .link_libcpp = true,
    });
    mod.addIncludePath(b.path("cityhash102/include"));

    mod.addCSourceFiles(.{
        .root = b.path("cityhash102/src"),
        .files = &.{"city.cc", "wrapper.cc" },
        .flags = &.{"-std=c++20"},
    });

    const lib = b.addLibrary(.{
        .name = "cityhash102",
        .root_module = mod,
        .linkage = .static,
    });

    lib.installHeader(b.path("cityhash102/include/city.h"), "cityhash102/city.h");

    return lib;
}
