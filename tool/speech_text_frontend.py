"""Called only by the embedded iOS interpreter, on the serial speech queue."""
import json
from array import array


def _install_mobile_lexicon():
    """Keep upstream lookup semantics without NumPy in the text-only runtime.

    NumPy is only used to build byte offsets in these two containers. Arrays of
    offsets preserve their bisection, lazy decoding and memory bounds on phones.
    Acoustic inference remains in the native C++ scorer.
    """
    from pronunciada.text import _eu_common as common

    def lex_init(self, data, start, meta):
        self._b, self.meta = data, meta
        self._lo, self._tab, self._hi = array('I'), array('I'), array('I')
        while start < len(data):
            end = data.find(b'\n', start)
            if end < 0:
                end = len(data)
            tab = data.find(b'\t', start, end)
            self._lo.append(start)
            self._tab.append(end if tab < 0 else tab)
            self._hi.append(end)
            start = end + 1

    def words_init(self, data):
        self._b = data
        self._lo, self._hi = array('I', [0]), array('I')
        start = 0
        while True:
            end = data.find(b'\n', start)
            if end < 0:
                break
            self._hi.append(end)
            self._lo.append(end + 1)
            start = end + 1
        self._hi.append(len(data))

    common.SortedLexicon.__init__ = lex_init
    common.SortedWords.__init__ = words_init


_install_mobile_lexicon()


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
