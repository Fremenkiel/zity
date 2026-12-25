const std = @import("std");
const mem = std.mem;

const assert = std.debug.assert;

const k0: u64 = 0xc3a5c85c97cb3127;
const k1: u64 = 0xb492b66fbe98f273;
const k2: u64 = 0x9ae16a3b2f90404f;
const k3: u64 = 0xc949d7c7509e6557;

pub fn cityHash64(bytes: []const u8) u64 {
    const length = bytes.len;

    switch (length) {
        0...16 => return ch0to16(bytes, length),
        17...32 => return ch17to32(bytes, length),
        33...64 => return ch33to64(bytes, length),
        else => {}
    }

    var x = readU64(bytes);
    var y = readU64(bytes[length-16..]) ^ k1;
    var z = readU64(bytes[length-56..]) ^ k0;

    var v_low, var v_high = weakHash32SeedsByte(bytes[length-64..], @as(u64, length), y);

    const lk: u64, _ = @mulWithOverflow(@as(u64, length), k1);
    var w_low, var w_high = weakHash32SeedsByte(bytes[length-32..], lk, k0);

    const sh: u64, _ = @mulWithOverflow(shiftMix(v_high), k1);
    z, _ = @addWithOverflow(z, sh);

    x, _ = @addWithOverflow(z, x);
    x, _ = @mulWithOverflow(rot64(x, 39), k1);

    y, _ = @mulWithOverflow(rot64(y, 33), k1);

    const offset = std.mem.alignBackward(usize, bytes.len - 1, 64);
    var s = bytes[0..offset];


    while (s.len > 0) {
        x, _ = @addWithOverflow(x, y);
        x, _ = @addWithOverflow(x, v_low);
        x, _ = @addWithOverflow(x, readU64(s[16..]));
        x, _ = @mulWithOverflow(rot64(x, 37), k1);

        y, _ = @addWithOverflow(y, v_high);
        y, _ = @addWithOverflow(y, readU64(s[48..]));
        y, _ = @mulWithOverflow(rot64(y, 42), k1);

        x ^= w_high;
        y ^= v_low;

        z = rot64(z ^ w_low, 33);

        const vk: u64, _ = @mulWithOverflow(v_high, k1);
        const xw: u64, _ = @addWithOverflow(x, w_low);
        v_low, v_high = weakHash32SeedsByte(s, vk, xw);

        const zw: u64, _ = @addWithOverflow(z, w_high);
        w_low, w_high = weakHash32SeedsByte(s[32..], zw, y);

        const tmp = z;
        z = x;
        x = tmp;

        s = s[64..];
    }

    var l: u64, _ = @mulWithOverflow(shiftMix(y), k1);
    l, _ = @addWithOverflow(l, ch16(v_low, w_low));
    l, _ = @addWithOverflow(l, z);

    const h: u64, _ = @addWithOverflow(ch16(v_high, w_high), x);

    return ch16(l, h);
}

fn ch33to64(s: []const u8, length: usize) u64 {
    var z = readU64(s[24..]);

    var a: u64, _ = @addWithOverflow(@as(u64, length), readU64(s[length-16..]));
    a, _ = @mulWithOverflow(a, k0);
    a, _ = @addWithOverflow(readU64(s), a);

    var b: u64, _ = @addWithOverflow(a, z);
    b = rot64(b, 52);

    var c = rot64(a, 37);

    a, _ = @addWithOverflow(a, readU64(s[8..]));
    c, _ = @addWithOverflow(c, rot64(a, 7));
    a, _ = @addWithOverflow(a, readU64(s[16..]));

    const vf: u64, _ = @addWithOverflow(a, z);

    var vs: u64, _ = @addWithOverflow(b, rot64(a, 31));
    vs, _ = @addWithOverflow(vs, c);

    a, _ = @addWithOverflow(readU64(s[16..]), readU64(s[length-32..]));
    z = readU64(s[length-8..]);

    b, _ = @addWithOverflow(a, z);
    b = rot64(b, 52);

    c = rot64(a, 37);

    a, _ = @addWithOverflow(a, readU64(s[length-24..]));
    c, _ = @addWithOverflow(c, rot64(a, 7));
    a, _ = @addWithOverflow(a, readU64(s[length-16..]));

    const wf: u64, _ = @addWithOverflow(a, z);

    var ws: u64, _ = @addWithOverflow(b, rot64(a, 31));
    ws, _ = @addWithOverflow(ws, c);

    var vfws: u64, _ = @addWithOverflow(vf, ws);
    vfws, _ = @mulWithOverflow(vfws, k2);

    var wfvs: u64, _ = @addWithOverflow(wf, vs);
    wfvs, _ = @mulWithOverflow(wfvs, k0);

    var r: u64, _ = @addWithOverflow(vfws, wfvs);
    r = shiftMix(r);
    r, _ = @mulWithOverflow(r, k0);

    var shift: u64, _ = @addWithOverflow(r, vs);
    shift = shiftMix(shift);

    const h: u64, _ = @mulWithOverflow(shift, k2);

    return h;
}

