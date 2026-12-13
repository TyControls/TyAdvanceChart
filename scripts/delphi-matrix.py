"""Build packages, examples and control tests with each installed Windows Delphi."""
import argparse
import os
from pathlib import Path
import runpy
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
PACKAGES = runpy.run_path(str(ROOT / 'scripts/delphi-packages.py'))
VERSIONS = PACKAGES['VERSIONS']


def candidates(bds):
    if os.environ.get('BDS'):
        yield Path(os.environ['BDS']) / 'bin'
    if os.name == 'nt':
        import winreg
        for hive in (winreg.HKEY_LOCAL_MACHINE, winreg.HKEY_CURRENT_USER):
            key = 'SOFTWARE\\Embarcadero\\BDS\\' + bds
            try:
                with winreg.OpenKey(hive, key, 0, winreg.KEY_READ | winreg.KEY_WOW64_32KEY) as h:
                    yield Path(winreg.QueryValueEx(h, 'RootDir')[0]) / 'bin'
            except OSError:
                pass
    for envvar in ('ProgramFiles(x86)', 'ProgramFiles'):
        if os.environ.get(envvar):
            yield Path(os.environ[envvar]) / 'Embarcadero/Studio' / bds / 'bin'


def installations(bins):
    found = {}
    if bins:
        for path in bins:
            bindir = path.resolve()
            version = PACKAGES['version_of'](bindir)
            if version in found and found[version] != bindir:
                raise SystemExit(f'Multiple bin directories for Delphi {version}')
            found[version] = bindir
    else:
        for version, (bds, _, suffix) in VERSIONS.items():
            for path in candidates(bds):
                if (path / f'rtl{suffix}.bpl').is_file() and (path / 'rsvars.bat').is_file():
                    found[version] = path.resolve()
                    break
    return found


def check_version(args, version, bindir, graph):
    for tool in ('dcc32.exe', 'dcc64.exe'):
        if not (bindir / tool).is_file():
            raise SystemExit(f'Missing {bindir / tool}')
    env = PACKAGES['build_environment'](bindir)
    PACKAGES['build_packages'](bindir, graph, ROOT, env)
    for platform in PACKAGES['PLATFORMS']:
        out = ROOT / 'delphi/lib' / version / 'examples' / platform / 'Release'
        for framework in ('Vcl', 'FMX'):
            for name in ('FirstChart', 'Gallery'):
                project = ROOT / 'examples/delphi' / framework.lower() / (name + framework + '.dproj')
                PACKAGES['msbuild'](env, project, platform)
                exe = out / (project.stem + '.exe')
                if not exe.is_file():
                    raise SystemExit(f'Missing {exe}')
                print(f'Delphi {version} {platform}: {exe.name}', flush=True)
    command = [sys.executable, '-B', str(ROOT / 'scripts/delphi-controls.py'),
               '--bin', str(bindir), '--jobs', str(args.jobs)]
    if args.pcp:
        command.extend(['--pcp', str(args.pcp.resolve())])
    if args.all_examples:
        command.append('--all-examples')
    subprocess.run(command, check=True, env=env, cwd=ROOT)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--bin', type=Path, action='append', help='limit to these bin directories, repeatable')
    parser.add_argument('--list', action='store_true', help='only report compiler locations')
    parser.add_argument('--require-all', action='store_true', help='fail if any targeted version is missing')
    parser.add_argument('--jobs', type=int, choices=range(1, 5), default=1, help='parallel control test jobs')
    parser.add_argument('--all-examples', action='store_true', help='render every converted gallery entry')
    parser.add_argument('--pcp', type=Path, help='compare with a Lazarus profile with built dependencies')
    args = parser.parse_args()
    found = installations(args.bin)
    # An explicit --bin filters this run. It says nothing about other installations.
    selected = found if args.bin and not args.require_all else VERSIONS
    for version in selected:
        print(f'Delphi {version}: {found.get(version, "MISSING")}', flush=True)
    missing = args.require_all and len(found) < len(VERSIONS)
    if args.list:
        return int(missing)
    if not found:
        raise SystemExit('No matching Delphi compiler found. Supply --bin.')
    subprocess.run([sys.executable, '-B', str(ROOT / 'scripts/test_delphi_compat.py')], check=True)
    subprocess.run([sys.executable, '-B', str(ROOT / 'scripts/delphi-frameworks.py'), '--check'], check=True)
    graph = PACKAGES['generate'](check=True)
    failed = []
    for version, bindir in found.items():
        try:
            check_version(args, version, bindir, graph)
        except (SystemExit, OSError, subprocess.SubprocessError) as error:
            print(f'Delphi {version}: FAILED - {error}', flush=True)
            failed.append(version)
        else:
            print(f'Delphi {version}: PASS', flush=True)
    return int(bool(failed) or missing)


if __name__ == '__main__':
    sys.exit(main())
