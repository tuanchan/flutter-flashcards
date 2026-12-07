import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Plays the generated MP3/WAV itself; it does not synthesize another voice.
/// Used only by the Windows debug preview, without a native Flutter plugin.
class WindowsDebugAudioPlayer {
  Process? _process;
  int _generation = 0;
  bool _disposed = false;

  void stop() {
    _generation++;
    final process = _process;
    _process = null;
    process?.kill();
  }

  void dispose() {
    _disposed = true;
    stop();
  }

  Future<void> play(File file, {required void Function() onStarted}) async {
    stop();
    if (_disposed) return;
    final generation = _generation;
    final windows = Platform.environment['SystemRoot'] ?? r'C:\Windows';
    final executable =
        '$windows\\System32\\WindowsPowerShell\\v1.0\\powershell.exe';
    Process? process;
    StreamSubscription<String>? output;
    try {
      process = await Process.start(executable, [
        '-NoLogo',
        '-NoProfile',
        '-NonInteractive',
        '-STA',
        '-WindowStyle',
        'Hidden',
        '-Command',
        _script,
      ], runInShell: false);
      // A stop or a navigation can occur while Process.start is awaiting.
      if (_disposed || generation != _generation) {
        process.kill();
        return;
      }
      _process = process;
      var opened = false;
      output = process.stdout
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .listen((line) {
            if (line.trim() == 'PLAYING' &&
                !opened &&
                !_disposed &&
                generation == _generation) {
              opened = true;
              onStarted();
            }
          });
      final errors = process.stderr.drain<void>();
      process.stdin.encoding = utf8;
      process.stdin.writeln(file.absolute.path);
      await process.stdin.close();
      final code = await process.exitCode.timeout(const Duration(hours: 1));
      await errors;
      if (_disposed || generation != _generation) return;
      if (code != 0)
        throw const FormatException(
          'Windows chưa phát được file âm thanh. Kiểm tra thiết bị loa rồi thử lại.',
        );
    } on TimeoutException {
      process?.kill();
      if (!_disposed && generation == _generation) rethrow;
    } catch (error) {
      process?.kill();
      if (!_disposed && generation == _generation) {
        if (error is FormatException) rethrow;
        throw const FormatException('Không mở được bộ phát thử trên Windows.');
      }
    } finally {
      await output?.cancel();
      if (identical(_process, process)) _process = null;
    }
  }

  static const _script = r'''
$ErrorActionPreference = 'Stop'
[Console]::InputEncoding = [System.Text.UTF8Encoding]::new($false)
try {
  Add-Type -AssemblyName WindowsBase
  Add-Type -AssemblyName PresentationCore
  $references = @(
    [System.Windows.Threading.Dispatcher].Assembly.Location,
    [System.Windows.Media.MediaPlayer].Assembly.Location,
    [System.Diagnostics.Stopwatch].Assembly.Location
  )
  Add-Type -ReferencedAssemblies $references -TypeDefinition @'
using System;
using System.Diagnostics;
using System.Windows.Media;
using System.Windows.Threading;
public static class StudipheDebugAudio {
  public static int Play(string path) {
    var player = new MediaPlayer();
    var frame = new DispatcherFrame();
    var timer = new DispatcherTimer();
    var clock = Stopwatch.StartNew();
    bool opened = false;
    int result = 1;
    double limit = 900;
    player.MediaOpened += (sender, args) => {
      opened = true;
      if (player.NaturalDuration.HasTimeSpan)
        limit = player.NaturalDuration.TimeSpan.TotalSeconds + 20;
      clock.Restart();
      player.Play();
      Console.WriteLine("PLAYING");
      Console.Out.Flush();
    };
    player.MediaEnded += (sender, args) => { result = 0; frame.Continue = false; };
    player.MediaFailed += (sender, args) => { frame.Continue = false; };
    timer.Interval = TimeSpan.FromMilliseconds(100);
    timer.Tick += (sender, args) => {
      if ((!opened && clock.Elapsed.TotalSeconds > 20) ||
          (opened && clock.Elapsed.TotalSeconds > limit)) frame.Continue = false;
    };
    try {
      player.Volume = 1.0;
      player.Open(new Uri(path, UriKind.Absolute));
      timer.Start();
      Dispatcher.PushFrame(frame);
      return result;
    } finally {
      timer.Stop();
      player.Stop();
      player.Close();
    }
  }
}
'@
  $audioPath = [Console]::ReadLine()
  exit ([StudipheDebugAudio]::Play($audioPath))
} catch {
  [Console]::Error.WriteLine('Windows debug audio failed.')
  exit 1
}
''';
}