fn ch17to32(s: []const u8, length: usize) u64 {
    const a: u64, _ = @mulWithOverflow(readU64(s), k1);
    const b = readU64(s[8..]);
    const c: u64, _ = @mulWithOverflow(readU64(s[length-8..]), k2);
    const d: u64, _ = @mulWithOverflow(readU64(s[length-16..]), k0);

    var high: u64, _ = @subWithOverflow(a, b);
    high, _ = @addWithOverflow(rot64(high, 43), rot64(c, 30));
    high, _ = @addWithOverflow(high, d);

    var low: u64, _ = @addWithOverflow(a, rot64(b ^ k3, 20));
    low, _ = @subWithOverflow(low, c);
    low, _ = @addWithOverflow(low, @as(u64, length));

    return hash128to64(combine(low, high));
}

fn ch0to16(s: []const u8, length: usize) u64 {
    if (length > 8) {
        const a = readU64(s);
        const b = readU64(s[length-8..]);

        return ch16(a, rot64(b + @as(u64, length), @as(u6, @truncate(length)))) ^ b;
    }
    if (length >= 4) {
        const a = readU32(s);

        return ch16(@as(u64, length) + (a<<3), readU32(s[length-4..]));
    }
    if (length > 0) {
        const a: u32 = s[0];
        const b: u32 = s[length>>1];
        const c: u32 = s[length - 1];

        const y = @as(u64, a + (b << 8));
        const z = @as(u32, @truncate(length)) + (c << 2);

        const y64: u64, _ = @mulWithOverflow(y, k2);
        const mod: u64, _ = @mulWithOverflow(@as(u64, z), k3);
        const shift, _ = @mulWithOverflow(shiftMix(y64 ^ mod), k2);

        return shift;
    }

    return k2;
}

fn ch16(u: u64, v: u64) u64 {
    return hash128to64(combine(u, v));
}

fn hash128to64(x: u128) u64 {
    const mul: u64 = 0x9ddfea08eb382d69;

    const high: u64 = @truncate(x >> 64);
    const low: u64 = @truncate(x);

    var a, _ = @mulWithOverflow((low ^ high), mul);
    a ^= a >> 47;

    var b, _= @mulWithOverflow((high ^ a), mul);
    b ^= b >> 47;
    b, _ = @mulWithOverflow(b, mul);

    return b;
}

fn weakHash32SeedsByte(bytes: []const u8, a: u64, b: u64) struct { u64, u64 } {
    assert(bytes.len >= 32);

    return weakHash32Seeds(
    mem.readInt(u64, bytes[0..8], .little),
    mem.readInt(u64, bytes[8..16], .little),
    mem.readInt(u64, bytes[16..24], .little),
    mem.readInt(u64, bytes[24..32], .little),
    a,
    b
);
}

fn weakHash32Seeds(w: u64, x: u64, y: u64, z: u64, a: u64, b: u64) struct { u64, u64 } {
    var la, _ = @addWithOverflow(a, w);
    var lb: u64, _ = @addWithOverflow(b, la);
    lb, _ = @addWithOverflow(lb, z);
    lb = rot64(lb, 21);

    const c = la;

    la, _ = @addWithOverflow(la, x);
    la, _ = @addWithOverflow(la, y);
    lb, _ = @addWithOverflow(lb, rot64(la, 44));

    const l: u64, _ = @addWithOverflow(la, z);
    const h: u64, _ = @addWithOverflow(lb, c);

    return .{ l, h };
}

fn rot64(val: u64, shift: u6) u64 {
    if (shift == 0) return val;

    const right_shift: u6 = @as(u6, @truncate(64 - @as(u8, shift)));

    return (val >> shift) | val << right_shift;
}

fn shiftMix(val: u64) u64 {
    return val ^ (val >> 47);
}

fn combine(low: u64, high: u64) u128 {
    return (@as(u128, high) << 64) | low;
}

