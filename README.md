# k-office-xlsx

K1381 · 工作簿交换 · **v0.2.0** · K `>=0.8.5` · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

只读 XLSX 预览，最多 16 表、128 个显式单元格，每项文本和公式上限 256 字节。ZIP 支持存储或 DEFLATE、最多 128 个条目、单项 4 MiB、累计解压 16 MiB。核验已读成员 CRC。支持常规无前缀双引号 OOXML、共享或内联文本、样式索引及公式缓存。页数按工作表加手动横向分页符统计。拒绝未知单元格子结构、合并、绘图和列分页。非完整 XML 校验，未解析的版式及元数据仍需保留原文件。无公式重算、自动分页或写回。

## 架构与安装

根门面 [`office_xlsx.k`](office_xlsx.k) 暴露公开类型与 API，核心实现隔离在 [`internal/`](internal/) 目录。

在消费项目运行以下命令安装并锁定兼容版本，随后在源码中 `import office_xlsx;`：

```sh
k add kense-labs/k-office-xlsx --version "^0.2.0"
k lock
k audit
```

## 本地验证与版本演进

[实现](office_xlsx.k) · [端到端测试](tests/e2e.k) · [形式化验证与反例](verification/README.md) · [变更日志](CHANGELOG.md)

```sh
k task ci
# 或分步执行：
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
k publish --dry-run
```

验证域：样式号 0–4、样式数 0–3，四种单元格类型与空、零、一、内联文本组合。对照独立真值表检查内容、样式及失败旧值。端到端内嵌 XlsxWriter 3.3.5 的两表文件及 OpenPyXL 3.1.5 重存结果，后者无公式缓存。

[设计](DESIGN.md)、[接口草案](API.md)与[验收规划](ACCEPTANCE.md)保留立项约定；版本演进遵循 [SemVer 2.0.0](https://github.com/kense-labs/kense/blob/main/ecosystem/VERSIONING.md)。
