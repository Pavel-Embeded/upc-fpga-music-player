# 2026-12-22 实板固化与断电启动记录

对象为 EG4X20BG256 开发板，代码基线为 [284966f](https://github.com/Pavel-Embeded/upc-fpga-music-player/commit/284966f9d23738344ac52fe6f8d7a7ab214a69c1)。本次使用的 [student_music_top.bit](../../../release/student_music_top.bit) 和 [student_music_top.bmk](../../../release/student_music_top.bmk) 与仓库发布清单的两个 SHA-256 一致。

| 项目 | 当次工具日志或观察 | 结果 |
| --- | --- | --- |
| 写入 SPI Flash | `flash.stdout.log`，`FLASH_PROGRAM_PASS` | 通过 |
| 独立校验 Flash | `flash.stdout.log`，`FLASH_VERIFY_PASS` | 通过 |
| 从 Flash 重新加载 | `flash.stdout.log`，`FLASH_RELOAD_PASS` | 通过 |
| 重载后立即检查 DONE | `PRG-9507 ERROR: line 293 read = 0x00   ref = 0x01` | 当次即时检查未通过 |
| 随后独立状态检查 | `status.stdout.log`，识别 EG4X20，官方状态检查成功并输出 `BOARD_Status_PASS` | 通过 |
| 断电后重新上电 | 用户观察到自动显示 0323 | 冷启动默认显示已确认 |

2026-11-03 的 USB 识别失败和旧版 SRAM 回读记录保留在 [实板调试历史](README.md)。2026-12-22 的写入、校验、重载、状态检查和冷启动属于后续记录。上表摘自当次本地工具日志和现场反馈。

冷启动观察覆盖默认数字显示。三组选曲、复位、实际音高、10 秒循环与 RGB 混色仍须按 [验收表](../../defense.md#实物验收记录)逐项记录。
