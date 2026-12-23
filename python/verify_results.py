"""Run from project root with iverilog and vvp on PATH."""
import json
from pathlib import Path
import subprocess
import numpy as np
from reference_model import infer


def simulate():
    for folder in ('waveforms', 'results', 'build'):
        Path(folder).mkdir(exist_ok=True)
    counts = {}
    sources = sorted(str(path) for path in Path('rtl').glob('*.v'))
    for name in ('mac', 'relu', 'neuron', 'dense_layer', 'neural_network'):
        top = name + '_tb'
        binary = f'build/{top}.vvp'
        subprocess.run(['iverilog', '-g2012', '-Wall', '-s', top, '-o', binary,
                        *sources, f'testbench/{top}.v'], check=True)
        result = subprocess.run(['vvp', binary], stdout=subprocess.PIPE, text=True)
        print(result.stdout)
        result.check_returncode()
        line = next(s for s in result.stdout.splitlines() if s.startswith('PASS ' + name + ' '))
        counts[name] = int(line.split()[2])
        if Path(f'waveforms/{name}.vcd').stat().st_size == 0:
            raise ValueError('Empty trace')
    return counts


def compare(counts):
    data = np.load('models/data.npz')
    _, _, logits, classes = infer(np.load('weights/integer.npz'))
    rtl = np.loadtxt('results/rtl.csv', delimiter=',', dtype=int)
    np.testing.assert_array_equal(rtl[:, :4], np.column_stack((np.arange(len(classes)), logits, classes)))
    np.testing.assert_array_equal(rtl[:, 4], np.full(len(classes), 35))
    y = data['labels']
    floating = data['float_logits'].argmax(1)
    metrics = dict(train_correct=int(data['train_correct']), train_size=len(data['train']),
                   test_size=len(y), float_correct=int(sum(floating == y)),
                   integer_correct=int(sum(classes[:len(y)] == y)),
                   rtl_correct=int(sum(rtl[:len(y), 3] == y)),
                   changed_predictions=int(sum(floating != classes[:len(y)])),
                   errors=data['rows'][rtl[:len(y), 3] != y].tolist(),
                   passed=counts, failed=0, mismatches=0, cycles=int(rtl[0, 4]))
    report = json.dumps(metrics, indent=2)
    print(report)
    Path('results/summary.json').write_text(report + '\n')


if __name__ == '__main__':
    compare(simulate())
