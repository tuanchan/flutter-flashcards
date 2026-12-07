"""Package offline text frontends and language bundles; no inference or app tests.

iOS embeds CPython for the upstream pure-Python text rules, while the existing
C++/ONNX core still performs all acoustic scoring. Japanese uses native Open
JTalk with the same dictionary; it does not include pyopenjtalk-plus's optional
neural reading corrections. No recording or reference text leaves the device.
"""
from pathlib import Path
import hashlib
import importlib.util
import json
import os
import plistlib
import shutil
import subprocess
import sys
import tarfile
import urllib.request

ROOT = Path(__file__).resolve().parents[1]
GENERATED = ROOT / 'ios/Pronunciada/Generated'
RUNTIME = GENERATED / 'Runtime'
SOURCE = ROOT / 'build/pronunciada-upstream'
LANGUAGES = ('en', 'de', 'ja', 'zh', 'ko')
PYTHON_URL = ('https://github.com/beeware/Python-Apple-support/releases/download/'
              '3.13-b18/Python-3.13-iOS-support.b18.tar.gz')
PYTHON_HASH = 'd06acf2a9c7964a8689566353a0e707402eff822037de5e29ba0e16040f7047d'
JTALK_REV = '80f8c72f41e6fda2f60efde199101f794be7aaab'


def run(*args, **kwargs):
    subprocess.run([str(a) for a in args], check=True, **kwargs)


def fetch(url, path, digest=None):
    if not path.exists() or (digest and hashlib.sha256(path.read_bytes()).hexdigest() != digest):
        path.parent.mkdir(parents=True, exist_ok=True)
        with urllib.request.urlopen(url, timeout=120) as src, path.open('wb') as dst:
            shutil.copyfileobj(src, dst)
    if digest and hashlib.sha256(path.read_bytes()).hexdigest() != digest:
        raise RuntimeError('Downloaded runtime SHA-256 mismatch')


def prepare_data():
    # prepare_pronunciada.py checks the source revision and creates shared audio weights.
    for lang in LANGUAGES[1:]:
        run(sys.executable, SOURCE / 'scripts/export_cpp_bundle.py',
            '--lang', lang, '--out', ROOT / 'assets/speech')
    g2p = RUNTIME / 'g2p'
    g2p.mkdir(parents=True, exist_ok=True)
    shutil.copytree(SOURCE / 'pronunciada', g2p / 'pronunciada', dirs_exist_ok=True,
                    ignore=shutil.ignore_patterns('__pycache__', '*.pyc'))
    # Keep the text frontend's resources, without duplicating acoustic calibrators.
    data = g2p / 'pronunciada/data'
    for child in data.iterdir():
        if child.name not in {'lex', 'cjk', 'zipa_tokens.txt', 'LICENSES_SHIPPED.json'}:
            if child.is_dir(): shutil.rmtree(child)
            else: child.unlink()
    # Install pure-Python Chinese libraries only. Nothing is installed at runtime.
    deps = ROOT / 'build/speech-text-dependencies'
    run(sys.executable, '-m', 'pip', 'install', '--target', deps, '--no-deps',
        'jieba==0.42.1', 'pypinyin==0.55.0', 'opencc-python-reimplemented==0.1.7')
    for package in ('jieba', 'pypinyin', 'opencc'):
        shutil.copytree(deps / package, g2p / package, dirs_exist_ok=True,
                        ignore=shutil.ignore_patterns('__pycache__', '*.pyc'))
    shutil.copy2(ROOT / 'tool/speech_text_frontend.py', g2p)
    # The lexicon ships in the wheel, independent of its host CPU extension.
    spec = importlib.util.find_spec('pyopenjtalk')
    if spec is None:
        raise RuntimeError('Install pyopenjtalk-plus==0.4.1.post10 before packaging')
    package = Path(spec.origin).parent
    shutil.copytree(package / 'dictionary', RUNTIME / 'openjtalk-dictionary', dirs_exist_ok=True)
    licenses = RUNTIME / 'licenses'
    licenses.mkdir(exist_ok=True)
    for name in ('LICENSE', 'NOTICE'):
        shutil.copy2(SOURCE / name, licenses / ('pronunciada-' + name))
    for name in ('jieba', 'pypinyin', 'opencc_python_reimplemented'):
        for dist in deps.glob(name + '-*.dist-info'):
            for file in dist.rglob('*'):
                if file.is_file() and ('license' in file.name.lower() or 'copying' in file.name.lower()):
                    shutil.copy2(file, licenses / (name + '-' + file.name))
    manifest = ROOT / 'assets/speech/manifest.json'
    document = json.loads(manifest.read_text())
    document['languages'] = list(LANGUAGES)
    known = {item['name'] for item in document['files']}
    for lang in LANGUAGES[1:]:
        file = ROOT / f'assets/speech/pronunciada-{lang}.bin'
        if file.name not in known:
            document['files'].append({'name': file.name, 'size': file.stat().st_size,
                'sha256': hashlib.sha256(file.read_bytes()).hexdigest()})
    manifest.write_text(json.dumps(document, indent=2) + '\n', encoding='utf-8')


