# 学号显示与音乐播放器

安陆 EG4X20BG256 数字电子技术综合大作业。用同一个 50 MHz 时钟驱动四位共阳数码管、蜂鸣器和 RGB LED，三组选曲分别显示 0323、0302、0308。默认组为 0323。

## 操作与播放行为

| 按键 | 学号后四位 | 旋律 | RGB 点亮掩码 |
| --- | --- | --- | --- |
| KEY1，D3 | 0323，默认 | 晨光 | 001，P12 |
| KEY2，E4 | 0302 | 漫步 | 010，N12 |
| KEY3，E3 | 0308 | 回响 | 011，P12 与 N12 混色，实物效果待确认 |
| KEY0，C3 | 全局复位 | 释放后从“晨光”开头播放 | 复位期间关闭 |

三段旋律各有 40 个 250 ms 时隙，每轮 10 s，结束后循环。每个发声音符末尾留 20 ms 断音，休止符全程静音，时长均包含在 10 s 中。RGB 按当前组的掩码点亮，亮度随音高增加，断音及休止时关闭。

按键经过同步及 10 ms 消抖，一次稳定按下触发一次选曲，长按不会重复触发。再次选择当前曲目也会从头播放；同周期出现多个选曲事件时，优先顺序为 KEY1、KEY2、KEY3。

复位低有效，异步清除状态并同步释放。复位期间数码管位选关闭、蜂鸣器静音、RGB 熄灭；释放后恢复默认学号和第一段旋律。

## 电路结构

![模块连接图](docs/assets/architecture.png)

| 文件 | 作用 |
| --- | --- |
| `rtl/student_music_top.v` | 连接各模块，保存学号，转换物理位选极性并配置第三组颜色 |
| `rtl/reset_sync.v` | 复位异步置位、同步释放 |
| `rtl/key_filter.v` | 两级同步、10 ms 消抖及单周期按下事件 |
| `rtl/sevenseg_scan.v` | 数字译码、1 kHz 整帧扫描及切位消隐 |
| `rtl/music_player.v` | 三组乐谱、250 ms 时隙及 10 s 循环 |
| `rtl/tone_generator.v` | 音高查表与 50% 占空比蜂鸣器方波 |
| `rtl/rgb_pitch.v` | 按可配置颜色掩码选择通道，按音高调节 PWM 亮度 |
| `constraints/player.adc` | 任务书引脚约束 |
| `constraints/player.sdc` | 50 MHz 时钟与时序约束 |

完整任务、引脚及评分见 [任务要求](docs/requirements.md)，乐谱计时和音高计算见 [音乐设计](docs/music.md)，演示和问答见 [答辩与验收](docs/defense.md)。三段参考试听及逐槽乐谱位于 [preview](preview/README.md)。

## 运行仿真

在仓库根目录打开 PowerShell，使用 Vivado 2018.3 自带的 XSim：

```powershell
.\tools\run_sim.ps1
```

若安装位置不同，指定其 `bin` 目录：

```powershell
.\tools\run_sim.ps1 -VivadoBin 'D:\Xilinx\Vivado\2018.3\bin'
```

脚本自动编译 `rtl/*.v`，逐个运行 `tb/tb_*.sv`，在 `build/sim/<测试名>/` 保存编译日志、运行日志及 `waveform.vcd`。测试覆盖乐谱循环与断音、全部音高、按键与显示等外设行为，以及顶层选曲和复位联动。音高测试的 VCD 只记录前 10 ms，全部音符的检查继续执行并写入日志。只有运行日志含 `PASS` 且没有失败信息时，脚本才将该项记为通过；运行状态以实际日志为准。

乐谱和部分外设测试缩小计数参数以覆盖完整过程，音高测试保留 50 MHz 参数。缩小时钟的仿真结果需要连同参数说明阅读，不能当作上板测量值。

## TD 工程

