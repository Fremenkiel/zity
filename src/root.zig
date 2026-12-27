const std = @import("std");

const cityHash = @import("cityHash.zig");

pub const cityHash64 = cityHash.cityHash64;
pub const cityHash128 = cityHash.cityHash128;

const testing = std.testing;

test {
    testing.refAllDecls(@This());
}
