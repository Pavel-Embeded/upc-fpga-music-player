# 工具与复现

工程使用安陆 EG4X20BG256，50MHz 单时钟。`project/build.tcl` 采用 TD 非工程流程，器件数据库为 `eagle_20.db`，封装名为 `EG4X20BG256`，工具默认速度等级为 NA。这组参数已在本机 TD 6.2.168116 中完成器件导入和实际实现。

## 运行仿真

在仓库根目录打开 PowerShell：

```powershell
.\tools\run_sim.ps1
```

默认使用本机 Vivado Simulator 2018.3，只运行 Verilog 功能仿真，不调用 Xilinx 器件或原语。其他安装位置可通过 `-VivadoBin` 指定。脚本逐个编译 `tb/tb_*.sv`，必须出现该测试的 PASS，且不能出现错误，才会进入下一个测试。任何失败都会中止脚本并返回错误。

每个测试的编译日志、展开日志、仿真日志和 VCD 波形保存在 `build/sim/测试名/`。VCD 记录有用信号，省去时钟和循环变量。音调测试完整检查 15 个音符，VCD 只记录最初 10ms；其余测试的 VCD 记录完整运行。顶层波形包含当前曲目、学号、音符、播放门控、按键脉冲和数码管输出。

可单独运行某项测试：

```powershell
.\tools\run_sim.ps1 -TestBench tb_student_music_top
```

## 生成下载文件

```powershell
.\tools\run_td.ps1
```

默认工具路径为 `D:\Anlogic\TD_6.2.1_Engineer_6.2.168.116\bin\td_commands_prompt.exe`，其他位置可通过 `-TdExecutable` 指定。脚本依次运行 HDL 读取、RTL 综合、门级映射、布局、布线、静态时序分析和 bitstream 生成。完整输出写入 `build/td_console.log`；下载文件为 `build/td/student_music_top.bit`。

旧版工具在中文路径中可能失败。两个 PowerShell 脚本会临时将当前仓库映射到空闲盘符，结束时取消映射，文件始终保存在原仓库。仿真脚本也会恢复原来的 TEMP 和 TMP 环境变量。

## 引脚与时序约束

`constraints/player.adc` 使用任务书列出的 21 个实际端口，段码位序为 `{h,g,f,e,d,c,b,a}`。共阳数码管低电平点亮，位选高电平有效。约束使用 LVCMOS33；上板前仍应核对实际开发板供电和接线。任务书没有明确 RGB 引脚的颜色次序、有效电平和按键电平，RTL 目前按 RGB 低有效、按键低有效设置。

`constraints/player.sdc` 为系统时钟设置 20ns 周期。按键时序例外只从板外端口指向各自的第一级采样寄存器，复位例外只指向复位同步器的两个异步复位寄存器。每次读入约束都检查匹配数量，应为 1、1、1、2；数量不符会报错。同步器级间路径继续进行时序分析。

构建脚本关闭自动 IO 寄存器打包，将同步寄存器保留在逻辑单元中。这也消除了默认打包流程中首级按键寄存器的未驱动时钟提示。

## 本机实现结果

TD 6.2.168116 完成综合、布局布线和 bitstream 生成后的结果如下。

| 项目 | 结果 |
| --- | --- |
| LUT | 445 / 19600，2.27% |
| 寄存器 | 174 / 19600，0.89% |
| 逻辑单元 LE | 453 |
| IO | 21 / 188 |
| RAM / DSP / PLL | 0 / 0 / 0 |
| 约束时钟 | 50MHz |
| 建立时间最差余量 | 5.694ns |
| 保持时间最差余量 | 0.181ns |
| 建立和保持总负余量 | 均为 0 |
| 时序违例端点 | 0 |
| 工具估算最高频率 | 69.901MHz |
| STA 覆盖率 | 99.55% |

原始数据见 `build/td/implementation.area`、`implementation.status`、`implementation.timing` 和 `clocks.txt`。最高频率是该次布局布线结果的估计值。时序分析检查片内同步路径；蜂鸣器、LED 和数码管没有外部同步接收时钟，不能把这些结果当作实物验收。

构建保留一条 `HDL-5001` 提示，表示综合产生的匿名实例或网络尚未重命名。最终日志中没有未驱动时钟或时序违规提示。

## 工具资料

脚本语法核对自 TD 安装目录的官方资料：`doc/SWUG/SWUG105_TCL_Command_User_Guide.pdf` 的第 3 节非工程模式，`doc/SWUG/SWUG200_Timing_Constraints_User_Guide.pdf` 的寄存器查询和虚假路径章节，以及随软件附带的 LED 示例 ADC 和 SDC 文件。
