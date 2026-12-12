namespace xml;
import std;
fn attr(header: const u8[:], name: const u8[:]) -> const u8[:] {
    let start = str(" ", name, "=\""); let at = find(header, start); if at < 0 { return ""; }
    let rest = header[at + start.len..]; let n = find(rest, "\""); if n < 0 { return ""; } return rest[0..n];
}
fn unescape(s: const u8[:], out: u8[>..]&) -> bool {
    var i = 0; while i < s.len {
        if s[i] != 38 { if s[i] == 60 { return false; } out.push(s[i]); i += 1; continue; }
        let rest = s[i..];
        if starts_with(rest, "&amp;") { out.push(38); i += 5; }
        else if starts_with(rest, "&lt;") { out.push(60); i += 4; }
        else if starts_with(rest, "&gt;") { out.push(62); i += 4; }
        else if starts_with(rest, "&quot;") { out.push(34); i += 6; }
        else if starts_with(rest, "&apos;") { out.push(39); i += 6; }
        else if starts_with(rest, "&#") {
            let stop = find(rest, ";"); if stop < 3 || stop > 10 { return false; }
            let hex = rest[2] == 120; let first = if hex { 3 } else { 2 }; var cp = 0;
            for j in stop - first { let c: i64 = rest[first + j];
                if c >= 48 && c <= 57 { cp = cp * (if hex { 16 } else { 10 }) + c - 48; }
                else if hex && c >= 65 && c <= 70 { cp = cp * 16 + c - 55; }
                else if hex && c >= 97 && c <= 102 { cp = cp * 16 + c - 87; } else { return false; }
            }
            if cp == 0 || cp > 1114111 || (cp >= 55296 && cp <= 57343) { return false; } push_utf8(out, cp); i += stop + 1;
        } else { return false; }
    } return true;
}
struct Part { start: i64 = 0, body: i64 = 0, end: i64 = 0, }
fn next(s: const u8[:], tag: const u8[:], pos: i64&, out: Part&) -> i64 {
    let needle = str("<", tag); var p = pos;
    while p < s.len {
        let delta = find(s[p..], needle); if delta < 0 { return 0; } let start = p + delta; p = start + needle.len;
        if p >= s.len { return -1; } if s[p] != 32 && s[p] != 47 && s[p] != 62 { continue; }
        let m = find(s[p..], ">"); if m < 0 { return -1; }
        let body = p + m + 1;
        if s[body - 2] == 47 { out = Part { start: start, body: body, end: body }; pos = body; return 1; }
        let close = str("</", tag, ">"); let len = find(s[body..], close); if len < 0 { return -1; }
        pos = body + len + close.len; out = Part { start: start, body: body, end: body + len }; return 1;
    }
    return 0;
}
fn content(s: const u8[:], tag: const u8[:], out: u8[>..]&) -> i64 {
    var part = Part { .. }; var pos = 0; let rc = next(s, tag, pos, part); if rc != 1 { return rc; }
    if !unescape(s[part.body..part.end], out) { return -1; }
    if next(s, tag, pos, part) != 0 { return -1; } return 1;
}
