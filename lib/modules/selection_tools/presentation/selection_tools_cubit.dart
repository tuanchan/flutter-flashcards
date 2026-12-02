import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../chat/domain/use_case/ask_tutor.dart';
import '../domain/speech_practice.dart';

class SelectionMessage {
  final bool user;
  final String text;
  const SelectionMessage(this.user, this.text);
}

class SelectionToolsState {
  final List<SelectionMessage> messages;
  final bool busy, recording;
  final int seconds;
  final String error;
  final SpeechSettings settings;
  final SpeechScore? score;
  final List<SpeechInput> inputs;
  final String deviceId;
  final bool loadingInputs;
  const SelectionToolsState({
    this.messages = const [],
    this.busy = false,
    this.recording = false,
    this.seconds = 0,
    this.error = '',
    this.settings = const SpeechSettings('', false),
    this.score,
    this.inputs = const [],
    this.deviceId = '',
    this.loadingInputs = false,
  });
  SelectionToolsState copyWith({
    List<SelectionMessage>? messages,
    bool? busy,
    bool? recording,
    int? seconds,
    String? error,
    SpeechSettings? settings,
    SpeechScore? score,
    bool clearScore = false,
    List<SpeechInput>? inputs,
    String? deviceId,
    bool? loadingInputs,
  }) => SelectionToolsState(
    inputs: inputs ?? this.inputs,
    deviceId: deviceId ?? this.deviceId,
    loadingInputs: loadingInputs ?? this.loadingInputs,
    messages: messages ?? this.messages,
    busy: busy ?? this.busy,
    recording: recording ?? this.recording,
    seconds: seconds ?? this.seconds,
    error: error ?? this.error,
    settings: settings ?? this.settings,
    score: clearScore ? null : score ?? this.score,
  );
}

class SelectionToolsCubit extends Cubit<SelectionToolsState> {
  final AskTutor ask;
  final SpeechPractice speech;
  final String selectedText, contextText;
  final void Function() disposeTutor;
  Timer? _timer;
  StreamSubscription<String>? _subscription;
  int _generation = 0;
  bool _closing = false;
  SelectionToolsCubit({
    required this.ask,
    required this.speech,
    required this.selectedText,
    required this.contextText,
    required this.disposeTutor,
  }) : super(const SelectionToolsState());

  String _error(Object error) => error is FormatException
      ? error.message
      : 'Chưa hoàn tất yêu cầu. Kiểm tra kết nối và cấu hình rồi thử lại.';
  Future<void> initialize() async {
    try {
      final settings = await speech.settings();
      if (!_closing && !isClosed) emit(state.copyWith(settings: settings));
    } catch (e) {
      if (!_closing && !isClosed) emit(state.copyWith(error: _error(e)));
    }
    if (!_closing && !isClosed) await refreshInputs();
  }

  Future<void> refreshInputs() async {
    if (_closing || state.busy || state.recording || state.loadingInputs) {
      return;
    }
    emit(state.copyWith(loadingInputs: true, error: ''));
    try {
      final preferred = await speech.selectedInput();
      final inputs = await speech.inputs();
      if (!_closing && !isClosed) {
        emit(
          state.copyWith(
            inputs: inputs,
            loadingInputs: false,
            deviceId: inputs.any((d) => d.id == preferred) ? preferred : '',
          ),
        );
      }
    } catch (e) {
      if (!_closing && !isClosed) {
        emit(state.copyWith(loadingInputs: false, error: _error(e)));
      }
    }
  }

  Future<void> selectInput(String id) async {
    if (state.busy || state.recording || state.loadingInputs) return;
    emit(state.copyWith(deviceId: id, error: ''));
    try {
      await speech.saveInput(id);
    } catch (e) {
      if (!_closing && !isClosed) emit(state.copyWith(error: _error(e)));
    }
  }

  Future<void> configure(String region, String key) async {
    if (state.busy || state.recording) return;
    emit(state.copyWith(busy: true, error: ''));
    try {
      final settings = await speech.configure(region, key);
      if (!_closing && !isClosed) {
        emit(state.copyWith(settings: settings, busy: false));
      }
    } catch (e) {
      if (!_closing && !isClosed) {
        emit(state.copyWith(busy: false, error: _error(e)));
      }
    }
  }

  void send(String question) {
    question = question.trim();
    if (question.isEmpty || state.busy) return;
    final generation = ++_generation;
    final messages = [...state.messages, SelectionMessage(true, question)];
    final history = messages
        .skip(messages.length > 12 ? messages.length - 12 : 0)
        .map((m) => '${m.user ? 'Người dùng' : 'Trợ lý'}: ${m.text}')
        .join('\n');
    emit(
      state.copyWith(
        messages: [...messages, const SelectionMessage(false, '')],
        busy: true,
        error: '',
      ),
    );
    var answer = '';
    _subscription =
        ask(
          'Bạn là gia sư TOEIC. Giải thích đoạn được chọn theo yêu cầu bằng tiếng Việt. Không trả JSON nhận diện và không thực thi công cụ hay thay đổi file.\nĐoạn đã chọn: $selectedText\nNgữ cảnh: $contextText\nHội thoại:\n$history',
        ).listen(
          (chunk) {
            if (_closing || isClosed || generation != _generation) return;
            answer += chunk;
            emit(
              state.copyWith(
                messages: [...messages, SelectionMessage(false, answer)],
              ),
            );
          },
          onError: (Object e) {
            if (!_closing && !isClosed && generation == _generation) {
              emit(state.copyWith(busy: false, error: _error(e)));
            }
          },
          onDone: () {
            if (!_closing && !isClosed && generation == _generation) {
              emit(state.copyWith(busy: false));
            }
          },
          cancelOnError: true,
        );
  }

  Future<void> stop() async {
    _generation++;
    ask.cancel();
    await _subscription?.cancel();
    if (!_closing && !isClosed) emit(state.copyWith(busy: false));
  }

  Future<void> record() async {
    if (state.busy || state.recording) return;
    if (selectedText.length > 1500 ||
        selectedText.trim().split(RegExp(r'\s+')).length > 90) {
      emit(
        state.copyWith(
          error: 'Chọn đoạn ngắn hơn (tối đa khoảng 90 từ / 30 giây).',
        ),
      );
      return;
    }
    emit(state.copyWith(busy: true, error: '', clearScore: true));
    try {
      await speech.start(state.deviceId);
      if (_closing || isClosed) return;
      emit(state.copyWith(recording: true, busy: false, seconds: 0));
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (_closing || isClosed || !state.recording) return;
        emit(state.copyWith(seconds: state.seconds + 1));
        if (state.seconds >= 30) unawaited(assess());
      });
    } catch (e) {
      if (!_closing && !isClosed) {
        emit(state.copyWith(busy: false, error: _error(e)));
      }
    }
  }

  Future<void> assess() async {
    if (!state.recording || state.busy) return;
    _timer?.cancel();
    emit(state.copyWith(recording: false, busy: true, error: ''));
    try {
      final result = await speech.assess(selectedText);
      if (!_closing && !isClosed) {
        emit(state.copyWith(busy: false, score: result));
      }
    } catch (e) {
      if (!_closing && !isClosed) {
        emit(state.copyWith(busy: false, error: _error(e)));
      }
    }
  }

  @override
  Future<void> close() async {
    if (_closing) return;
    _closing = true;
    _timer?.cancel();
    _generation++;
    ask.cancel();
    await _subscription?.cancel();
    disposeTutor();
    try {
      await speech.dispose();
    } finally {
      await super.close();
    }
  }
}
