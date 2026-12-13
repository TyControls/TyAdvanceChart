"""Build and exercise both chart controls. Use --pcp for a live Lazarus comparison."""

import argparse
from concurrent.futures import ThreadPoolExecutor
import json
from pathlib import Path
import re
import runpy
import shutil
import subprocess
import tempfile
import time


ROOT = Path(__file__).resolve().parents[1]
DELPHI = ROOT / 'delphi'
GALLERY = ROOT / 'examples/assets/gallery'
PROBE = runpy.run_path(str(ROOT / 'scripts/delphi-probe.py'))
SCENES = ('line-simple', 'bar-simple', 'area-basic', 'scatter-simple', 'pie-simple',
          'gauge-simple', 'candlestick-simple', 'sankey-simple', 'treemap-simple', 'bar-stack')
MODES = ('light', 'dark')


class ControlBuildDirectory(tempfile.TemporaryDirectory):
    def cleanup(self):
        # A Windows executable can remain locked briefly after the last test exits.
        for delay in (0.1, 0.3, 1, 2):
            try:
                return super().cleanup()
            except PermissionError:
                time.sleep(delay)
        super().cleanup()


def run(command, cwd):
    result = subprocess.run(command, cwd=cwd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                            timeout=300)
    output = result.stdout.decode('mbcs', 'replace')
    if result.returncode:
        lines = output.splitlines()
        errors = [line for line in lines if re.search(r'\b(error|fatal)\b', line, re.I)]
        raise SystemExit(f'{command[0]} exited {result.returncode}\n' +
                         '\n'.join(errors or lines[-25:]))
    return output


def compile_unit(bindir, arch, framework, out, source):
    paths = [out, ROOT / 'examples/assets/handlers', ROOT / 'examples/delphi/shared',
             *(DELPHI / folder for folder in (framework, 'shared', 'core-delphi',
             'core/units', 'fcl', 'painter', 'chart', 'image32')), ROOT / 'source']
    if arch in ('32', '64'):
        paths.append(bindir.parent / 'lib' / ('Win' + arch) / 'release')
    search = ';'.join(map(str, paths))
    command = [bindir / f'dcc{arch}.exe', '-Q', '-NSSystem;Winapi;System.Win', '--codepage:65001',
               '-U' + search, '-I' + search, '-NU' + str(out), '-E' + str(out)]
    if framework == 'fmx':
        command.append('-DTY_FMX')
    run([*command, source.name], source.parent)
    return out / (source.stem + '.exe')


def render_gallery(exe, out, tokens):
    (out / 'tokens.txt').write_text('\n'.join(tokens) + '\n', encoding='utf-8')
    lines = run([exe, GALLERY, out, *SCENES], out).splitlines()
    values = [line for line in lines if line.startswith('token ')]
    if len(values) != len(tokens) * len(MODES) or 'GALLERY OK' not in lines:
        raise SystemExit(f'{out.name}: incomplete chart or token output')
    times = [line.split()[-1] for line in lines if line.startswith('time ')]
    print(f'{out.name}: three light renders per scene (ms): ' + ' '.join(times), flush=True)
    return values


def build_lazarus(args, out, tokens):
    project = DELPHI / 'tests/framework/tyadvchart_gallery.lpi'
    out.mkdir()
    shutil.copyfile(project.with_suffix('.dpr'), out / project.with_suffix('.dpr').name)
    xml = project.read_text(encoding='utf-8').replace('../../../source', (ROOT / 'source').as_posix())
    (out / project.name).write_text(xml, encoding='utf-8')
    run([args.lazbuild.resolve(), '--pcp=' + str(args.pcp.resolve()), '--skip-dependencies',
         project.name], out)
    return render_gallery(out / 'tyadvchart_gallery.exe', out, tokens)


def compare(reference, out):
    for name in SCENES:
        for mode in MODES:
            file = f'{name}-{mode}.bgra'
            w, h, a = PROBE['read_rgba'](reference / file)
            w2, h2, b = PROBE['read_rgba'](out / file)
            if (w, h) != (w2, h2) or (w, h) != (640, 400):
                raise SystemExit(f'{out.name}/{file}: unexpected sizes {w}x{h}, {w2}x{h2}')
            # The metric takes the maximum difference across all channels.
            # It gives the same result for the BGRA channel order in these files.
            mad, isolated, _ = PROBE['paint_metric'](w, h, a, b)
            if not PROBE['paint_passes'](mad, isolated):
                raise SystemExit(f'{out.name}/{file}: MAD {mad:.4f}, isolated {isolated:.4f}%')


