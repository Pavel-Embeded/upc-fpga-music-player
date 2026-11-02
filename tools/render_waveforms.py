from pathlib import Path
from collections import defaultdict
from PIL import Image, ImageDraw, ImageFont
import bisect, json

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'docs/assets'
FONT='C:/Windows/Fonts/msyh.ttc'
def ft(n):return ImageFont.truetype(FONT,n)

def vcd(path):
    paths={};widths={};data=defaultdict(list);stack=[];now=0;header=True
    for line in path.open(encoding='utf-8-sig'):
        line=line.strip()
        if header:
            a=line.split()
            if line.startswith('$scope'):stack.append(a[2])
            elif line.startswith('$upscope'):stack.pop()
            elif line.startswith('$var'):
                paths['.'.join(stack+[a[4]])]=a[3];widths[a[3]]=int(a[2])
            elif line.startswith('$enddefinitions'):header=False
        elif line.startswith('#'):now=int(line[1:])
        elif line and line[0] in 'bBrR':
            a=line[1:].split()
            if len(a)==2:data[a[1]].append((now,a[0].lower()))
        elif line and line[0] in '01xXzZ':data[line[1:]].append((now,line[0].lower()))
    for code,events in data.items():
        clean=[]
        for t,val in events:
            if clean and t==clean[-1][0]:clean[-1]=(t,val)
            elif not clean or val!=clean[-1][1]:clean.append((t,val))
        data[code]=clean
    return paths,widths,data

def plot(bench,name,title,desc,lanes,start,end,ticks,xformat):
    paths,widths,data=vcd(ROOT/'build/sim'/bench/'waveform.vcd')
    im=Image.new('RGB',(1680,225+len(lanes)*90),'white');d=ImageDraw.Draw(im)
    d.text((55,22),title,font=ft(31),fill='#111111')
    d.text((55,75),desc,font=ft(21),fill='#555555')
    x0,x1=235,1620
    def x(t):return x0+(t-start)/(end-start)*(x1-x0)
    for t in ticks:
        d.line((x(t),135,x(t),160+len(lanes)*90),fill='#e2e5e9',width=1)
        d.text((x(t)-12,165+len(lanes)*90),xformat(t),font=ft(17),fill='#444444')
    for row,(label,suffix,fmt) in enumerate(lanes):
        matches=[p for p in paths if p.endswith(suffix)]
        if len(matches)!=1:raise ValueError((suffix,matches,list(paths)))
        code=paths[matches[0]];events=data[code]
        y=150+row*90
        d.text((55,y+12),label,font=ft(23),fill='#111111')
        # Obtain actual held value at the left edge, then only events in this window.
        value='x';selected=[]
        for t,val in events:
            if t<=start:value=val
            elif t<end:selected.append((t,val))
            else:break
        seq=[(start,value)]+selected+[(end,None)]
        color='#385b7d'
        for j in range(len(seq)-1):
            t,val=seq[j];tn=seq[j+1][0];xa,xb=x(t),x(tn)
            if fmt=='bit':
                yy=y+7 if val=='1' else y+43
                d.line((xa,yy,xb,yy),fill=color,width=3)
                if j>0:d.line((xa,y+7,xa,y+43),fill=color,width=2)
            else:
                d.line((xa,y+6,xb,y+6),fill=color,width=2)
                d.line((xa,y+44,xb,y+44),fill=color,width=2)
                d.line((xa,y+6,xa,y+44),fill=color,width=1)
                if 'x' in val or 'z' in val:text=val
                else:
                    num=int(val,2)
                    text=(f'{num:04X}' if fmt=='bcd' else f'{num:02X}' if fmt=='hex' else str(num))
                tw=d.textbbox((0,0),text,font=ft(18))[2]
                if xb-xa>tw+6:d.text(((xa+xb-tw)/2,y+11),text,font=ft(18),fill=color)
    d.text((55,im.height-37),f'原始数据：build/sim/{bench}/waveform.vcd',font=ft(18),fill='#666666')
    im.save(OUT/name)

