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

默认工具路径为 `D:\Anlogic\TD_6.2.1_Engineer_6.2.168.116\bin\td_commands_prompt.exe`，其他位置可通过 `-TdExecutable` 指定。脚本依次运行 HDL 读取、RTL 综合、门级映射、布局、布线、静态时序分析和 bitstream 生成。`bitgen -gen_mask` 同时生成回读所需 `.bmk`。完整输出写入 `build/td_console.log`；正式 `.bit` 与配套 `.bmk` 位于 `release/`。

旧版工具在中文路径中可能失败。两个 PowerShell 脚本会临时将当前仓库映射到空闲盘符，结束时取消映射，文件始终保存在原仓库。仿真脚本也会恢复原来的 TEMP 和 TMP 环境变量。

## 引脚与时序约束

`constraints/player.adc` 使用任务书列出的 21 个实际端口，段码位序为 `{h,g,f,e,d,c,b,a}`。共阳段选低有效。扫描器内部 `digit_select` 高有效，顶层默认 `DIGIT_ACTIVE_LOW=1` 将其反相为物理位选，用户已确认改后数字显示正常；参数为 0 时兼容任务书规定的高有效位选。约束使用 LVCMOS33，RGB、按键和复位按低有效设置。

RGB 模块默认颜色掩码为 001、010、100；正式顶层覆盖第三组为 `STUDENT2_COLOR=3'b011`，尝试使用 P12、N12 混色。M12 的原第三路未恢复，混色的实物效果尚待确认。要求三个原色独立使用时仍需排除硬件故障。

`constraints/player.sdc` 为系统时钟设置 20ns 周期。按键时序例外只从板外端口指向各自的第一级采样寄存器，复位例外只指向复位同步器的两个异步复位寄存器。每次读入约束都检查匹配数量，应为 1、1、1、2；数量不符会报错。同步器级间路径继续进行时序分析。

构建脚本关闭自动 IO 寄存器打包，将同步寄存器保留在逻辑单元中。这也消除了默认打包流程中首级按键寄存器的未驱动时钟提示。

## 本机实现结果

TD 6.2.168116 完成综合、布局布线和 bitstream 生成后的结果如下。

| 项目 | 结果 |
| --- | --- |
| LUT | 447 / 19600，2.28% |
| 寄存器 | 174 / 19600，0.89% |
| 逻辑单元 LE | 455 |
| IO | 21 / 188 |
| RAM / DSP / PLL | 0 / 0 / 0 |
| 约束时钟 | 50MHz |
| 建立时间最差余量 | 7.216ns |
| 保持时间最差余量 | 0.202ns |
| 建立和保持总负余量 | 均为 0 |
| 时序违例端点 | 0 |
| 工具估算最高频率 | 78.223MHz |
| STA 覆盖率 | 99.55% |

原始数据见 `build/td/implementation.area`、`implementation.status`、`implementation.timing` 和 `clocks.txt`。最高频率是该次布局布线结果的估计值。时序分析检查片内同步路径；蜂鸣器、LED 和数码管没有外部同步接收时钟，不能把这些结果当作实物验收。

构建保留一条 `HDL-5001` 提示，表示综合产生的匿名实例或网络尚未重命名。最终日志中没有未驱动时钟或时序违规提示。

上述结果对应正式混色版本。独立调试副本的资源与时序不作为正式工程结果。

## 下载与回读状态

工具已识别 EG4X20，最终混色版 SRAM 下载进度到达 100%。首次回读曾缺少 mask，现已补齐同版 `.bmk`；本次完整回读随后因 USB 读错中断，下载器转为 `Unknown cable`。管理员设备重启返回 3010，表示需重启电脑，尚未执行整机重启。

此前低位选版本的官方 SVF 校验通过 IDCODE 和 DONE 位检查，这项证据只属于该旧版本。最终混色版完整回读及 DONE 状态尚未确认。恢复下载器后需重新下载正式文件并核验。数字显示正常及 M12 不亮的结论来自用户观察；声音和 10 s 时长没有可靠实板测量。

恢复下载器后，可在仓库根目录使用以下命令：

```powershell
.\tools\program_board.ps1 -CheckOnly
.\tools\program_board.ps1 -Operation Program
.\tools\program_board.ps1 -Operation Verify
.\tools\program_board.ps1 -Operation Status
```

`CheckOnly` 检查文件与工具路径；`Program` 下载并检查官方状态；`Verify` 完整回读后检查状态；`Status` 只检查器件与官方 IDCODE/DONE。脚本记录操作日志并设置超时，`-BwExecutable` 可指定 BitWizard 路径。新增封装目前只完成文件及语法检查，USB 故障后尚未实际跑通整套流程。

## 工具资料

脚本语法核对自 TD 安装目录的官方资料：`doc/SWUG/SWUG105_TCL_Command_User_Guide.pdf` 的第 3 节非工程模式，`doc/SWUG/SWUG200_Timing_Constraints_User_Guide.pdf` 的寄存器查询和虚假路径章节，以及随软件附带的 LED 示例 ADC 和 SDC 文件。
