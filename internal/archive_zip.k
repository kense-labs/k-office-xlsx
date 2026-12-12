namespace archive_zip;

import std;

fn safe(name: const u8[:]) -> bool {
    if name.len == 0 || name[0] == '/' || contains(name, 92) || contains(name, 0) || contains(name, 58) { return false; }
    for part in split(name, '/') { if part == ".." || part == "." || part.len == 0 { return false; } }
    return !ends_with(name, "/");
}

fn update(previous: u32, s: const u8[:]) -> u32 {
    var state: u32 = previous ^ 0xffffffff;
    for c in s { state ^= c; for j in 8 { if (state & 1) != 0 { state = (state >> 1) ^ 0xedb88320; } else { state >>= 1; } } }
    return state ^ 0xffffffff;
}
fn checksum(s: const u8[:]) -> u32 { return update(0, s); }
fn verify(s: const u8[:], value: u32) -> bool { return checksum(s) == value; }

fn little(b: const u8[:], at: i64, n: i64) -> i64 {
    var x = 0; for j in n { x = x * 256 + b[at + n - j - 1]; } return x;
}
