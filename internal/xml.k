namespace xml;
import std;
fn attr(header: const u8[:], name: const u8[:]) -> const u8[:] {
    let hlen = header.len; let nlen = name.len;
    let need = nlen + 3;
    var i = 0;
    while i + need <= hlen {
        if header[i] == 32 && header[i + 1 + nlen] == 61 && header[i + 2 + nlen] == 34 && header[i + 1..i + 1 + nlen] == name {
            let vstart = i + need;
            var j = vstart;
            while j < hlen && header[j] != 34 { j += 1; }
            return if j < hlen { header[vstart..j] } else { "" };
        }
        i += 1;
    }
    return "";
}
fn unescape(s: const u8[:], out: u8[>..]&) -> bool {
    var i = 0; let slen = s.len;
    while i < slen {
        if s[i] != 38 { if s[i] == 60 { return false; } out.push(s[i]); i += 1; continue; }
        let rest = s[i..];
        if starts_with(rest, "&amp;") { out.push(38); i += 5; }
        else if starts_with(rest, "&lt;") { out.push(60); i += 4; }
        else if starts_with(rest, "&gt;") { out.push(62); i += 4; }
        else if starts_with(rest, "&quot;") { out.push(34); i += 6; }
        else if starts_with(rest, "&apos;") { out.push(39); i += 6; }
        else if starts_with(rest, "&#") {
            let stop = find(rest, ";"); if stop < 3 || stop > 10 || stop >= rest.len { return false; }
            let hex = rest[2] == 120; let first = if hex { 3 } else { 2 }; var cp = 0;
            for j in stop - first { let c: i64 = rest[first + j];
                if c >= 48 && c <= 57 { cp = cp * (if hex { 16 } else { 10 }) + c - 48; }
                else if hex && c >= 65 && c <= 70 { cp = (cp << 4) + c - 55; }
                else if hex && c >= 97 && c <= 102 { cp = (cp << 4) + c - 87; } else { return false; }
            }
            if cp == 0 || cp > 1114111 || (cp >= 55296 && cp <= 57343) { return false; } push_utf8(out, cp); i += stop + 1;
        } else { return false; }
    } return true;
}
struct Part { start: i64 = 0, body: i64 = 0, end: i64 = 0, }
fn find_close(s: const u8[:], body: i64, tag: const u8[:]) -> i64 {
    let slen = s.len; let tlen = tag.len; let clen = tlen + 3;
    var i = body;
    while i >= 0 && i + clen <= slen { if s[i] == 60 && s[i + 1] == 47 && s[i + 2 + tlen] == 62 && s[i + 2..i + 2 + tlen] == tag { return i; } i += 1; } return -1;
}
fn next(s: const u8[:], tag: const u8[:], pos: i64&, out: Part&) -> i64 {
    let slen = s.len; let tlen = tag.len; var p = pos;
    while p >= 0 && p + tlen + 1 <= slen {
        if s[p] != 60 { p += 1; continue; }
        if s[p + 1..p + 1 + tlen] != tag { p += 1; continue; }
        let start = p; p = start + 1 + tlen;
        if p >= slen { return -1; }
        let after = s[p];
        if after != 32 && after != 47 && after != 62 { continue; }
        var gt = p; while gt < slen && s[gt] != 62 { gt += 1; }
        if gt >= slen { return -1; }
        let body = gt + 1;
        if body >= 2 && s[body - 2] == 47 { out = Part { start: start, body: body, end: body }; pos = body; return 1; }
        let close_at = find_close(s, body, tag); if close_at < 0 { return -1; }
        pos = close_at + tlen + 3; out = Part { start: start, body: body, end: close_at }; return 1;
    }
    return 0;
}
fn content(s: const u8[:], tag: const u8[:], out: u8[>..]&) -> i64 {
    var part = Part { .. }; var pos = 0; let rc = next(s, tag, pos, part); if rc != 1 { return rc; }
    if part.body < 0 || part.end < part.body || part.end > s.len || !unescape(s[part.body..part.end], out) { return -1; }
    if next(s, tag, pos, part) != 0 { return -1; } return 1;
}
