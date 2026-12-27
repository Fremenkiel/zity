const std = @import("std");
const mem = std.mem;
const math = std.math;

const assert = std.debug.assert;

const k0: u64 = 0xc3a5c85c97cb3127;
const k1: u64 = 0xb492b66fbe98f273;
const k2: u64 = 0x9ae16a3b2f90404f;
const k3: u64 = 0xc949d7c7509e6557;

const mul: u64 = 0x9ddfea08eb382d69;

// returns ClickHouse version of Hash128.
pub fn cityHash128(bytes: []const u8) u128 {
    switch (bytes.len) {
        0...7 => return cityHash128WithSeed(bytes, u64ToU128(k0, k1)),
        8...15 => return cityHash128WithSeed(&.{},
        u64ToU128(mem.readInt(u64, bytes[0..8], .little) ^ (bytes.len *% k0),
        mem.readInt(u64, bytes[bytes.len-8..][0..8], .little) ^ k1)),
        else => return cityHash128WithSeed(bytes[16..], u64ToU128(mem.readInt(u64, bytes[0..8], .little) ^ k3,
    mem.readInt(u64, bytes[8..16], .little))),
    }
}

// returns ClickHouse version of Hash64.
pub fn cityHash64(bytes: []const u8) u64 {
    switch (bytes.len) {
        0 => return k2,
        1...3 => return hashLen1to3(bytes),
        4...8 => return hashLen4to8(bytes),
        9...16 => return hashLen9to16(bytes),
        17...32 => return hashLen17to32(bytes),
        33...64 => return hashLen33to64(bytes),
        else => {}
    }

    assert(bytes.len > 64);

    var x = mem.readInt(u64, bytes[0..8], .little);
    var y = mem.readInt(u64, bytes[bytes.len-16..][0..8], .little) ^ k1;
    var z = mem.readInt(u64, bytes[bytes.len-56..][0..8], .little) ^ k0;

    var v_low, var v_high = weakHash32SeedsByte(bytes[bytes.len-64..], @as(u64, bytes.len), y);
    var w_low, var w_high = weakHash32SeedsByte(bytes[bytes.len-32..], @as(u64, bytes.len) *% k1, k0);

    z +%= shiftMix(v_high) *% k1;

    x = math.rotr(u64, z +% x, 39) *% k1;

    y = math.rotr(u64, y, 33) *% k1;

    const offset = std.mem.alignBackward(usize, bytes.len - 1, 64);
    var s = bytes[0..offset];

    while (s.len > 0) {
        x = math.rotr(u64, x +% y +% v_low +% readInt(u64, s[16..], .little), 37) *% k1;
        y = math.rotr(u64, y +% v_high +% readInt(u64, s[48..], .little), 42) *% k1;

        x ^= w_high;
        y ^= v_low;

        z = math.rotr(u64, z ^ w_low, 33);

        v_low, v_high = weakHash32SeedsByte(s, v_high *% k1, x +% w_low);
        w_low, w_high = weakHash32SeedsByte(s[32..], z +% w_high, y);

        std.mem.swap(u64, &x, &z);

        s = s[64..];
    }

    return hash128to64(
    shiftMix(y) *% k1 +% hash128to64(v_low, w_low) +% z,
    hash128to64(v_high, w_high) +% x
);
}

fn hashLen33to64(bytes: []const u8) u64 {
    assert(bytes.len > 32 and bytes.len <= 64);

    var z = mem.readInt(u64, bytes[24..][0..8], .little);
    var a = mem.readInt(u64, bytes[0..8], .little) +% (@as(u64, bytes.len) +% mem.readInt(u64, bytes[bytes.len-16..][0..8], .little)) *% k0;
    var b = math.rotr(u64, a +% z, 52);
    var c = math.rotr(u64, a, 37);

    a +%= mem.readInt(u64, bytes[8..][0..8], .little);
    c +%= math.rotr(u64, a, 7);
    a +%= mem.readInt(u64, bytes[16..][0..8], .little);

    const vf = a +% z;
    const vs = b +% math.rotr(u64, a, 31) +% c;

    a = mem.readInt(u64, bytes[16..][0..8], .little) +% mem.readInt(u64, bytes[bytes.len-32..][0..8], .little);
    z = mem.readInt(u64, bytes[bytes.len-8..][0..8], .little);
    b = math.rotr(u64, a +% z, 52);
    c = math.rotr(u64, a, 37);

    a +%= mem.readInt(u64, bytes[bytes.len-24..][0..8], .little);
    c +%= math.rotr(u64, a, 7);
    a +%= mem.readInt(u64, bytes[bytes.len-16..][0..8], .little);

    const wf = a +% z;
    const ws = b +% math.rotr(u64, a, 31) +% c;

    const r = shiftMix((vf +% ws) *% k2 +% (wf +% vs) *% k0) *% k0;

    return shiftMix(r +% vs) *% k2;
}

