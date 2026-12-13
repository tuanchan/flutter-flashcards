"""Prepare Android native dependencies; no app/audio execution."""
from pathlib import Path
import zipfile
from prepare_multilingual_speech import ROOT, fetch, prepare_openjtalk_source


def main():
    prepare_openjtalk_source()
    archive = ROOT / 'build/speech-android-ort.aar'
    fetch('https://repo.maven.apache.org/maven2/com/microsoft/onnxruntime/'
          'onnxruntime-android/1.23.0/onnxruntime-android-1.23.0.aar', archive,
          '2b7e4ed3c3028a1b2afac8dc324442c70b8983fc1a7cb6adda4133030d53f20a')
    output = ROOT / 'build/speech-android-ort'
    with zipfile.ZipFile(archive) as aar:
        for name in aar.namelist():
            if name.startswith(('headers/', 'jni/arm64-v8a/', 'jni/x86_64/')):
                aar.extract(name, output)
    print('Android C++ speech dependencies prepared (arm64-v8a, x86_64).')


if __name__ == '__main__':
    main()
