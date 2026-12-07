"""Open JTalk compiled into our Android JNI library. No downloads at runtime."""
import json
from java import jclass

_labels = []


def run_frontend(text, **kwargs):
    global _labels
    result = json.loads(jclass('com.example.flutterflashcard.NativeSpeech').frontend(text))
    _labels = result['labels']
    return result['words']


def make_label(words):
    return _labels
