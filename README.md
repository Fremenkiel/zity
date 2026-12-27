# zity

A Zig implementation of the ClickHouse variant of CityHash 1.0.2, exposing 64-bit and 128-bit hashes.

CityHash is a **non-cryptographic** hash. Do not use it for passwords, authentication, or other security-sensitive purposes. Outputs are intended for compatibility with ClickHouse's CityHash variant, not arbitrary newer CityHash versions.

## Requirements

The package declares Zig **0.17.1** as its minimum supported version.

The library implementation is Zig-only. Tests additionally compile the bundled C++ CityHash reference implementation and link the C and C++ runtimes; the test build uses LLVM.

## Add to a project

Fetch a tagged release from your project's directory:

```sh
zig fetch --save https://github.com/Fremenkiel/zity/archive/refs/tags/v1.1.0.tar.gz
```

Alternatively, for a local checkout, add an entry to your existing `build.zig.zon` dependencies:

```zig
.dependencies = .{
    .zity = .{ .path = "../zity" },
},
```

In your `build.zig`, resolve the dependency and add its module to your application's root module:

```zig
const target = b.standardTargetOptions(.{});
const optimize = b.standardOptimizeOption(.{});

const zity = b.dependency("zity", .{
    .target = target,
    .release = optimize != .debug,
});

const exe = b.addExecutable(.{
    .name = "example",
    .root_module = b.createModule(.{
        .root_source_file = b.path("src/main.zig"),
        .target = target,
        .optimize = optimize,
    }),
});
exe.root_module.addImport("zity", zity.module("zity"));
b.installArtifact(exe);
```

**Build option:** zity declares a preferred release optimization mode, so it accepts a boolean `release` option, **not** an `optimize` option. Passing `.optimize = optimize` to `b.dependency("zity", ...)` produces `error: invalid option: "optimize"`.

With `.release = false`, zity builds in debug mode. With `.release = true`, it uses its preferred safe release mode (`ReleaseSafe`), regardless of the parent project's exact release optimization mode. **Assertions and runtime safety checks remain active in this release mode.** Keep this preferred mode if you want assertions enabled in release builds; `ReleaseFast` and `ReleaseSmall` do not provide the same safety guarantees.

## Usage

```zig
const std = @import("std");
const zity = @import("zity");

pub fn main() void {
    const input: []const u8 = "hello";
    const hash64 = zity.cityHash64(input);
    const hash128 = zity.cityHash128(input);

    std.debug.print("64-bit: {x}\n128-bit: {x}\n", .{ hash64, hash128 });
}
```

### API

```zig
pub fn cityHash64(bytes: []const u8) u64;
pub fn cityHash128(bytes: []const u8) u128;
```

Both functions accept arbitrary bytes, including empty input, and return a hash directly without allocating memory.

For the 128-bit result, the reference hash's low 64-bit word occupies bits 0–63 and its high word occupies bits 64–127. Serialize explicitly when using a wire protocol; a printed hexadecimal integer is not the same representation as little-endian bytes:

```zig
const hash = zity.cityHash128("hello");
var bytes: [16]u8 = undefined;
std.mem.writeInt(u128, &bytes, hash, .little);
```

## Build and test

Run from the zity checkout:

```sh
zig build
zig build test -Dtests=true
```

To use the preferred safe release mode:

```sh
zig build -Drelease=true
zig build test -Dtests=true -Drelease=true
```

Tests compare the Zig implementation against the bundled C++ CityHash reference, including randomized inputs. Enable them explicitly with `-Dtests=true` from a full repository checkout; the distributed package excludes the C++ reference sources, and normal library builds do not configure them.

### GitHub Actions / Linux Docker tests

GitHub Actions runs the build and tests in both Debug and ReleaseSafe modes using
Ubuntu 24.04 and Zig 0.17.1. Run the same checks locally with Docker and Make:

```sh
make test-linux
# `make test` is an alias for the same checks.
```

The container copies the working tree (including uncommitted changes) from a
read-only mount and uses fresh build caches, leaving your checkout untouched.
No privileged container or host Zig installation is required. Both amd64 and
arm64 Docker hosts are supported.

To test another Zig version, use `make test-linux ZIG_VERSION=<version>`.

## License

See [LICENSE](LICENSE). The bundled CityHash sources include their own copyright and license notices.