fn hashLen17to32(bytes: []const u8) u64 {
    assert(bytes.len > 16 and bytes.len <= 32);

    const a = mem.readInt(u64, bytes[0..8], .little) *% k1;
    const b = mem.readInt(u64, bytes[8..][0..8], .little);
    const c = mem.readInt(u64, bytes[bytes.len-8..][0..8], .little) *% k2;
    const d = mem.readInt(u64, bytes[bytes.len-16..][0..8], .little) *% k0;

    return hash128to64(
    math.rotr(u64, a -% b, 43) +% math.rotr(u64, c, 30) +% d,
    a +% math.rotr(u64, b ^ k3, 20) -% c +% @as(u64, bytes.len)
);
}

fn hashLen9to16(bytes: []const u8) u64 {
    assert(bytes.len > 8 and bytes.len <= 16);

    const a = mem.readInt(u64, bytes[0..8], .little);
    const b = mem.readInt(u64, bytes[bytes.len-8..][0..8], .little);

    return hash128to64(
    a, 
    math.rotr(u64, b + @as(u64, bytes.len), @as(u6, @truncate(bytes.len)))
) ^ b;
}

fn hashLen4to8(bytes: []const u8) u64 {
    assert(bytes.len >= 4 and bytes.len <= 8);

    const a: u64 = mem.readInt(u32, bytes[0..4], .little);

    return hash128to64(
    @as(u64, bytes.len) + (a << 3),
    @as(u32, mem.readInt(u32, bytes[bytes.len-4..][0..4], .little))
);
}

fn hashLen1to3(bytes: []const u8) u64 {
    assert(bytes.len > 0 and bytes.len < 4);

    const a: u32 = bytes[0];
    const b: u32 = bytes[bytes.len>>1];
    const c: u32 = bytes[bytes.len - 1];

    const y = @as(u64, a + (b << 8));
    const z: u64 = @as(u32, @truncate(bytes.len)) + (c << 2);

    return shiftMix(y *% k2 ^ z *% k3) *% k2;
}

