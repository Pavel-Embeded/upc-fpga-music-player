# 下载文件

`student_music_top.bit` 由本仓库 RTL 和约束经安陆 TD 6.2.168116 生成，目标器件为 EG4X20BG256，时钟 50 MHz，默认显示 0323。

文件大小为 629637 字节，SHA-256 为：

```text
e4ca4ac1b7a67dc03219e39772a8fe00e6830489acd1cd10947502c5ffeb476e
```

构建及时序证据位于 `docs/evidence/td/`。当前尚无实板验收，默认按键、复位与 RGB 低有效，物理颜色及位序需结合开发板确认。修改 RTL 或约束后，应重新运行 `tools/run_sim.ps1` 和 `tools/run_td.ps1`，使用新生成的文件。