综合顶层为 `student_music_top`，目标器件为 `EG4X20BG256`。`project/build.tcl` 根据自身路径定位仓库，读取 RTL、引脚及 20 ns 时钟约束，执行综合、布局布线并生成配置文件。在仓库根目录运行：

```powershell
.\tools\run_td.ps1
```

若 TD 安装在其他目录，用 `-TdExecutable` 指定 `td_commands_prompt.exe` 的完整路径。脚本会处理中文目录，检查本次配置文件及建立、保持时序结果。

构建输出位于 `build/td/`，包括 `.bit`、配套回读掩码 `.bmk`、面积报告及实现时序报告。正式文件另存于 [release](release/README.md)，下载和回读时应使用同一版本的 bit 与 mask。

## 已完成的验证

正式版本 5 项自检均已通过，包括三段旋律各两轮完整计数、默认 50 MHz 边界、15 个音符周期、外设及顶层联动。顶层测试对照两种物理位选极性及第三组混色输出，并要求每组选中后 3000 拍内出现非零 RGB 有效样本，避免一直全灭仍通过。TD 6.2 使用 447 个 LUT、174 个寄存器和 455 个逻辑单元；50 MHz 下建立余量 7.216 ns，保持余量 0.202 ns，时序违例端点为 0。

原始日志、VCD、实现报告和源文件校验值见 [验证记录](docs/evidence/README.md)。可编辑的 [设计报告](docs/学号显示与音乐播放器设计报告.docx) 包含设计推导、真实波形以及全部 RTL 和测试源码。仿真、工具时序分析和实板验收分别记录。

## 实板记录与待验收项

已连接开发板并实际读取到 EG4X20。物理位选改为低有效后，用户反馈数字显示“现在正常”。扫描器内部 `digit_select` 仍高有效；顶层 `DIGIT_ACTIVE_LOW=1` 将其转换为板端低有效，设为 0 可输出任务书规定的高有效位选。按键和复位低有效，RGB 默认低有效。

M12 单路持续拉低及拉高两次对照测试，用户均反馈不亮。当前正式版本把 `STUDENT2_COLOR` 设为 `3'b011`，通过 P12、N12 合成第三组颜色；混色后的实物效果尚未确认，原第三路也未恢复。若课程要求三原色通道独立工作，需修好对应硬件，再将第三组恢复为 `3'b100`。

此前混色版 SRAM 下载进度到达 100%，完整回读随后因 USB 读错中断。此次 Flash 固化尝试仍在识别阶段报告 `Unknown cable` 和 USB open error，尚未进入 `FLASH_PROGRAM_BEGIN`，没有发送擦写命令，固化未完成。旧的 3010 重启要求仍未满足，系统最近启动时间为 2026-11-02 23:26:42。此前低位选版本的官方 IDCODE/DONE 通过也不能算作最终混色版通过。

用户完成系统重启并恢复下载器后，在仓库根目录检查连接，再固化：

```powershell
.\tools\program_board.ps1 -Operation Flash -CheckOnly
.\tools\program_board.ps1 -Operation Status
.\tools\program_board.ps1 -Operation Flash
```

`Flash` 依次写入、校验、从 Flash 重新加载并检查官方 IDCODE/DONE，默认超时 300 秒。`VerifyFlash` 和 `Refresh` 可分别校验和重新加载。完整用法见 [工具说明](docs/toolchain.md#下载与回读状态)。11项无USB模拟检查通过，检查操作顺序和失败立即停止；它不代表实板固化通过。Flash 重新加载也不能替代实际断电再上电的保持验证。

若 Status 已识别 EG4X20，仅因空 Flash 等原因导致 DONE 未置位，仍可执行 Flash；遇到 `Unknown cable` 或 USB open error 时先恢复连接。

音高、10 s 循环、混色效果及完整按键验收尚无可靠实板测量，不能记为硬件全通过。实板记录与软件验证分别列在 [验收表](docs/defense.md#实物验收记录)。班级、姓名、完整学号及课程报告模板仍待补齐。