def check_all_examples(exe, out):
    """Render each converted entry through the browser. Isolate large datasets."""
    index = json.loads((GALLERY / 'index.json').read_text(encoding='utf-8'))
    regular, large = [], []
    for entry in index['entries']:
        if entry['ok']:
            group = large if entry.get('generated') or entry.get('file', '').endswith('.gz') else regular
            group.append(entry['id'])
    batches = [regular[i:i+15] for i in range(0, len(regular), 15)] + [[name] for name in large]
    count = 0
    for names in batches:
        lines = run([exe, GALLERY, '--entries', *names], out).splitlines()
        if [line[9:] for line in lines if line.startswith('rendered ')] != names:
            raise SystemExit(f'{out.name}: incomplete gallery run for {names}')
        count += len(names)
    if count != index['converted']:
        raise SystemExit(f'{out.name}: unexpected converted count {count}')
    print(f'{out.name}: {count} gallery entries rendered', flush=True)


def check_host(args, root, fw, bits, tokens, values):
    out = root / (fw + bits)
    out.mkdir()
    tests = [f'canvas/{fw}_canvas', 'dialogs/dialogs', f'framework/{fw}', f'framework/input_{fw}',
             f'framework/form_{fw}', 'framework/gallery_form']
    tests.append('canvas/fmx_text' if fw == 'fmx' else 'dialogs/optioneditor')
    if fw == 'vcl':
        tests.extend(['framework/vcl_hover', 'framework/gallery_index', 'framework/gallery_data'])
    for test in tests:
        folder, name = test.split('/')
        source = DELPHI / 'tests' / folder / f'tyadvchart_{name}.dpr'
        exe = compile_unit(args.bin, bits, fw, out, source)
        output = run([exe, GALLERY] if name.startswith('gallery_') else [exe], out)
        print(f'{out.name}/{name}: {output.strip().splitlines()[-1]}', flush=True)
        if args.all_examples and name == 'gallery_form':
            check_all_examples(exe, out)
    exe = compile_unit(args.bin, bits, fw, out, DELPHI / 'tests/framework/tyadvchart_gallery.dpr')
    actual = render_gallery(exe, out, tokens)
    if values is not None:
        if values != actual:
            for a, b in zip(values, actual):
                if a != b:
                    raise SystemExit(f'{out.name}: expected {a}, got {b}')
        compare(root / 'lazarus', out)
        print(f'{out.name}: {len(actual)} token values and {len(MODES)*len(SCENES)} charts match Lazarus',
              flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--bin', type=Path, default=PROBE['DEFAULT_BIN'], help='Delphi bin directory')
    parser.add_argument('--pcp', type=Path, help='Lazarus profile with TyControls and BGRA built')
    parser.add_argument('--lazbuild', type=Path, default=Path(r'C:\lazarus\lazbuild.exe'))
    parser.add_argument('--mac', action='store_true', help='also compile FMX units for both Mac targets')
    parser.add_argument('--all-examples', action='store_true',
                        help='also render every converted entry in all four Windows galleries')
    parser.add_argument('--jobs', type=int, choices=range(1, 5), default=1,
                        help='independent Windows framework/architecture builds in parallel')
    args = parser.parse_args()
    args.bin = args.bin.resolve()
    css = (ROOT / 'themes/advchart.tycss').read_text(encoding='utf-8')
    tokens = sorted(set(re.findall(r'--[a-z0-9-]+', css)))
    if not tokens:
        raise SystemExit('No token names in advchart.tycss')
    print('Scenes: ' + ' '.join(SCENES), flush=True)
    with ControlBuildDirectory(prefix='tychart-controls-') as tmp:
        root = Path(tmp)
        values = build_lazarus(args, root / 'lazarus', tokens) if args.pcp else None
        with ThreadPoolExecutor(max_workers=args.jobs) as pool:
            checks = [pool.submit(check_host, args, root, fw, bits, tokens, values)
                      for bits in ('64', '32') for fw in ('vcl', 'fmx')]
            for check in checks:
                check.result()
        if args.mac:
            for arch in ('osx64', 'osxarm64'):
                out = root / arch
                out.mkdir()
                compile_unit(args.bin, arch, 'fmx', out, DELPHI / 'fmx/FMX.tyControls.AdvanceChart.pas')
                print(f'FMX {arch} units compiled', flush=True)


if __name__ == '__main__':
    main()
