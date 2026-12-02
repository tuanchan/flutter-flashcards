class SpeechInput {
  final String id, label;
  const SpeechInput(this.id, this.label);
}

class SpeechSettings {
  final String region;
  final bool configured;
  const SpeechSettings(this.region, this.configured);
}

class SpeechWordScore {
  final String word, error;
  final double accuracy;
  const SpeechWordScore(this.word, this.accuracy, this.error);
}

class SpeechScore {
  final double overall, accuracy, fluency, completeness;
  final List<SpeechWordScore> words;
  final List<String> details;
  final bool fluencyAvailable;
  const SpeechScore({
    required this.overall,
    required this.accuracy,
    required this.fluency,
    required this.completeness,
    required this.words,
    this.details = const [],
    this.fluencyAvailable = true,
  });
}

abstract interface class SpeechPracticeRepository {
  Future<SpeechSettings> settings();
  Future<SpeechSettings> configure(String region, String key);
  Future<String> selectedInput();
  Future<void> saveInput(String id);
  Future<List<SpeechInput>> inputs();
  Future<void> start(String deviceId);
  Future<SpeechScore> assess(String reference);
  Future<void> cancel();
  Future<void> dispose();
}

class SpeechPractice {
  final SpeechPracticeRepository repository;
  const SpeechPractice(this.repository);
  Future<SpeechSettings> settings() => repository.settings();
  Future<SpeechSettings> configure(String region, String key) =>
      repository.configure(region, key);
  Future<String> selectedInput() => repository.selectedInput();
  Future<void> saveInput(String id) => repository.saveInput(id);
  Future<List<SpeechInput>> inputs() => repository.inputs();
  Future<void> start(String deviceId) => repository.start(deviceId);
  Future<SpeechScore> assess(String reference) => repository.assess(reference);
  Future<void> cancel() => repository.cancel();
  Future<void> dispose() => repository.dispose();
}
