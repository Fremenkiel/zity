const std = @import("std");

const cityHash = @import("cityHash.zig");
// pub const cityHash64 = cityHash.cityHash64;

const testing = std.testing;

test {
    _ = @import("cityHash.zig");
    testing.refAllDecls(@This());
}
