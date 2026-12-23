"""A scale is a multiplier. Increasing it gives finer resolution."""
import json
from pathlib import Path
import numpy as np


def scale(values):
    peak = np.max(np.abs(values))
    return 1 if peak == 0 else 2.0 ** int(np.floor(np.log2(127 / float(peak))))


def quantize(values, multiplier, bias=False):
    scaled = np.asarray(values, dtype=np.float64) * multiplier
    rounded = np.sign(scaled) * np.floor(np.abs(scaled) + 0.5)
    if not np.isfinite(rounded).all():
        raise ValueError('Nonfinite parameter')
    if bias:
        if np.max(np.abs(rounded)) + 4 * 128**2 >= 2**31:
            raise OverflowError('Insufficient accumulator headroom')
        return rounded.astype(np.int64)
    return rounded.clip(-128, 127).astype(np.int64)


def write_mem(name, values, bits):
    # One packed vector per line. First feature goes in the low byte.
    lines = []
    for row in np.atleast_2d(values):
        words = [format(int(v) & ((1 << bits)-1), f'0{bits//4}x') for v in row.flat]
        lines.append(''.join(reversed(words)))
    Path(f'weights/{name}.mem').write_text('\n'.join(lines) + '\n')


def export():
    d = np.load('models/data.npz')
    hidden = np.maximum(0, d['train'] @ d['w1'].T + d['b1'])
    sx, sw1, sh, sw2 = map(scale, (d['train'], d['w1'], hidden, d['w2']))
    shift = int(np.log2(sx * sw1 / sh))
    if not 0 <= shift <= 30:
        raise ValueError('Unsupported activation shift')
    scales = dict(x=sx, w1=sw1, hidden=sh, w2=sw2, shift=shift)
    Path('weights/scales.json').write_text(json.dumps(scales, indent=2))
    print(scales)
    params = {}
    for key, factor in dict(w1=sw1, b1=sx*sw1, w2=sw2, b2=sh*sw2).items():
        bias = key.startswith('b')
        params[key] = quantize(d[key], factor, bias)
        write_mem(key, params[key].ravel(), 32 if bias else 8)
    write_mem('shift', [shift], 8)
    edges = [[0]*4, [-128]*4, [127]*4, [-128,127,-128,127]]
    inputs = np.vstack((quantize(d['test'], sx), edges))
    write_mem('inputs', inputs, 8)
    np.savez('weights/integer.npz', **params, inputs=inputs, shift=shift)


if __name__ == '__main__':
    export()