fn cityHash128WithSeed(bytes: []const u8, seed: u128) u128 {
    if (bytes.len < 128) {
        return cityMurmur(bytes, seed);
    }

    var x = u128Low64(seed);
    var y = u128High64(seed);
    var z = bytes.len *% k1;

    var v_low = math.rotr(u64, y ^ k1, 49) *% k1 +% mem.readInt(u64, bytes[0..8], .little);
    var v_high = math.rotr(u64, v_low, 42) *% k1 +% mem.readInt(u64, bytes[8..][0..8], .little);

    var w_low = math.rotr(u64, y +% z, 35) *% k1 +% x;
    var w_high = math.rotr(u64, x +% mem.readInt(u64, bytes[88..][0..8], .little), 53) *% k1;

    var s = bytes[0..];
    while (s.len >= 128) {
        x = math.rotr(u64, x +% y +% v_low +% readInt(u64, s[16..], .little), 37) *% k1;
        y = math.rotr(u64, y +% v_high +% readInt(u64, s[48..], .little), 42) *% k1;

        x ^= w_high;
        y ^= v_low;

        z = math.rotr(u64, z ^ w_low, 33);

        v_low, v_high = weakHash32SeedsByte(s, v_high *% k1, x +% w_low);
        w_low, w_high = weakHash32SeedsByte(s[32..], z +% w_high, y);

        std.mem.swap(u64, &x, &z);

        s = s[64..];

        x = math.rotr(u64, x +% y +% v_low +% readInt(u64, s[16..], .little), 37) *% k1;
        y = math.rotr(u64, y +% v_high +% readInt(u64, s[48..], .little), 42) *% k1;

        x ^= w_high;
        y ^= v_low;

        z = math.rotr(u64, z ^ w_low, 33);

        v_low, v_high = weakHash32SeedsByte(s, v_high *% k1, x +% w_low);
        w_low, w_high = weakHash32SeedsByte(s[32..], z +% w_high, y);

        std.mem.swap(u64, &x, &z);

        s = s[64..];
    }  
    y +%= math.rotr(u64, w_low, 37) *% k0 +% z;
    x +%= math.rotr(u64, v_low +% z, 49) *% k0;

    var tail_done: usize = 0;
    while (tail_done < s.len) {
        tail_done += 32;
        y = math.rotr(u64, y -% x, 42) *% k0 +% v_high;
        w_low +%= mem.readInt(u64, bytes[bytes.len-%tail_done+%16..][0..8], .little);
        x = math.rotr(u64, x, 49) *% k0 +% w_low;
        w_low +%= v_low;
        v_low, v_high = weakHash32SeedsByte(bytes[bytes.len-%tail_done..], v_low, v_high);
    }

    x = hash128to64(x, v_low);
    y = hash128to64(y, w_low);
    return u64ToU128(hash128to64(x +% v_high, w_high) +% y,
    hash128to64(x +% w_high, y +% v_high));
}

fn cityMurmur(bytes: []const u8, seed: u128) u128 {
    var a = u128Low64(seed);
    var b = u128High64(seed);

    var c: u64 = 0;
    var d: u64 = 0;

    if (bytes.len <= 16) {
        a = shiftMix(a *% k1) *% k1;
        c = b *% k1 +% cityHash64(bytes);
        d = shiftMix(a +% (if (bytes.len >= 8) mem.readInt(u64, bytes[0..8], .little) else c));
    } else {
        c = hash128to64(mem.readInt(u64, bytes[bytes.len-8..][0..8], .little) +% k1, a);
        d = hash128to64(b +% bytes.len, c +% mem.readInt(u64, bytes[bytes.len-16..][0..8], .little));
        a +%= d;

        var s = bytes[0..];

        while (s.len > 16) {
            a ^= shiftMix(mem.readInt(u64, s[0..8], .little) *% k1) *% k1;
            a *%= k1;
            b ^= a;
            c ^= shiftMix(mem.readInt(u64, s[8..][0..8], .little) *% k1) *% k1;
            c *%= k1;
            d ^= c;

            s = s[16..];
        }
    }

    a = hash128to64(a, c);
    b = hash128to64(d, b);

    return u64ToU128(a ^ b, hash128to64(b, a));
}

inline fn hash128to64(low: u64, high: u64) u64 {
    return shiftMix((high ^ shiftMix((low ^ high) *% mul)) *% mul) *% mul;
}

fn weakHash32SeedsByte(bytes: []const u8, a: u64, b: u64) struct { u64, u64 } {
    assert(bytes.len >= 32);

    const x = mem.readInt(u64, bytes[24..32], .little);

    var y = a +% mem.readInt(u64, bytes[0..8], .little);
    var z: u64 = math.rotr(u64, b +% y +% x, 21);

    const c = y;

    y = y +% mem.readInt(u64, bytes[8..16], .little) +% mem.readInt(u64, bytes[16..24], .little);
    z = z +% math.rotr(u64, y, 44);

    return .{ y +% x, z +% c };
}

inline fn shiftMix(val: u64) u64 {
    return val ^ (val >> 47);
}

fn readInt(comptime T: type, bytes: []const u8, comptime endian: std.lang.Endian) T {
    const byte_len = @sizeOf(T);

    if (bytes.len >= byte_len) {
        return mem.readInt(T, bytes[0..byte_len], endian);
    }

    var buffer: [byte_len]u8 = @splat(0);
    @memcpy(buffer[0..bytes.len], bytes);

    return mem.readInt(T, &buffer, endian);
}

