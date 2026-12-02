"""Prepare pinned on-device speech assets; no audio inference or app tests.

Run before flutter build (numpy is the only Python dependency). The large model
is generated in the build, never downloaded by a learner or kept in Git.
"""
from __future__ import annotations

import argparse
import gzip
import hashlib
import json
from pathlib import Path
import subprocess
import sys
import urllib.request

REVISION = '8ede99219ebfb4bb0caa741a5752082a471431e1'
ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / 'assets/speech'


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--source', type=Path, default=ROOT / 'build/pronunciada-upstream')
    args = parser.parse_args()
    source = args.source.resolve()
    if not source.exists():
        subprocess.run(['git', 'init', str(source)], check=True)
        subprocess.run(['git', '-C', str(source), 'fetch', '--depth', '1',
                        'https://github.com/moglearn/pronunciada.git', REVISION], check=True)
        subprocess.run(['git', '-C', str(source), 'checkout', '--detach', 'FETCH_HEAD'], check=True)
    actual = subprocess.check_output(['git', '-C', str(source), 'rev-parse', 'HEAD'], text=True).strip()
    if actual != REVISION:
        raise RuntimeError('Pronunciada source does not match pinned revision')
    sys.path.insert(0, str(source))
    OUTPUT.mkdir(parents=True, exist_ok=True)

    from pronunciada.acoustic import OWN_FILES, ALL_LAYER_OUTPUTS, write_with_graph_outputs
    url, expected = OWN_FILES[('zipa-small-crctc-500k', 'model.q4.onnx')]
    original = ROOT / 'build/speech-model.q4.onnx'
    if not original.exists() or digest(original) != expected:
        original.parent.mkdir(parents=True, exist_ok=True)
        with urllib.request.urlopen(url, timeout=120) as response, original.open('wb') as file:
            while chunk := response.read(1024 * 1024):
                file.write(chunk)
    if digest(original) != expected:
        raise RuntimeError('Acoustic model SHA-256 mismatch')
    write_with_graph_outputs(str(original), str(OUTPUT / 'model.q4.scoring.onnx'),
                            list(ALL_LAYER_OUTPUTS.values()))
    subprocess.run([sys.executable, str(source / 'scripts/export_cpp_bundle.py'),
                    '--lang', 'en', '--out', str(OUTPUT)], check=True)

    # Compact, interned word templates keep all upstream intra-word alternatives
    # and stress while avoiding hundreds of MB of repeated JSON on the phone.
    from pronunciada.text.en import English, WEAK, FUNCTION, H_WEAK, ELIDED
    from pronunciada.text import _eu_common as common
    from pronunciada.text.ipa import VOWELS
    from pronunciada.core import target_from_reference
    english = English()
    phone_ids, syllable_ids = {}, {}
    phones, syllables, words = [], [], {}

    def intern(value, indices, values):
        key = json.dumps(value, ensure_ascii=False, separators=(',', ':'), sort_keys=True)
        if key not in indices:
            indices[key] = len(values)
            values.append(value)
        return indices[key]

    spellings = set(english.lex) | set(WEAK) | FUNCTION | set(ELIDED)
    spellings |= set(english.letters.values()) | set(english.symbols)
    spellings |= {name + '.' for name in english.abbrev}
    spellings |= {str(i) for i in range(10000)}
    for spelling in sorted(spellings):
        warnings = []
        working = english.words(spelling, warnings)
        if not working:
            continue
        # Connected-speech rules are applied at request time, after composing
        # the selected words. Do not freeze sentence-final rules in a template.
        reference = common.assemble('en', spelling, working, warnings)
        target = target_from_reference(reference)
        indices = []
        for word in target['words']:
            for syllable in word['syllables']:
                phone_indices = [intern(p, phone_ids, phones) for p in syllable['phones']]
                indices.append(intern([syllable['stress'], phone_indices], syllable_ids, syllables))
        words[spelling.lower()] = [indices, any(w.startswith('oov:') for w in warnings)]
    document = {'version': 1, 'source': REVISION, 'phones': phones, 'syllables': syllables,
                'words': words, 'lts': english.lts.table, 'vowels': sorted(VOWELS),
                'onsets': sorted('+'.join(o) for o in english.onsets), 'hWeak': sorted(H_WEAK)}
    packed = json.dumps(document, ensure_ascii=False, separators=(',', ':')).encode('utf-8')
    (OUTPUT / 'english-targets.json.gz').write_bytes(gzip.compress(packed, mtime=0))
    assets = [OUTPUT / name for name in
              ['model.q4.scoring.onnx', 'pronunciada-en.bin', 'english-targets.json.gz']]
    manifest = {'pronunciada_version': '1.1.7', 'revision': REVISION,
                'source_model_sha256': expected, 'word_templates': len(words),
                'files': [{'name': p.name, 'size': p.stat().st_size, 'sha256': digest(p)} for p in assets]}
    (OUTPUT / 'manifest.json').write_text(json.dumps(manifest, indent=2) + '\n', encoding='utf-8')
    print(json.dumps(manifest, indent=2))


if __name__ == '__main__':
    main()
