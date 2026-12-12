# 有限域契约验证

- 实现提交 `1f3694fa6e59640a1f9c80fc2c67cd46cefbdf51`，工具 `k v0.4.1-65-gaa152f5 (runtime ad0b647c1a57)`
- [端到端程序](../tests/e2e.k) 通过。验证范围为只读 XLSX 预览，最多 16 表、128 个显式单元格，每项文本和公式上限 256 字节。ZIP 支持存储或 DEFLATE、最多 128 个条目、单项 4 MiB、累计解压 16 MiB。核验已读成员 CRC。支持常规无前缀双引号 OOXML、共享或内联文本、样式索引及公式缓存。页数按工作表加手动横向分页符统计。拒绝未知单元格子结构、合并、绘图和列分页。非完整 XML 校验，未解析的版式及元数据仍需保留原文件。无公式重算、自动分页或写回。
- [独立判据及枚举](model.k) 生成 320 个观察值，期望为真的有 30 个，为假的有 290 个。
- 输入边界为样式号 0–4、样式数 0–3，四种单元格类型与空、零、一、内联文本组合。对照独立真值表检查内容、样式及失败旧值。端到端内嵌 XlsxWriter 3.3.5 的两表文件及 OpenPyXL 3.1.5 重存结果，后者无公式缓存。
- 契约文件 SHA-256 为 `8b68dc612ff591bef03a184abab429ec1feb65edec2f54d406104c49af105a8c`。

## 结果

```text
states: 639 generated, 320 distinct, 0 left on queue, depth 2
actions (times enabled): Done=319 Evaluate=319
VERDICT: PASS
states: 641 generated, 321 distinct, 0 left on queue, depth 2
actions (times enabled): Done=320 Evaluate=320
VERDICT: PASS
```

TLC 穷举前 N−1 和全部 N 个观察值。每个编号由 K 测试程序的循环确定。每行包含编号、独立预期、实际判定与后置条件。模型校验判定相符且后置条件成立。检查对象是实际 K 代码在有限域内的结果表，不覆盖未枚举输入、真实并发交错、编译器正确性或外部服务行为。

## 反例

在临时副本把 `n >= count` 改为 `n > count` 后，第 0 号观察值出现反例。预期 0，实际 1，后置条件 0。模型中反转 Observed 判断也触发 ContractHolds 违规。原始源码未被更改。

## 复核

运行 `k run tests/e2e.k` 和 `k run verification/model.k`。正式复核使用 kense 主仓库的 [验证脚本](https://github.com/kense-labs/kense/blob/main/ecosystem/verify.py) 和 dmoka/skills 的 model-check-design 工具。