inline fn u128Low64(u: u128) u64 {
    return @truncate(u);
}

inline fn u128High64(u: u128) u64 {
    return @truncate(u >> 64);
}

inline fn u64ToU128(low: u64, high: u64) u128 {
    return (@as(u128, high) << 64) | low;
}

const testing = std.testing;

extern fn clickhouse_cityhash64(data: [*]const u8, len: usize) u64;
extern fn clickhouse_cityhash128(data: [*]const u8, len: usize) u128;

test "cityHash64: ensure correct hash" {
    const allocator = testing.allocator;

{
        const str = try allocator.dupe(u8, "0123456789ABCDEF0123456789ABCDEF0123456789ABCDEF0123456789ABCDEF0123456789ABCDEF0123456789ABCDEF");
        defer allocator.free(str);

        const hash = cityHash64(str);

        try testing.expectEqual(5146392281564227046, hash);
    }

{
        const str = try allocator.dupe(u8, "Moscow");
        defer allocator.free(str);

        const hash = cityHash64(str);

        try testing.expectEqual(12507901496292878638, hash);
    }

{
        const str = try allocator.dupe(u8, "");
        defer allocator.free(str);

        const hash = cityHash64(str);

        try testing.expectEqual(k2, hash);
    }
}

test "cityHash64: fuzz" {
    try std.testing.fuzz({}, fuzzHash64, .{});
}

fn fuzzHash64(_: void, smith: *testing.Smith) !void {
    var buffer: [4096]u8 = undefined;

    _ = smith.sliceWeighted(
    &buffer,
    &.{.rangeAtMost(u32, 4096, 4096, 1)},
    &.{.rangeAtMost(u8, 0, 255, 1)},
);

    const segments = [_]struct { min: u32, max: u32 }{
        .{ .min = 0, .max = 0 },
        .{ .min = 1, .max = 3 },
        .{ .min = 4, .max = 8 },
        .{ .min = 9, .max = 16 },
        .{ .min = 17, .max = 32 },
        .{ .min = 33, .max = 64 },
        .{ .min = 65, .max = 4096 },
    };

    inline for (segments) |segment| {
        const len = smith.valueRangeAtMost(
        u32,
        segment.min,
        segment.max,
    );

        const input = buffer[0..len];
        const hash = cityHash64(input);
        const reference = clickhouse_cityhash64(input.ptr, input.len);

        testing.expectEqual(reference, hash) catch 
        std.log.err(
        "input len={d}, hex={x}: resulted in {d}, expected: {d}",
        .{ input.len, input, hash, reference },
    );
    }

    const boundaries = [_]usize{
        0,  1,  3,  4,  8,  9,  16, 17,
        32, 33, 63, 64, 65, 127, 128, 129,
        191, 192, 193, 255, 256, 257, 4096,
    };

    for (boundaries) |len| {
        const input = buffer[0..len];
        const hash = cityHash64(input);
        const reference = clickhouse_cityhash64(input.ptr, input.len);

        testing.expectEqual(reference, hash) catch 
        std.log.err(
        "input len={d}, hex={x}: resulted in {d}, expected: {d}",
        .{ input.len, input, hash, reference },
    );
    }
}

test "cityHash128: fuzz" {
    try std.testing.fuzz({}, fuzzHash128, .{});
}

