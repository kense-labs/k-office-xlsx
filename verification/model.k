import std;
import office_xlsx from "..";
fn law(index: i64, expected: bool, actual: bool, post: bool) {
    print(index, " ", if expected { 1 } else { 0 }, " ", if actual { 1 } else { 0 }, " ", if post { 1 } else { 0 });
}
fn main() {
    let kinds = ["n", "inlineStr", "s", "bad"];
    let bodies = ["", "<v>0</v>", "<v>1</v>", "<is><t>A</t></is>"];
    var k = 0;
    for style in 5 { for mode in 4 { for variant in 4 { for cap in 4 {
        let header = str("<c r=\"B1\" s=\"", style, "\" t=\"", kinds[mode], "\">");
        var cell = office_xlsx::Cell { sheet: 42, style: 99, .. };
        let rc = office_xlsx::read_cell(header, bodies[variant], "<si><t>表</t></si>", cap, 1, cell);
        let want = style < cap && ((mode == 0 && variant < 3) || (mode == 1 && variant == 3) || (mode == 2 && variant == 1));
        let value = if mode == 2 { "表" } else { if variant == 3 { "A" } else { if variant == 1 { "0" } else { if variant == 2 { "1" } else { "" } } } };
        let ok = if want { cell.style == style && cell.sheet == 1 && cell.value[..] == value && cell.address[..] == "B1" } else { cell.style == 99 && cell.sheet == 42 };
        law(k, want, rc == 0, ok); k += 1;
    } } } }
}
