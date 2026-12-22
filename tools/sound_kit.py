"""Small building blocks for sounds made from nothing but maths. Used by build_more_audio.py."""
import numpy as np
from scipy.signal import butter, sosfilt, lfilter
from scipy.io import wavfile
SR = 32000
rng = np.random.default_rng(21)
def t(sec): return np.arange(int(SR * sec)) / SR
def noise(sec): return rng.uniform(-1, 1, int(SR * sec))
def env(n, attack, decay, curve=4.0):
    a = max(1, int(attack * SR)); e = np.ones(n); e[:a] = np.linspace(0, 1, a)
    x = np.arange(n - a) / SR; e[a:] = np.exp(-x * curve / decay); return e
def bp(x, lo, hi, order=2): return sosfilt(butter(order, [lo, min(hi, SR / 2 - 200)], "band", fs=SR, output="sos"), x)
def lp(x, f, order=2): return sosfilt(butter(order, min(f, SR / 2 - 200), "low", fs=SR, output="sos"), x)
def hp(x, f, order=2): return sosfilt(butter(order, f, "high", fs=SR, output="sos"), x)
def midi(m): return 440 * 2 ** ((m - 69) / 12)
def sweep(f0, f1, sec, curve=1.0):
    x = np.linspace(0, 1, int(SR * sec)) ** curve
    return np.sin(2 * np.pi * np.cumsum(f0 + (f1 - f0) * x) / SR)
def mix(*parts):
    n = max(len(p) + int(o * SR) for p, o in parts); out = np.zeros(n)
    for p, o in parts:
        i = int(o * SR); out[i:i + len(p)] += p
    return out
def ping(f, sec, partials=((1, 1), (2.76, .5), (5.4, .25), (8.9, .12)), decay=1.0):
    x = t(sec); return sum(a * np.sin(2 * np.pi * f * k * x) * np.exp(-x * (3 + k * 1.5) / decay) for k, a in partials)
def pluck(f, sec, damp=.496, bright=3000):
    n = int(SR * sec); p = max(2, int(SR / f)); exc = np.zeros(n); exc[:p] = lp(rng.uniform(-1, 1, p), bright)
    return lfilter([1], np.concatenate(([1], np.zeros(p - 1), [-damp, -damp])), exc) * env(n, .002, sec, 2)
def room(x, sec=1.4, wet=.25, bright=4200):
    n = int(SR * sec); ir = lp(rng.normal(0, 1, n), bright) * np.exp(-np.arange(n) / SR * 5 / sec); ir /= np.sqrt(np.sum(ir ** 2))
    m = len(x) + n; y = np.fft.irfft(np.fft.rfft(x, m) * np.fft.rfft(ir, m), m); out = np.zeros(m); out[:len(x)] = x; return out + wet * y
def save(folder, name, x, peak=0.8, loop=False):
    x = x - np.mean(x); x = np.tanh(x / (np.max(np.abs(x)) + 1e-9) * 1.4); x = x / np.max(np.abs(x)) * peak
    if not loop:
        f = min(len(x), int(0.012 * SR)); x[-f:] *= np.linspace(1, 0, f); x[:32] *= np.linspace(0, 1, 32)
    wavfile.write(f"{folder}/{name}.wav", SR, (x * 32767).astype(np.int16))


class Song:
    """A loop. put(sound, beat) places something, finish() wraps the ends together."""
    def __init__(self, bpm, bars, per_bar=4):
        self.b = 60 / bpm; self.n = int(SR * self.b * per_bar * bars); self.x = np.zeros(self.n + SR * 4)
    def put(self, s, beat, g=1.0, loose=0.0):
        i = max(0, int((beat * self.b + (rng.normal(0, loose) if loose else 0)) * SR)); s = s[:len(self.x) - i]; self.x[i:i + len(s)] += s * g
    def finish(self, sec=1.2, wet=.15, bright=4500):
        def wrap(v):
            y = v[:self.n].copy(); rest = v[self.n:]
            while len(rest): k = min(len(rest), self.n); y[:k] += rest[:k]; rest = rest[k:]
            return y
        return wrap(room(wrap(self.x), sec, wet, bright))
