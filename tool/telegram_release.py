"""Personal Telegram IPA publisher. No browser is needed after one-time setup.
Credentials and account session are encrypted with Windows DPAPI outside Git.
"""
from __future__ import annotations
import argparse
import asyncio
import contextlib
import ctypes
from ctypes import wintypes
import getpass
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import tempfile
import time
import zipfile

ROOT = Path(__file__).resolve().parents[1]
STATE = Path(os.environ.get('LOCALAPPDATA', str(Path.home()))) / 'FlashCardsPublisher'
CONFIG = STATE / 'telegram.dpapi'
LEDGER = STATE / 'releases.json'
TAG = '#flashcards_ipa_release'

class Blob(ctypes.Structure):
    _fields_ = [('size', wintypes.DWORD), ('data', ctypes.POINTER(ctypes.c_ubyte))]

def protect(data: bytes, decrypt=False):
    if os.name != 'nt':
        raise RuntimeError('This publisher stores sessions using Windows DPAPI')
    buf = ctypes.create_string_buffer(data)
    source = Blob(len(data), ctypes.cast(buf, ctypes.POINTER(ctypes.c_ubyte)))
    output = Blob()
    crypt = ctypes.windll.crypt32
    crypt.CryptProtectData.argtypes = [ctypes.POINTER(Blob), wintypes.LPCWSTR,
        ctypes.c_void_p, ctypes.c_void_p, ctypes.c_void_p, wintypes.DWORD, ctypes.POINTER(Blob)]
    crypt.CryptUnprotectData.argtypes = [ctypes.POINTER(Blob), ctypes.c_void_p,
        ctypes.c_void_p, ctypes.c_void_p, ctypes.c_void_p, wintypes.DWORD, ctypes.POINTER(Blob)]
    ctypes.windll.kernel32.LocalFree.argtypes = [ctypes.c_void_p]
    ctypes.windll.kernel32.LocalFree.restype = ctypes.c_void_p
    if decrypt:
        ok = crypt.CryptUnprotectData(ctypes.byref(source), None, None, None, None, 1, ctypes.byref(output))
    else:
        ok = crypt.CryptProtectData(ctypes.byref(source), 'FlashCards Telegram', None, None, None, 1, ctypes.byref(output))
    if not ok:
        raise ctypes.WinError()
    try:
        return ctypes.string_at(output.data, output.size)
    finally:
        ctypes.windll.kernel32.LocalFree(output.data)

