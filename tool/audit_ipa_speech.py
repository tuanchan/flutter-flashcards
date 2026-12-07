"""Check the shipped IPA speech payload, without launching the app or scoring audio."""
import argparse
import hashlib
import json
from pathlib import Path
import plistlib
import zipfile


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('ipa', type=Path)
    args = parser.parse_args()
    with zipfile.ZipFile(args.ipa) as ipa:
        bad = ipa.testzip()
        if bad:
            raise ValueError('Corrupt ZIP entry: ' + bad)
        names = set(ipa.namelist())
        app = next(n[:-len('Info.plist')] for n in names
                   if n.count('/') == 2 and n.endswith('.app/Info.plist'))
        manifest = json.loads(ipa.read(app + 'Frameworks/App.framework/flutter_assets/assets/speech/manifest.json'))
        required = {
            'g2p/speech_text_frontend.py', 'g2p/pronunciada/data/zipa_tokens.txt',
            'g2p/pronunciada/data/lex/de.tsv.gz', 'g2p/pronunciada/data/lex/de_lts.tsv.gz',
            'g2p/jieba/dict.txt', 'g2p/pypinyin/__init__.py', 'g2p/opencc/__init__.py',
            'openjtalk-dictionary/sys.dic', 'openjtalk-dictionary/char.bin',
            'python/lib/python3.13/encodings/__init__.py', 'Frameworks/Python.framework/Python',
            'Frameworks/array.framework/array', 'Frameworks/unicodedata.framework/unicodedata',
        }
        missing = sorted(app + n for n in required if app + n not in names)
        if missing:
            raise ValueError('Missing speech runtime resources: ' + ', '.join(missing))
        for name in names:
            if name.startswith(app + 'python/') and name.endswith('.fwork'):
                target = ipa.read(name).decode().strip()
                if app + target not in names:
                    raise ValueError('Unresolved Python extension marker: ' + name)
        prefix = app + 'Frameworks/App.framework/flutter_assets/assets/speech/'
        for item in manifest['files']:
            data = ipa.read(prefix + item['name'])
            if len(data) != item['size'] or hashlib.sha256(data).hexdigest() != item['sha256']:
                raise ValueError('Speech asset integrity mismatch: ' + item['name'])
        if set(manifest['languages']) != {'en', 'de', 'ja', 'zh', 'ko'}:
            raise ValueError('Incomplete language manifest')
        frontend = ipa.read(app + 'g2p/speech_text_frontend.py').decode()
        if '_install_mobile_lexicon()' not in frontend:
            raise ValueError('Old frontend still packaged')
        info = plistlib.loads(ipa.read(app + 'Info.plist'))
        print(json.dumps({'ipa': str(args.ipa), 'languages': manifest['languages'],
                          'bundle': info['CFBundleIdentifier'],
                          'size': args.ipa.stat().st_size,
                          'sha256': hashlib.sha256(args.ipa.read_bytes()).hexdigest(),
                          'speech_assets': 'verified', 'device_runtime': 'not tested'}, indent=2))


if __name__ == '__main__':
    main()