fn readU64(bytes: []const u8) u64 {
    if (bytes.len >= 8) {
        return mem.readInt(u64, bytes[0..8], .little);
    }

    var buffer: [8]u8 = @splat(0);
    @memcpy(buffer[0..bytes.len], bytes);

    return mem.readInt(u64, &buffer, .little);
}

fn readU32(bytes: []const u8) u64 {
    if (bytes.len >= 4) {
        return mem.readInt(u32, bytes[0..4], .little);
    }

    var buffer: [4]u8 = @splat(0);
    @memcpy(buffer[0..bytes.len], bytes);

    return mem.readInt(u32, &buffer, .little);
}

const testing = std.testing;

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
}

test "ch33to64: ensure correct hash" {
    const allocator = testing.allocator;

    const str = try allocator.dupe(u8, "0123456789ABCDEF0123456789ABCDEF0123456789ABCDEF0123456789ABCDEF");
    defer allocator.free(str);

    const hash = ch33to64(str, str.len);

    try testing.expectEqual(11880147014311939732, hash);
}

test "ch17to32: ensure correct hash" {
    const allocator = testing.allocator;

    const str = try allocator.dupe(u8, "0123456789ABCDEF0123456789ABCD");
    defer allocator.free(str);

    const hash = ch17to32(str, str.len);

    try testing.expectEqual(14177503367131112548, hash);
}

test "ch0to16: ensure correct hash" {
    const allocator = testing.allocator;

    {
        const str = try allocator.dupe(u8, "0123456789");
        defer allocator.free(str);

        const hash = ch0to16(str, str.len);

        try testing.expectEqual(12631666426400459317, hash);
    }

    {
        const str = try allocator.dupe(u8, "012345");
        defer allocator.free(str);

        const hash = ch0to16(str, str.len);

        try testing.expectEqual(1503019890839000422, hash);
    }

    {
        const str = try allocator.dupe(u8, "012");
        defer allocator.free(str);

        const hash = ch0to16(str, str.len);

        try testing.expectEqual(10004111379364466413, hash);
    }

    {
        const str = try allocator.dupe(u8, "");
        defer allocator.free(str);

        const hash = ch0to16(str, str.len);

        try testing.expectEqual(k2, hash);
    }
}

test "ch16: ensure correct hash" {
    const u: u64 = 0x1122334455667788;
    const v: u64 = 0x99AABBCCDDEEFF00;

    const hash = ch16(u, v);

    try testing.expectEqual(2011662952459183621, hash);
}

test "hash128to64: ensure correct hash" {
    const num: u128 = 0x112233445566778899AABBCCDDEEFF00;

    const hash = hash128to64(num);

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

    try testing.expectEqual(333589231245553849275938947166369298482, combine(v_low, v_high));
}

test "weakHash32Seeds: ensure correct hash" {
    const v_high, const v_low = weakHash32Seeds(
    1122,
    3344,
    5566,
    7788,
    9900,
    1122
    );

    try testing.expectEqual(511343921046975789673230, combine(v_low, v_high));
}

test "rot64: ensure correct bitwise right rotate" {
    const num: u64 = 0x1122334455667788;

    const value = rot64(num, 33);

    try testing.expectEqual(3076868683567536546, value);
}

test "shiftMix: ensure correct shift" {
    const num: u64 = 0x1122334455667788;

    const value = shiftMix(num);

    try testing.expectEqual(1234605616436499916, value);
}

test "combine: ensure correct output" {
    const high: u64 = 0x1122334455667788;
    const low: u64 = 0x99AABBCCDDEEFF00;

    const value = combine(low, high);

    try testing.expectEqual(0x112233445566778899AABBCCDDEEFF00, value);

    try testing.expectEqual(high, @as(u64, @truncate(value >> 64)));
    try testing.expectEqual(low, @as(u64, @truncate(value)));
}

test "readU64: ensure correct read" {
    const allocator = testing.allocator;

    const str = try allocator.dupe(u8, "Dijon");
    defer allocator.free(str);

    var buffer: [8]u8 = @splat(0);
    @memcpy(buffer[0..str.len], str);

    const resp = readU64(str);

    try testing.expectEqual(mem.readInt(u64, &buffer, .little), resp);
}

test "readU32: ensure correct read" {
    const allocator = testing.allocator;

    const str = try allocator.dupe(u8, "Dijon");
    defer allocator.free(str);

    var buffer: [4]u8 = @splat(0);
    @memcpy(&buffer, str[0..buffer.len]);

    const resp = readU32(str);

    try testing.expectEqual(mem.readInt(u32, &buffer, .little), resp);
}