def atomic_write(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    temp = path.with_suffix(path.suffix + '.tmp')
    temp.write_bytes(data)
    temp.replace(path)

def save_config(config):
    atomic_write(CONFIG, protect(json.dumps(config).encode('utf-8')))

def load_config():
    if not CONFIG.exists():
        raise RuntimeError('Run setup_telegram.bat once before publishing')
    return json.loads(protect(CONFIG.read_bytes(), decrypt=True))

@contextlib.contextmanager
def exclusive_lock():
    import msvcrt
    STATE.mkdir(parents=True, exist_ok=True)
    with (STATE / 'publisher.lock').open('a+b') as file:
        # Windows denies reads of a byte locked by the active publisher.
        # Inspect the size without reading that byte so contention reaches
        # the locking handler below instead of raising PermissionError here.
        if os.fstat(file.fileno()).st_size == 0:
            file.write(b'0'); file.flush()
        file.seek(0)
        try:
            msvcrt.locking(file.fileno(), msvcrt.LK_NBLCK, 1)
        except OSError:
            raise RuntimeError('Another IPA upload is already running (possibly the background watcher). '
                'Wait for it to finish; see %LOCALAPPDATA%\\FlashCardsPublisher\\upload.log') from None
        try:
            yield
        finally:
            file.seek(0)
            msvcrt.locking(file.fileno(), msvcrt.LK_UNLCK, 1)

async def connect(config):
    from telethon import TelegramClient
    from telethon.sessions import StringSession
    client = TelegramClient(StringSession(config.get('session', '')),
        config['api_id'], config['api_hash'], receive_updates=False)
    await client.connect()
    if not await client.is_user_authorized():
        await client.disconnect()
        raise RuntimeError('Telegram session expired. Run setup_telegram.bat again')
    return client

async def setup():
    from telethon import TelegramClient
    from telethon.sessions import StringSession
    print('One-time Telegram connection. API tools: https://my.telegram.org/apps')
    print('Obtain your own api_id/api_hash there. Enter codes here, never in chat.')
    api_id = int(input('API ID: ').strip())
    api_hash = getpass.getpass('API Hash (hidden): ').strip()
    if not re.fullmatch(r'[a-fA-F0-9]{32}', api_hash):
        raise ValueError('Invalid API hash format')
    phone = getpass.getpass('Telegram phone with country code (hidden): ').strip()
    client = TelegramClient(StringSession(), api_id, api_hash, receive_updates=False)
    try:
        await client.start(phone=phone,
            code_callback=lambda: getpass.getpass('Telegram login code (hidden): '),
            password=lambda: getpass.getpass('Two-step verification password (hidden): '))
        # The screenshot identifies the Telegram service conversation 777000.
        # Do not silently redirect releases to another account or destination.
        await client.get_entity(777000)
        save_config({'api_id': api_id, 'api_hash': api_hash,
            'session': client.session.save(), 'destination': 777000})
        print('Connected. Session encrypted for this Windows user. Destination: 777000.')
    finally:
        await client.disconnect()

def inspect_ipa(path):
    if path.suffix.lower() != '.ipa' or not path.is_file():
        raise ValueError('IPA file not found')
    with zipfile.ZipFile(path) as archive:
        names = archive.namelist()
        if 'Payload/Runner.app/Runner' not in names or archive.testzip() is not None:
            raise ValueError('Incomplete or invalid Runner IPA; not published')
    digest = hashlib.sha256()
    with path.open('rb') as file:
        while chunk := file.read(1024 * 1024):
            digest.update(chunk)
    return digest.hexdigest()

async def publish(path):
    print('Checking IPA file and SHA-256...', flush=True)
    digest = inspect_ipa(path)
    config = load_config()
    with exclusive_lock():
        ledger = json.loads(LEDGER.read_text()) if LEDGER.exists() else {}
        if ledger.get('sha256') == digest:
            print(f'Already published v{ledger["version"]}; no duplicate upload')
            return
        client = await connect(config)
        try:
            entity = await client.get_entity(config['destination'])
            version = int(ledger.get('version', 0))
            # Recover numbering and an interrupted local receipt from Telegram.
            async for message in client.iter_messages(entity, search=TAG, from_user='me', limit=100):
                text = message.raw_text or ''
                match = re.search(r'(?:Studiphe|Flash Cards) · v(\d+)', text)
                if match:
                    version = max(version, int(match[1]))
                    if digest in text:
                        atomic_write(LEDGER, json.dumps({'version': int(match[1]),
                            'sha256': digest, 'message_id': message.id}).encode())
                        print(f'Already on Telegram as v{match[1]}')
                        return
            version += 1
            caption = f'Studiphe · v{version}\nUnsigned IPA · requires signing\nSHA-256: {digest}\n{TAG}'
            with tempfile.TemporaryDirectory(prefix='upload-', dir=STATE) as folder:
                copy = Path(folder) / f'studiphe-v{version}.ipa'
                shutil.copyfile(path, copy)
                if inspect_ipa(copy) != digest:
                    raise RuntimeError('IPA changed during copy; not published')
                started = time.monotonic()
                last_report = started
                last_bytes = 0
                def progress(done, total):
                    nonlocal last_report, last_bytes
                    now = time.monotonic()
                    percent = int(done * 100 / total) if total else 0
                    if now - last_report >= 1 or done == total:
                        elapsed = max(now - last_report, 0.001)
                        speed = (done - last_bytes) / 1_000_000 / elapsed
                        print(f'Upload: {percent}% | {done / 1_000_000:.2f}/{total / 1_000_000:.2f} MB '
                            f'| {speed:.2f} MB/s', flush=True)
                        last_report, last_bytes = now, done
                message = await client.send_file(entity, copy, caption=caption,
                    force_document=True, parse_mode=None, progress_callback=progress)
            atomic_write(LEDGER, json.dumps({'version': version, 'sha256': digest,
                'message_id': message.id, 'destination': config['destination']}).encode())
            config['session'] = client.session.save(); save_config(config)
            print(f'Published v{version}; message {message.id}', flush=True)
        finally:
            await client.disconnect()

async def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('command', choices=['setup', 'upload', 'watch', 'status'])
    parser.add_argument('--ipa', type=Path, default=ROOT / 'artifacts/ipa/studiphe-unsigned.ipa')
    args = parser.parse_args()
    if args.command == 'setup':
        await setup()
    elif args.command == 'status':
        print('Connected locally' if CONFIG.exists() else 'Not connected; run setup_telegram.bat')
        if LEDGER.exists(): print(LEDGER.read_text())
    elif args.command == 'upload':
        await publish(args.ipa.resolve())
    else:
        load_config()  # Fail once before a watcher loop if not connected.
        print('Watching IPA. New file content gets the next version; Ctrl+C to stop.', flush=True)
        previous = None
        published = None
        while True:
            if args.ipa.is_file():
                stat = args.ipa.stat()
                current = (stat.st_size, stat.st_mtime_ns)
                if current != published and current == previous and time.time() - stat.st_mtime > 10:
                    try:
                        await publish(args.ipa.resolve())
                        published = current
                    except Exception as error:
                        print(f'Not published ({type(error).__name__}); retrying later', flush=True)
                previous = current
            await asyncio.sleep(30)

if __name__ == '__main__':
    try:
        asyncio.run(main())
    except KeyboardInterrupt:
        pass
    except Exception as error:
        # Avoid dumping request/session objects containing credentials.
        if isinstance(error, (RuntimeError, ValueError)):
            print(str(error))
        else:
            print(f'Publisher failed: {type(error).__name__}. No successful release recorded.')
        raise SystemExit(1)
