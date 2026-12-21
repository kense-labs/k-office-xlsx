namespace package;
import std;
import .archive_zip;
import .archive_deflate;
struct Entry { name: u8[..150] = "", begin: i64 = 0, length: i64 = 0, bytes: i64 = 0, crc: i64 = 0, method: i64 = 0, }
struct Index { entries: Entry[128] = [Entry { .. }; 128], count: i64 = 0, }
inline fn field(b: const u8[:], p: i64, n: i64) -> i64 {
    if n < 1 || n > 4 || p < 0 || p > b.len - n { return -1; } return archive_zip::little(b, p, n);
}
fn scan(b: const u8[:], out: Index&) -> bool {
    let end = b.len - 22;
    if end < 0 || b.len > 33554432 || field(b, end, 4) != 0x06054b50 || field(b, end + 4, 4) != 0 || field(b, end + 20, 2) != 0 { return false; }
    let n = field(b, end + 10, 2); if n < 1 || n > 128 || field(b, end + 8, 2) != n { return false; }
    let start = field(b, end + 16, 4); if start + field(b, end + 12, 4) != end { return false; }
    var result = Index { count: n, .. }; var pos = start; var total = 0;
    for i in n {
        if pos > end - 46 || field(b, pos, 4) != 0x02014b50 { return false; }
        let flags = field(b, pos + 8, 2); let method = field(b, pos + 10, 2);
        if (flags != 0 && flags != 2048) || (method != 0 && method != 8) { return false; }
        let length = field(b, pos + 20, 4); let size = field(b, pos + 24, 4); let crc = field(b, pos + 16, 4);
        total += size; if total > 16777216 || size > 4194304 { return false; }
        let k = field(b, pos + 28, 2); let local = field(b, pos + 42, 4);
        if k < 1 || k > 150 || pos + 46 + k > end || local + 30 + k > start { return false; }
        let name = b[pos + 46..pos + 46 + k];
        if !archive_zip::safe(name) || name != b[local + 30..local + 30 + k] { return false; }
        if field(b, local, 4) != 0x04034b50 || field(b, local + 6, 2) != flags || field(b, local + 8, 2) != method || field(b, local + 26, 2) != k { return false; }
        if field(b, local + 14, 4) != crc || field(b, local + 18, 4) != length || field(b, local + 22, 4) != size { return false; }
        let begin = local + 30 + k + field(b, local + 28, 2);
        if begin + length > start { return false; }
        for j in i { if result.entries[j].name[..] == name { return false; } }
        result.entries[i] = Entry { name: name, begin: begin, length: length, bytes: size, crc: crc, method: method };
        pos += 46 + k + field(b, pos + 30, 2) + field(b, pos + 32, 2);
    }
    if pos != end { return false; } out = result; return true;
}
fn member(b: const u8[:], index: const Index&, name: const u8[:], out: u8[>..]&) -> i64 {
    for i in index.count {
        let e = index.entries[i]; if e.name[..] != name { continue; }
        if e.begin < 0 || e.begin > b.len || e.length < 0 || e.length > b.len - e.begin { return -1; }
        let raw = b[e.begin..e.begin + e.length]; var data = str("");
        if e.method == 0 { if raw.len != e.bytes { return -1; } data.append(raw); }
        else if archive_deflate::decode_stream(raw, e.bytes, data) != 0 { return -1; }
        if data.len != e.bytes || archive_zip::checksum(data) != e.crc { return -1; }
        out.append(data); return 1;
    }
    return 0;
}
