# k-office-xlsx

K1381 · 工作簿交换 · **实验性实现** · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

只读 XLSX 预览，最多 16 表、128 个显式单元格，每项文本和公式上限 256 字节。ZIP 支持存储或 DEFLATE、最多 128 个条目、单项 4 MiB、累计解压 16 MiB。核验已读成员 CRC。支持常规无前缀双引号 OOXML、共享或内联文本、样式索引及公式缓存。页数按工作表加手动横向分页符统计。拒绝未知单元格子结构、合并、绘图和列分页。非完整 XML 校验，未解析的版式及元数据仍需保留原文件。无公式重算、自动分页或写回。

## 使用与验证

在消费项目运行 `k add kense-labs/k-office-xlsx` 和 `k lock`，然后在源码中使用 `import office_xlsx;`。

[实现](office_xlsx.k) · [端到端示例](tests/e2e.k) · [验证记录与反例](verification/README.md)

~~~sh
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
~~~

样式号 0–4、样式数 0–3，四种单元格类型与空、零、一、内联文本组合。对照独立真值表检查内容、样式及失败旧值。端到端内嵌 XlsxWriter 3.3.5 的两表文件及 OpenPyXL 3.1.5 重存结果，后者无公式缓存。

[设计](DESIGN.md)、[接口草案](API.md)和[验收规划](ACCEPTANCE.md)保留立项时的约定。已验证边界以当前证据为准。
