# 下载文件

`student_music_top.bit` 由本仓库 RTL 和约束经安陆 TD 6.2.168116 生成，目标器件为 EG4X20BG256，时钟 50 MHz，默认显示 0323。

正式版本默认 `DIGIT_ACTIVE_LOW=1`，第三组颜色为 `STUDENT2_COLOR=3'b011`。第三组使用 P12、N12 混色，实物效果尚未确认，原 M12 第三路未恢复。

bit 文件大小为 629637 字节，SHA-256 为：

```text
65097f7b5137fd15b210b5d54e90ff093a3129a422063023d79af7200b368372
```

配套回读掩码为 `student_music_top.bmk`，SHA-256 为：

```text
5b7daa739e895d728b40cce906df71a8adf161eadc0af48a153100032aef0941
```

bit 与 bmk 必须配套使用。正式版本五项仿真自检通过；TD 使用 447 LUT、174 FF、455 LE，50 MHz 下建立余量 7.216 ns、保持余量 0.202 ns，违规端点为 0。构建证据位于 `docs/evidence/td/`。

2026 年 12 月 22 日，正式 BIT 完成 Flash 写入、校验和重载。重载后立即检查 DONE 未通过，稍后独立状态检查通过。用户确认断电后重新上电自动显示 0323。11 月 3 日的 USB 失败属于早期尝试。[实板固化与冷启动记录](../docs/evidence/hardware/flash-validation-2026-12-22.md)

更换配置版本时，先用 `tools/program_board.ps1 -Operation Status` 核对器件，再按 [工具说明](../docs/toolchain.md#下载与回读状态)执行。复用此版本时仍使用同版 BIT 与 BMK。

混色、音高、10 s 实际周期和完整按键功能仍待实板验收。若课程要求三原色独立工作，需要修复第三路硬件。修改 RTL 或约束后，应重新运行仿真和实现，使用新生成的同版文件。
