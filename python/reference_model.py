"""Use int64 for exact sums after the exporter proves 32-bit bounds."""
import numpy as np
from quantize_weights import quantize, write_mem


def infer(p):
    sums = p['inputs'] @ p['w1'].T + p['b1']
    divisor = 1 << int(p['shift'])
    hidden = ((np.maximum(sums, 0) + divisor//2) // divisor).clip(0, 127)
    logits = hidden @ p['w2'].T + p['b2']
    return sums, hidden, logits, logits.argmax(axis=1)


if __name__ == '__main__':
    assert quantize([-200, -1.5, -.5, .5, 1.5, 200], 1).tolist() == [-128,-2,-1,1,2,127]
    p = np.load('weights/integer.npz')
    sums, hidden, logits, classes = infer(p)
    write_mem('sums', sums, 32)
    write_mem('hidden', hidden, 8)
    write_mem('logits', logits, 32)
    write_mem('classes', classes[:, None], 8)
    d = np.load('models/data.npz')
    print('Integer correct', sum(classes[:20] == d['labels']))
    for key in p.files:
        print(key, p[key][0] if key == 'inputs' else p[key])
    print(d['rows'][0], d['raw'][0], d['test'][0], sums[0], hidden[0], logits[0], classes[0])
