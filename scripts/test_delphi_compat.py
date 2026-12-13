'''Run from the checkout with python -B scripts/test_delphi_compat.py.'''
import io
import os
import re
import runpy
import tempfile
import unittest
from unittest.mock import patch
from pathlib import Path
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
DELPHI = ROOT / 'delphi'
VERSIONS = ('10.4', '11', '12', '13')
THEMES = ('tyControls.DefaultTheme.pas', 'tyControls.BuiltinThemeData.pas')
TOKENS = re.compile(r"//[^\n]*|\{[\s\S]*?\}|\(\*[\s\S]*?\*\)|'((?:[^'\n]|'')*)'")


def long_literals(text):
    # Count UTF-16 code units after decoding Pascal's doubled apostrophes.
    for match in TOKENS.finditer(text):
        if match[1] is not None:
            length = len(match[1].replace("''", "'").encode('utf-16-le')) // 2
            if length > 255:
                yield text.count('\n', 0, match.start()) + 1, length


def project(path):
    root = ET.parse(path).getroot()
    for node in root.iter():
        node.tag = node.tag.split('}')[-1]
    return root


class DelphiCompat(unittest.TestCase):
    def test_literal_boundary(self):
        text = "// '" + 'a' * 260 + "'\n'"+ "''" * 255 + "'\n'" + '😀' * 128 + "'"
        self.assertEqual(list(long_literals(text)), [(3, 256)])

    def test_pre_athens_literals(self):
        errors = []
        for folder in ('source', 'delphi', 'examples/assets/handlers', 'examples/delphi'):
            for path in (ROOT / folder).rglob('*'):
                if path.suffix.lower() not in {'.pas', '.inc', '.dpr', '.dpk'}:
                    continue
                if {'lib', 'lazarus', '__history', '__recovery', 'backup'} & set(path.parts):
                    continue
                if path.parent == DELPHI / 'core/units' and path.name in THEMES:
                    continue  # TyControls inputs. Delphi uses the generated units checked below.
                for line, length in long_literals(path.read_text(encoding='utf-8-sig')):
                    errors.append(f'{path.relative_to(ROOT)}:{line} ({length})')
        if errors:
            self.fail(f'{len(errors)} literals exceed 255 characters: {errors[:8]}')

    def test_theme_sources(self):
        for filename in THEMES:
            original = (DELPHI / 'core/units' / filename).read_text(encoding='utf-8')
            output = (DELPHI / 'core-delphi' / filename).read_text(encoding='utf-8')
            # Only a generator comment and explicit joins inside a literal may differ.
            self.assertEqual(output.split('\n', 1)[1].replace("' +\n      '", ''), original)

    def test_example_projects(self):
        folder = ROOT / 'examples/delphi'
        examples = sorted(folder.glob('*/*.dproj'))
        self.assertEqual(len(examples), 4)
        for path in examples:
            xml = project(path)
            self.assertEqual(xml.findtext('.//ProjectVersion'), '19.2')
            imports = [item.get('Project') for item in xml.findall('Import')]
            self.assertIn(r'..\shared\Examples.props', imports)
        props = project(folder / 'shared/Examples.props')
        versions = props.findall('.//TyDelphiVersion')
        self.assertEqual([node.text for node in versions], list(VERSIONS))
        for node, suffix in zip(versions, ('270', '280', '290', '370')):
            self.assertIn('rtl' + suffix + '.bpl', node.get('Condition'))
        self.assertIn(r'\$(TyDelphiVersion)\examples\$(Platform)\$(Config)', props.findtext('.//DCC_ExeOutput'))
        self.assertIn('$(SanitizedProjectName)', props.findtext('.//DCC_DcuOutput'))

    def test_cleanup_after_windows_executable_lock(self):
        controls = runpy.run_path(str(ROOT / 'scripts/delphi-controls.py'))
        with patch.object(tempfile.TemporaryDirectory, 'cleanup',
                          side_effect=[PermissionError('locked'), None]) as cleanup, patch('time.sleep'):
            directory = controls['ControlBuildDirectory']()
            directory.cleanup()
            self.assertEqual(cleanup.call_count, 2)
        directory.cleanup()

    def test_compiler_paths_follow_the_selected_installation(self):
        packages = runpy.run_path(str(ROOT / 'scripts/delphi-packages.py'))
        controls = runpy.run_path(str(ROOT / 'scripts/delphi-controls.py'))
        base = ROOT / 'custom install/21.0'
        bindir, out = base / 'bin', base / 'output'
        for bits in ('32', '64'):
            platform = 'Win' + bits
            lib = base / 'lib' / platform / 'release'
            with patch('subprocess.run') as run, tempfile.TemporaryDirectory() as folder:
                run.return_value.returncode = 0
                run.return_value.stdout = b''
                packages['check_streaming'](bindir, ['TyControlsCore'], platform,
                                            Path(folder), Path(folder) / 'Bpl', {'PATH': ''})
                controls['compile_unit'](bindir, bits, 'vcl', out, out / 'test.dpr')
            commands = [run.call_args_list[i].args[0] for i in (0, 2)]
            commands.append(controls['PROBE']['dcc_args'](bindir / f'dcc{bits}.exe', str(out), None))
            for command in commands:
                paths = next(arg[2:] for arg in command if str(arg).startswith('-U'))
                self.assertIn(lib, [Path(item) for item in paths.split(';')])

    def test_package_checks_use_private_bpl_directories(self):
        packages = runpy.run_path(str(ROOT / 'scripts/delphi-packages.py'))
        with tempfile.TemporaryDirectory(prefix='chart packages ') as directory:
            root = Path(directory)
            bindir = root / 'bin'
            bindir.mkdir()
            for name in ('rsvars.bat', 'rtl370.bpl'):
                (bindir / name).touch()
            common = root / 'delphi/lib/13'
            env = {'FRAMEWORKDIR': str(bindir), 'BDSCOMMONDIR': str(root / 'public'), 'PATH': ''}
            targets = {'Win32': common / 'Bpl', 'Win64': common / 'Bpl/Win64'}
            for target, bpls in targets.items():
                units = common / target / 'Release'
                bpls.mkdir(parents=True)
                units.mkdir(parents=True)
                (bpls / 'TyControlsCore.bpl').touch()
                (units / 'TyControlsCore.dcp').touch()
            with patch('subprocess.run') as run, patch('sys.stdout', new_callable=io.StringIO):
                run.return_value.returncode = 0
                run.return_value.stdout = b''
                packages['build_packages'](bindir, ['TyControlsCore'], root, env)
            for i, bpls in enumerate(targets.values()):
                build, compile_test, launch = run.call_args_list[3 * i:3 * i + 3]
                self.assertIn('/p:BDSCOMMONDIR=' + str(common), build.args[0])
                self.assertFalse(any(arg.startswith('/p:DCC_BplOutput') for arg in build.args[0]))
                self.assertEqual(launch.kwargs['env']['PATH'].split(os.pathsep)[0], str(bpls))
                self.assertNotEqual(launch.kwargs['cwd'], compile_test.kwargs['cwd'])
            self.assertEqual(env['BDSCOMMONDIR'], str(root / 'public'))
            self.assertEqual(env['PATH'], '')

    def test_platforms_and_detection(self):
        matrix = runpy.run_path(str(ROOT / 'scripts/delphi-matrix.py'))
        with tempfile.TemporaryDirectory() as directory:
            bins = []
            for version, suffix in zip(VERSIONS, ('270', '280', '290', '370')):
                root = Path(directory) / version
                bindir = root / 'bin'
                bindir.mkdir(parents=True)
                for name in ('rsvars.bat', 'rtl' + suffix + '.bpl'):
                    (bindir / name).touch()
                design = matrix['PACKAGES']['supports_design']
                self.assertTrue(design(version, 'Win32', bindir))
                self.assertFalse(design(version, 'Win64', bindir))
                lib = root / 'lib/win64/release'
                lib.mkdir(parents=True)
                (lib / 'designide.dcp').touch()
                self.assertEqual(design(version, 'Win64', bindir), version in ('12', '13'))
                bins.append(bindir)
            self.assertEqual(matrix['installations'](bins), dict(zip(VERSIONS, bins)))
            self.assertEqual(matrix['installations'](bins[-1:]), {'13': bins[-1]})
            with patch('sys.argv', ['matrix', '--list', '--bin', str(bins[-1])]), \
                    patch('sys.stdout', new_callable=io.StringIO) as output:
                self.assertEqual(matrix['main'](), 0)
                self.assertEqual(output.getvalue().splitlines(), [f'Delphi 13: {bins[-1]}'])

    def test_ide_group_targets(self):
        for version in VERSIONS:
            group = project(DELPHI / 'packages' / version / 'TyAdvanceChart.groupproj')
            projects = [item.get('Include') for item in group.findall('ItemGroup/Projects')]
            for verb in ('Build', 'Clean', 'Make'):
                with self.subTest(version=version, verb=verb):
                    call = group.find(f"Target[@Name='{verb}']/CallTarget")
                    self.assertIsNotNone(call)
                    suffix = '' if verb == 'Build' else ':' + verb
                    expected = [Path(name).stem + suffix for name in projects]
                    self.assertEqual(call.get('Targets').split(';'), expected)
                    for name, target in zip(projects, expected):
                        task = group.find(f"Target[@Name='{target}']/MSBuild")
                        self.assertIsNotNone(task)
                        self.assertEqual(task.get('Projects'), name)
                        self.assertEqual(task.get('Targets', 'Build'), verb)

    def test_ide_package_configurations(self):
        for version in VERSIONS:
            for path in (DELPHI / 'packages' / version).glob('*.dproj'):
                with self.subTest(project=path.name, version=version):
                    xml = project(path)
                    groups = {g.get('Condition'): g for g in xml.findall('PropertyGroup')}
                    for item in xml.findall('ItemGroup/BuildConfiguration'):
                        name, key = item.get('Include'), item.findtext('Key')
                        cfg = groups.get(f"'$(Config)'=='{name}' or '$({key})'!=''")
                        self.assertIsNotNone(cfg, name)
                        self.assertEqual(cfg.findtext('Base'), 'true')
                        self.assertEqual(cfg.findtext(key), 'true')
                        if key != 'Base':
                            self.assertEqual(cfg.findtext('CfgParent'), 'Base')
                    for platform in xml.findall('.//Platforms/Platform'):
                        name = platform.get('value')
                        cond = f"('$(Platform)'=='{name}' and '$(Base)'=='true') or '$(Base_{name})'!=''"
                        self.assertIn(cond, groups)
                        self.assertEqual(groups[cond].findtext('Base'), 'true')
                    base = groups["'$(Base)'!=''"]
                    search = base.findtext('DCC_UnitSearchPath').split(';')
                    includes = [(path.parent / entry.replace('\\', '/') / 'tyControls.Compiler.inc').resolve()
                                for entry in search]
                    self.assertIn(DELPHI / 'core-delphi/tyControls.Compiler.inc', includes)

    def test_package_layout(self):
        guids = set()
        for version, project_version in zip(VERSIONS, ('19.2', '19.5', '20.3', '20.5')):
            with self.subTest(version=version):
                folder = DELPHI / 'packages' / version
                group = project(folder / 'TyAdvanceChart.groupproj')
                projects = [p.get('Include') for p in group.findall('.//Projects')]
                self.assertEqual(len(set(projects)), 8)
                for item in group.findall('.//Projects'):
                    condition = item.get('Condition', '')
                    if item.get('Include').startswith('dcl'):
                        self.assertIn("'$(Platform)'!='Win64'", condition)
                        self.assertEqual('designide.dcp' in condition, version in ('12', '13'))
                    else:
                        self.assertFalse(condition)
                built = set()
                for name in projects:
                    xml = project(folder / name)
                    self.assertEqual(xml.findtext('.//ProjectVersion'), project_version)
                    guid = xml.findtext('.//ProjectGuid')
                    self.assertTrue(guid)
                    self.assertNotIn(guid, guids)
                    guids.add(guid)
                    platforms = [p.get('value') for p in xml.findall('.//Platforms/Platform')]
                    win32_only = name.startswith('dcl') and version in ('10.4', '11')
                    self.assertEqual(platforms, ['Win32'] if win32_only else ['Win32', 'Win64'])
                    source = folder / xml.findtext('.//MainSource')
                    self.assertTrue(source.is_file(), source)
                    for dep in xml.findall('.//DCCReference'):
                        file = Path(dep.get('Include').replace('\\', '/'))
                        if file.suffix == '.pas':
                            self.assertTrue((folder / file).is_file(), file)
                            if file.name in THEMES:
                                self.assertEqual((folder / file).resolve().parent, DELPHI / 'core-delphi')
                        if file.suffix == '.dcp' and file.stem.startswith('Ty'):
                            self.assertIn(file.stem, built)
                    built.add(source.stem)
                    bpl_paths = {g.get('Condition'): g.findtext('DCC_BplOutput')
                                 for g in xml.findall('PropertyGroup') if g.find('DCC_BplOutput') is not None}
                    expected = {"'$(Base_Win32)'!=''": r'$(BDSCOMMONDIR)\Bpl'}
                    if not win32_only:
                        expected["'$(Base_Win64)'!=''"] = r'$(BDSCOMMONDIR)\Bpl\$(Platform)'
                    self.assertEqual(len(xml.findall('.//DCC_BplOutput')), len(expected))
                    self.assertEqual(bpl_paths, expected)
                    for kind in ('Dcu', 'Dcp', 'Resource'):
                        dest = xml.findtext(f'.//DCC_{kind}Output')
                        self.assertEqual((folder / dest.replace('\\', '/')).resolve(),
                                         DELPHI / 'lib' / version / '$(Platform)' / '$(Config)')
                    for path in re.findall(r" in '([^']+\.pas)'", source.read_text(encoding='utf-8')):
                        self.assertTrue((folder / path.replace('\\', '/')).is_file(), path)


if __name__ == '__main__':
    unittest.main()
