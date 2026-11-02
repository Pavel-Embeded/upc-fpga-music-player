"""按 RTL 乐谱生成参考试听，不代表开发板录音。"""
from pathlib import Path
import re
import struct
import wave

root = Path(__file__).resolve().parents[1]
source = (root / 'rtl/music_player.v').read_text(encoding='utf-8-sig')
patterns = [r'default: begin\s*case \(index\)(.*?)endcase',
            r"2'd1: begin\s*case \(index\)(.*?)endcase",
            r"2'd2: begin\s*case \(index\)(.*?)endcase"]
frequencies = [0,262,294,330,349,392,440,494,523,587,659,698,784,880,988,1047]
sample_rate = 22000
preview = root / 'preview'
preview.mkdir(exist_ok=True)
for student, pattern in zip(['0323','0302','0308'], patterns):
    body = re.search(pattern, source, re.S).group(1)
    notes = {int(i): int(n) for i,n in re.findall(r'(\d+):melody=(\d+)', body)}
    if set(notes) != set(range(40)):
        raise ValueError('The score must contain exactly 40 slots')
    frames = bytearray()
    for slot in range(40):
        note = notes[slot]
        frequency = frequencies[note]
        half_period = (50000000 + frequency) // (2 * frequency) if note else 1
        actual = 50000000 / (2 * half_period) if note else 0
        for sample in range(sample_rate // 4):
            value = 0
            if note and sample < sample_rate * 23 // 100:
                value = 2200 if int(2 * actual * sample / sample_rate) % 2 == 0 else -2200
            frames.extend(struct.pack('<h', value))
    with wave.open(str(preview / (student + '.wav')), 'wb') as output:
        output.setnchannels(1)
        output.setsampwidth(2)
        output.setframerate(sample_rate)
        output.writeframes(frames)
    print(student + '.wav: 10.000 s')
