namespace office_xlsx;
import std;
import .internal.package;
import .internal.xml;
struct Cell { sheet: i64 = 0, address: u8[..12] = "", value: u8[..256] = "", formula: u8[..256] = "", style: i64 = 0, cached: bool = false, }
struct Book { names: u8[..100][16] = [default<u8[..100]>(); 16], sheets: i64 = 0, pages: i64 = 0, styles: i64 = 0, count: i64 = 0, cells: Cell[128] = [Cell { .. }; 128], preview_only: bool = true, }
inline fn xlsx_diagnostic(rc: i64) -> const u8[:] {
    let errors = ["ok", "invalid package", "missing workbook part", "unsupported structure", "invalid cell", "preview limit"];
    if rc < 0 || rc >= errors.len { return "unknown"; } return errors[rc];
}
inline fn style_index(header: const u8[:], count: i64) -> i64 {
    let attr = xml::attr(header, "s"); if attr.len == 0 { return 0; }
    let n, ok = parse_int(attr); if !ok || n < 0 || n >= count { return -1; } return n;
}
fn cell_shape(body: const u8[:], inline_text: bool) -> bool {
    var at = 0; var part = xml::Part { .. };
    if inline_text {
        if xml::next(body, "is", at, part) != 1 || trim(body[0..part.start]).len != 0 || trim(body[at..]).len != 0 { return false; }
        let inner = body[part.body..part.end]; at = 0;
        return xml::next(inner, "t", at, part) == 1 && trim(inner[0..part.start]).len == 0 && trim(inner[at..]).len == 0;
    }
    let tags = ["f", "v"];
    for tag in tags {
        let before = at; let rc = xml::next(body, tag, at, part);
        if rc < 0 || (rc == 1 && trim(body[before..part.start]).len != 0) { return false; }
    }
    return trim(body[at..]).len == 0;
}
fn read_cell(header: const u8[:], body: const u8[:], strings: const u8[:], styles: i64, sheet: i64, out: Cell&) -> i64 {
    let ref = xml::attr(header, "r"); if ref.len == 0 || ref.len > 12 { return 4; }
    let style = style_index(header, styles); if style < 0 { return 4; }
    let kind = xml::attr(header, "t");
    if kind != "" && kind != "n" && kind != "b" && kind != "s" && kind != "str" && kind != "inlineStr" && kind != "e" { return 3; }
    if !cell_shape(body, kind == "inlineStr") { return 3; }
    var formula = str(""); if xml::content(body, "f", formula) < 0 || find(body, "<f ") >= 0 { return 3; }
    var value = str(""); let rc = xml::content(body, "v", value); if rc < 0 { return 3; }
    if kind == "s" {
        let index, ok = parse_int(value); if !ok || index < 0 || index > 65535 { return 4; }
        var part = xml::Part { .. }; var pos = 0;
        for j in index + 1 { if xml::next(strings, "si", pos, part) != 1 { return 4; } }
        value.resize(0); if xml::content(strings[part.body..part.end], "t", value) != 1 { return 3; }
    } else if kind == "inlineStr" { if xml::content(body, "t", value) != 1 { return 3; } }
    else if rc == 0 && formula.len == 0 && trim(body).len != 0 { return 3; }
    if formula.len > 256 || value.len > 256 { return 5; }
    out = Cell { sheet: sheet, address: ref, value: value, formula: formula, style: style, cached: formula.len > 0 && value.len > 0 }; return 0;
}
fn sheet_data(s: const u8[:], strings: const u8[:], book: Book&) -> i64 {
    if find(s, "<mergeCells") >= 0 || find(s, "<drawing") >= 0 || find(s, "<colBreaks") >= 0 || find(s, "<sheetData") < 0 { return 3; }
    var p = 0; var part = xml::Part { .. }; book.pages += 1;
    loop { let rc = xml::next(s, "brk", p, part); if rc < 0 { return 3; } if rc == 0 { break; } book.pages += 1; }
    p = 0;
    loop {
        let status = xml::next(s, "c", p, part); if status == 0 { break; } if status < 0 { return 3; }
        if book.count >= 128 { return 5; }
        var cell = Cell { .. };
        let rc = read_cell(s[part.start..part.body], s[part.body..part.end], strings, book.styles, book.sheets, cell);
        if rc != 0 { return rc; }
        for i in book.count { if book.cells[i].sheet == cell.sheet && book.cells[i].address[..] == cell.address[..] { return 4; } }
        book.cells[book.count] = cell; book.count += 1;
    }
    return 0;
}
fn read_workbook(data: const u8[:], out: Book&) -> i64 {
    var index = package::Index { .. }; if !package::scan(data, index) { return 1; }
    var workbook = str(""); var rels = str(""); var styles = str(""); var strings = str("");
    if package::member(data, index, "xl/workbook.xml", workbook) != 1 || package::member(data, index, "xl/_rels/workbook.xml.rels", rels) != 1 || package::member(data, index, "xl/styles.xml", styles) != 1 || package::member(data, index, "xl/sharedStrings.xml", strings) < 0 { return 2; }
    var book = Book { .. }; var p = 0; var part = xml::Part { .. };
    if xml::next(styles, "cellXfs", p, part) != 1 { return 3; }
    let count, valid = parse_int(xml::attr(styles[part.start..part.body], "count")); if !valid || count < 1 { return 3; } book.styles = count;
    p = 0;
    loop {
        let status = xml::next(workbook, "sheet", p, part); if status == 0 { break; } if status < 0 { return 3; }
        if book.sheets >= 16 { return 5; }
        let header = workbook[part.start..part.body]; let id = xml::attr(header, "r:id"); var name = str("");
        if id.len == 0 || !xml::unescape(xml::attr(header, "name"), name) || name.len == 0 || name.len > 100 { return 3; }
        book.names[book.sheets] = name; book.sheets += 1;
        var r = 0; var link = xml::Part { .. }; var sheet = str("");
        loop {
            if xml::next(rels, "Relationship", r, link) != 1 { return 2; }
            let attr = rels[link.start..link.body]; if xml::attr(attr, "Id") != id { continue; }
            let target = xml::attr(attr, "Target");
            if !ends_with(xml::attr(attr, "Type"), "/worksheet") { return 3; }
            var path = str("xl/", target); if starts_with(target, "/xl/") { path = str(target[1..]); }
            if !starts_with(path, "xl/worksheets/") || package::member(data, index, path, sheet) != 1 { return 2; } break;
        }
        let rc = sheet_data(sheet, strings, book); if rc != 0 { return rc; }
    }
    if book.sheets == 0 { return 3; } out = book; return 0;
}