fn fuzzHash128(_: void, smith: *testing.Smith) !void {
    var buffer: [4096]u8 = undefined;

    _ = smith.sliceWeighted(
    &buffer,
    &.{.rangeAtMost(u32, 4096, 4096, 1)},
    &.{.rangeAtMost(u8, 0, 255, 1)},
);

    const segments = [_]struct { min: u32, max: u32 }{
        .{ .min = 0, .max = 0 },
        .{ .min = 1, .max = 3 },
        .{ .min = 4, .max = 8 },
        .{ .min = 9, .max = 16 },
        .{ .min = 17, .max = 32 },
        .{ .min = 33, .max = 64 },
        .{ .min = 65, .max = 4096 },
    };

    inline for (segments) |segment| {
        const len = smith.valueRangeAtMost(
        u32,
        segment.min,
        segment.max,
    );

        const input = buffer[0..len];
        const hash = cityHash128(input);
        const reference = clickhouse_cityhash128(input.ptr, input.len);

        testing.expectEqual(reference, hash) catch 
        std.log.err(
        "input len={d}, hex={x}: resulted in {d}, expected: {d}",
        .{ input.len, input, hash, reference },
    );
    }

    const boundaries = [_]usize{
        0,  1,  3,  4,  8,  9,  16, 17,
        32, 33, 63, 64, 65, 127, 128, 129,
        191, 192, 193, 255, 256, 257, 4096,
    };

    for (boundaries) |len| {
        const input = buffer[0..len];
        const hash = cityHash128(input);
        const reference = clickhouse_cityhash128(input.ptr, input.len);

        testing.expectEqual(reference, hash) catch 
        std.log.err(
        "input len={d}, hex={x}: resulted in {d}, expected: {d}",
        .{ input.len, input, hash, reference },
    );
    }
}

test "hashLen33to64: ensure correct hash" {
    const allocator = testing.allocator;

    const str = try allocator.dupe(u8, "0123456789ABCDEF0123456789ABCDEF0123456789ABCDEF0123456789ABCDEF");
    defer allocator.free(str);

    const hash = hashLen33to64(str);

    try testing.expectEqual(11880147014311939732, hash);
}

test "hashLen17to32: ensure correct hash" {
    const allocator = testing.allocator;

    const str = try allocator.dupe(u8, "0123456789ABCDEF0123456789ABCD");
    defer allocator.free(str);

    const hash = hashLen17to32(str);

    try testing.expectEqual(3496081057272762184, hash);
}

test "hashLen1to3: ensure correct hash" {
    const allocator = testing.allocator;

    const str = try allocator.dupe(u8, "012");
    defer allocator.free(str);

    const hash = hashLen1to3(str);

    try testing.expectEqual(10004111379364466413, hash);
}

test "hashLen4to8: ensure correct hash" {
    const allocator = testing.allocator;

    const str = try allocator.dupe(u8, "012345");
    defer allocator.free(str);

    const hash = hashLen4to8(str);

    try testing.expectEqual(1503019890839000422, hash);
}

test "hashLen9to16: ensure correct hash" {
    const allocator = testing.allocator;

    const str = try allocator.dupe(u8, "0123456789");
    defer allocator.free(str);

    const hash = hashLen9to16(str);

    try testing.expectEqual(12631666426400459317, hash);
}

test "hash128to64: ensure correct hash" {
    const high: u64 = 0x1122334455667788;
    const low: u64 = 0x99AABBCCDDEEFF00;

    const hash = hash128to64(low, high);

    try testing.expectEqual(7656666670128800349, hash);
}

test "weakHash32SeedsByte: ensure correct hash" {
    const allocator = testing.allocator;

    const str = try allocator.dupe(u8, "0123456789ABCDEF0123456789ABCDEF");
    defer allocator.free(str);

    const v_high, const v_low = weakHash32SeedsByte(
    str,
    @as(u64, 2 ^ 64 - 1),
    @as(u64, 2 ^ 64 - 1)
);

    try testing.expectEqual(333589231245553849275938947166369298482, (@as(u128, v_high) << 64) | v_low);
}

test "shiftMix: ensure correct shift" {
    const num: u64 = 0x1122334455667788;

    const value = shiftMix(num);

    try testing.expectEqual(1234605616436499916, value);
}

test "readInt: ensure correct read" {
    const allocator = testing.allocator;

    const str = try allocator.dupe(u8, "Dijon");
    defer allocator.free(str);

{
        var buffer: [8]u8 = @splat(0);
        @memcpy(buffer[0..str.len], str);

        const resp = readInt(u64, str, .little);

        try testing.expectEqual(mem.readInt(u64, &buffer, .little), resp);
    }

{
        var buffer: [4]u8 = @splat(0);
        @memcpy(&buffer, str[0..buffer.len]);

        const resp = readInt(u32, str, .little);

        try testing.expectEqual(mem.readInt(u32, &buffer, .little), resp);
    }
}
