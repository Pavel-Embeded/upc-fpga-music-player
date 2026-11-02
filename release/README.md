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

用户确认低有效位选修正后数字显示正常。此前混色版 SRAM 下载 100% 后完整回读中断，最终配置状态未完成核验。此次 Flash 尝试在器件识别时即报 `Unknown cable` 和 USB open error，未进入擦写阶段，Flash 仍未固化。设备的 3010 重启要求尚未满足；此前低位选版本的 IDCODE/DONE 通过不能用于证明最终版本。

用户重启电脑、恢复连接后，可运行 `tools/program_board.ps1 -Operation Status` 检查，再运行 `-Operation Flash`。该操作依次写入、校验、重新加载和检查官方状态，默认超时 300 秒。独立操作 `VerifyFlash` 校验已有内容，`Refresh` 从 Flash 重新加载。命令流程已通过11项无USB模拟检查，真实固化和断电保持尚未验证。

Status 已识别 EG4X20而仅DONE未置位时，可继续Flash；Unknown cable或USB open error需先恢复连接。Flash已包含校验和重新加载，不必再连续执行独立操作。

混色、音高、10 s 实际周期和完整按键功能仍待实板验收。若课程要求三原色独立工作，需要修复第三路硬件。修改 RTL 或约束后，应重新运行仿真和实现，使用新生成的同版文件。
