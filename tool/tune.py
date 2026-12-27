"""An original tune for the tape: soft electric piano over a bass, 90 bpm, 21.3 s, loops. 22050 Hz mono.
python3 tool/tune.py            the tune in the app
python3 tool/tune.py bed.wav    without the melody, for the reels"""
import sys, wave, array, random
from math import *
R = 22050; B = 60/90; N = round(32*B*R); buf = [0.0]*N
def note(beat, midi, length, vol, kind):
    f = 440*2**((midi-69)/12); s = round(beat*B*R); n = round((length*B+.9)*R); hold = length*B
    for i in range(n):
        t = i/R; env = min(1, t/.004)*exp(-t*(1.5 if kind == "k" else 2.4))*(1 if t < hold else exp(-(t-hold)*7)); w = 2*pi*f*t
        x = sin(w+1.3*exp(-t*5)*sin(w)+.18*exp(-t*14)*sin(14*w)) if kind == "k" else sin(w)+.25*sin(2*w)
        buf[(s+i) % N] += vol*env*x
random.seed(4)
chords = [(53, 57, 60, 64), (52, 55, 59, 62), (50, 53, 57, 60), (48, 52, 55, 59)]*2
tune = [[(0, 76), (1, 72), (1.5, 74), (2.5, 69)], [(0, 71), (1, 67), (2, 74)], [(0, 72), (.5, 74), (1.5, 77), (2.5, 76)], [(0, 74), (1.5, 72), (2.5, 67)],
        [(0, 76), (1, 79), (1.5, 81), (2.5, 77)], [(0, 79), (1, 74), (2, 71)], [(0, 72), (1, 69), (1.5, 72), (2.5, 74)], [(0, 72), (2, 67)]]
for b, c in enumerate(chords):
    for off in (0, 1.5, 2.5):
        for j, m in enumerate(c): note(b*4+off+j*.012, m, .9, .085, "k")
    note(b*4, c[0]-12, 1.4, .26, "b"); note(b*4+2.5, c[0]-12, 1.0, .2, "b")
    for off, m in tune[b] if len(sys.argv) < 2 else []: note(b*4+off, m, .9, .24, "k")
    for q in range(8):
        s = round((b*4+q*.5)*B*R)
        for i in range(round(.03*R)): buf[(s+i) % N] += random.uniform(-1, 1)*(.028 if q % 2 else .014)*exp(-i/R*150)
peak = max(map(abs, buf)); out = array.array("h", [round(tanh(1.25*x/peak)/tanh(1.25)*.8*32767) for x in buf])
with wave.open(sys.argv[1] if len(sys.argv) > 1 else "sounds/tune.wav", "wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes(out.tobytes())
print(N, N/R)