def prepare_python():
    archive = ROOT / 'build/Python-3.13-iOS-support.b18.tar.gz'
    fetch(PYTHON_URL, archive, PYTHON_HASH)
    unpacked = ROOT / 'build/python-ios-runtime'
    if not (unpacked / 'Python.xcframework').exists():
        unpacked.mkdir(parents=True, exist_ok=True)
        with tarfile.open(archive) as tar:
            tar.extractall(unpacked, filter='data')
    framework = unpacked / 'Python.xcframework'
    shutil.copytree(framework, GENERATED / 'Python.xcframework', dirs_exist_ok=True,
                    symlinks=True)
    # This package targets actual iPhones; no simulator-only libraries in the IPA.
    stdlib = framework / 'lib/python3.13'
    dest = RUNTIME / 'python/lib/python3.13'
    shutil.copytree(stdlib, dest, dirs_exist_ok=True, symlinks=False,
                    ignore=shutil.ignore_patterns('__pycache__', '*.pyc', 'test', 'tests', 'idlelib', 'tkinter', 'ensurepip'))
    shutil.copytree(framework / 'ios-arm64/lib-arm64/python3.13', dest,
                    dirs_exist_ok=True, symlinks=False)
    extensions = GENERATED / 'Extensions'
    extensions.mkdir(exist_ok=True)
    for binary in list((dest / 'lib-dynload').glob('*.so')):
        module = binary.name.split('.')[0]
        folder = extensions / (module + '.framework')
        folder.mkdir(exist_ok=True)
        executable = folder / module
        shutil.copy2(binary, executable)
        run('install_name_tool', '-id', f'@rpath/{folder.name}/{module}', executable)
        info = {'CFBundleExecutable': module, 'CFBundleIdentifier': 'com.flashcards.python.py' + module.replace('_', '-'),
                'CFBundleName': module, 'CFBundlePackageType': 'FMWK', 'CFBundleVersion': '1',
                'CFBundleShortVersionString': '1.0', 'MinimumOSVersion': '15.1',
                'CFBundleSupportedPlatforms': ['iPhoneOS']}
        (folder / 'Info.plist').write_bytes(plistlib.dumps(info))
        marker = binary.with_suffix('.fwork')
        marker.write_text(f'Frameworks/{folder.name}/{module}\n')
        (folder / (module + '.origin')).write_text('python/lib/python3.13/lib-dynload/' + marker.name + '\n')
        binary.unlink()


def prepare_openjtalk():
    source = prepare_openjtalk_source()
    build = ROOT / 'build/openjtalk-iphoneos'
    install = GENERATED / 'OpenJTalk'
    run('cmake', '-S', source / 'src', '-B', build,
        '-DCMAKE_SYSTEM_NAME=iOS', '-DCMAKE_OSX_SYSROOT=iphoneos',
        '-DCMAKE_OSX_ARCHITECTURES=arm64', '-DCMAKE_OSX_DEPLOYMENT_TARGET=15.1',
        '-DCMAKE_BUILD_TYPE=Release', '-DCMAKE_POLICY_VERSION_MINIMUM=3.5',
        '-DCMAKE_POSITION_INDEPENDENT_CODE=ON', '-DBUILD_SHARED_LIBS=OFF',
        '-DBUILD_PROGRAMS=OFF', f'-DCMAKE_INSTALL_PREFIX={install}')
    run('cmake', '--build', build, '--parallel', '3')
    run('cmake', '--install', build)


def prepare_openjtalk_source():
    source = GENERATED / 'openjtalk'
    if not (source / '.git').exists():
        source.mkdir(parents=True, exist_ok=True)
        run('git', 'init', source)
        run('git', '-C', source, 'fetch', '--depth', '1',
            'https://github.com/tsukumijima/open_jtalk.git', JTALK_REV)
        run('git', '-C', source, 'checkout', '--detach', 'FETCH_HEAD')
    actual = subprocess.check_output(['git', '-C', str(source), 'rev-parse', 'HEAD'], text=True).strip()
    if actual != JTALK_REV: raise RuntimeError('Unexpected Open JTalk revision')
    # Apple Clang accepts UTF-8 source by default, not GCC's execution-charset flag.
    cmake = source / 'src/CMakeLists.txt'
    text = cmake.read_text().replace(' -fexec-charset=UTF-8', '').replace(' -finput-charset=UTF-8', '')
    cmake.write_text(text)
    (RUNTIME / 'licenses').mkdir(parents=True, exist_ok=True)
    shutil.copy2(source / 'src/COPYING', RUNTIME / 'licenses/OpenJTalk-COPYING')
    shutil.copy2(source / 'src/mecab/COPYING', RUNTIME / 'licenses/MeCab-COPYING')
    return source


if __name__ == '__main__':
    prepare_data()
    if sys.platform == 'darwin':
        prepare_python()
        prepare_openjtalk()
    print('Offline language data packaged:', ', '.join(LANGUAGES))
