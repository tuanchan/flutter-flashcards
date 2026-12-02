"""Called only by the embedded iOS interpreter, on the serial speech queue."""
import json


def target(text, language):
    if language not in ('de', 'ja', 'zh', 'ko') or not isinstance(text, str):
        raise ValueError('Unsupported language or reference')
    if not text.strip() or len(text) > 1500 or '\0' in text:
        raise ValueError('Invalid reference text')
    if language == 'ja':
        # Built into our native bridge. No Python extension downloads or network.
        import pyopenjtalk
    from pronunciada.core import phones_for
    result = phones_for(text, language)
    if not result.get('words'):
        raise ValueError('Reference has no supported sounds')
    if language == 'ja':
        result.setdefault('warnings', []).append('ja: Open JTalk offline; pitch accent is not assessed')
    return json.dumps(result, ensure_ascii=False)
