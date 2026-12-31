# 实板调试记录

**后续结果**　2026-12-22 完成正式版本 Flash 写入、校验和重载，稍后独立状态检查通过，用户确认断电再上电显示 0323。以下保留 11 月和此前 SRAM 调试历史。[后续固化记录](flash-validation-2026-12-22.md)

数码管最初显示近似 2888 或 8888。对照版本仅反转物理位选，其他逻辑保持不变；下载后用户确认显示正常。正式配置因此采用 `DIGIT_ACTIVE_LOW=1`，扫描器内部仍使用高有效独热位选。

0308 的第三路灯光仍不亮。两个独立诊断版本分别让任务书所列 M12 通道持续输出低电平、高电平，用户两次均反馈没有灯光响应。测试排除了音乐休止和 PWM 占空比过低造成的熄灭，但没有电压测量或板级原理图，尚不能确定是接线、板卡版本还是器件问题。

当前兼容配置使用 `STUDENT2_COLOR=3'b011`，让第三组由 P12、N12 两路合成不同于前两组的混合颜色，亮度仍由音符控制。M12 本身没有恢复，混色后的实物效果尚待确认。若验收要求三条原色通道分别独立工作，仍需核查第三路硬件；不能把混色替代当作第三路修复。

| 证据 | 范围与结果 |
| --- | --- |
| `probe_cable_retry.log` | 下载器恢复后识别到 EG4X20 |
| `load_low_digit_test.log` | 位选反相对照版 SRAM 下载完成 |
| `verify_done_official.log` | 上述对照版本的官方 IDCODE、DONE 位比较通过 |
| `attempt3_readback_pass_status_tool_error.log` | 上述对照版本完成完整回读；旧版状态查询命令随后返回空错误 |
| `load_blue_full_test.log` | M12 持续低电平诊断版本下载完成，用户反馈不亮 |
| `load_blue_high_test.log` | M12 持续高电平诊断版本下载完成，用户反馈不亮 |
| `program_sram.log` | 混色版下载完成，后续完整回读因 USB 读错误中断 |
| `restore_mixed_color.log` | 连接恢复尝试仍报 Unknown cable，未再次写入 |
| `flash_preflight_20261103.stdout.log` | Flash 流程在器件识别阶段报 USB open error，未开始擦写 |
| `program_flow_mock.json` | 11 项纯 Tcl 流程检查通过，不接触 USB |
| `status.json` | 11 月调试阶段状态及证据归属的机器可读记录 |

官方 DONE 序列由本机安陆工具生成，先比较 IDCODE `00014C35`，再以掩码 `04000000` 检查 DONE 位。原始文件保存在 `check_done_official.svf`。

旧下载器在长回读过程中卡住并占用 USB。管理员设备重启返回 3010，Windows 要求重启系统后生效；当时尚未执行整机重启和 Flash 写入。后续固化见页首记录，0308 混色等功能仍待单项核对。

11 月 3 日再次检查，Windows 设备状态显示正常，但安陆工具仍列出 `0:Unknown cable`，读取器件时返回 `USB device open error`。Flash 入口在身份检查处退出，未输出 `FLASH_PROGRAM_BEGIN`，因此本次没有发送擦写命令。

脚本的 `Flash` 操作依次执行 `program_spi -v`、`verify_spi`、`refresh`，最后用官方 SVF 检查 IDCODE 和 DONE；任一步失败即退出。默认等待上限为 300 秒。连接恢复后运行 `tools/program_board.ps1 -Operation Flash`，日志全部通过后再做断电保留验证。`VerifyFlash` 和 `Refresh` 可分别校验 Flash、从 Flash 重新加载。命令依据本机安陆 BitWizard 配置和帮助。11 月流程未完成，12 月后续结果见页首记录。

`tools/test_program_flow.py` 使用独立 Tcl 解释器模拟下载命令，检查 6 个操作、错误器件和 4 处故障中止，共 11 项通过。它验证脚本控制逻辑，不能证明 Flash 已写入或板上功能正常。

16 秒麦克风采样未能可靠辨认蜂鸣器旋律或循环，未记为声学通过。原始录音仅在本机工作目录中保留，没有上传仓库。当前报告保留待实测项。