def main():
    p=ROOT/'build/sim'
    if (p/'tb_music_player/waveform.vcd').exists():
        start=35000;end=start+804000000
        plot('tb_music_player','wave_music.png','完整循环与槽内断音','CLK_HZ = 8000；横轴按每时钟 1/8000 s 折算，40 槽对应 10 s。',[
            ('step_index','.step_index','dec'),('note','.note','dec'),('gate','.gate','bit'),('loop_pulse','.loop_pulse','bit')],start,end,[start+i*80000000 for i in range(11)],lambda t:str(round((t-start)/80000000)))
        edge=start+800000000
        plot('tb_music_player','wave_loop.png','第 39 槽结束后的循环边界','CLK_HZ = 8000；横轴以回绕时刻为零点，单位为时钟周期。loop_pulse 仅持续一拍。',[
            ('step_index','.step_index','dec'),('note','.note','dec'),('gate','.gate','bit'),('loop_pulse','.loop_pulse','bit')],edge-50000,edge+100000,[edge+i*10000 for i in range(-5,11)],lambda t:str(round((t-edge)/10000)))
    if (p/'tb_student_music_top/waveform.vcd').exists():
        paths,widths,data=vcd(p/'tb_student_music_top/waveform.vcd')
        track=[k for k in paths if k.endswith('.dut.track')][0]
        change=next(t for t,val in data[paths[track]] if val=='1')
        start=change-1300000;end=change+800000
        plot('tb_student_music_top','wave_switch.png','消抖后同步切换学号与旋律','横轴为仿真时钟周期。低电平持续 80 个周期后产生一次事件，随后选择 0302。',[
            ('key_n','.key_n','hex'),('restart','.dut.restart','bit'),('track','.dut.track','dec'),('digits','.dut.digits','bcd'),('note','.dut.note','dec'),('step_index','.dut.step_index','dec')],start,end,[start+i*300000 for i in range(8)],lambda t:str(round((t-change)/10000)))
        plot('tb_student_music_top','wave_scan.png','四位扫描和切位消隐','CLK_HZ = 8000 的加速测试；每槽取最小 3 周期，仅用于检查位序与两拍消隐。',[
            ('digit_en','.digit_en','hex'),('seg_n','.seg_n','hex')],100000,460000,[100000+i*60000 for i in range(7)],lambda t:str(round((t-100000)/10000)))
    if (p/'tb_tone_generator/waveform.vcd').exists():
        plot('tb_tone_generator','wave_tone.png','50 MHz 参数下的 C4 方波','目标频率 262 Hz；半周期 95420 个时钟，实际频率约 261.9996 Hz。横轴单位 ms。',[
            ('note','.note','dec'),('gate','.gate','bit'),('beep','.beep','bit')],0,10000000000,[i*2000000000 for i in range(6)],lambda t:str(t//1000000000))
    if (p/'tb_peripherals/waveform.vcd').exists():
        plot('tb_peripherals','wave_rgb.png','音高与 RGB 占空比','note = 1 和 15 各保持 256 拍，亮灯采样分别为 40 拍和 152 拍。rgb_high 为高有效观察端。',[
            ('note','.note','dec'),('gate','.gate','bit'),('rgb_high','.rgb_high','hex'),('rgb_low','.rgb_low','hex')],8110000,13230000,[8110000+i*640000 for i in range(9)],lambda t:str(round((t-8110000)/10000)))
        plot('tb_peripherals','wave_reset.png','复位异步生效与两级同步释放','20 ns 释放复位；25 ns 第一拍仍保持复位，35 ns 第二拍释放；38 ns 再次拉低立即生效。',[
            ('async_rst_n','.async_rst_n','bit'),('synced_rst_n','.synced_rst_n','bit')],0,50000,[i*5000 for i in range(11)],lambda t:str(t//1000))
    print('plots rendered from recorded VCD events')

if __name__=='__main__':main()
