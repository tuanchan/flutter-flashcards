import '../repository/tutor_repository.dart';

class AskTutor {
  final TutorRepository repository;
  const AskTutor(this.repository);
  Stream<String> call(String prompt) => repository.ask(prompt);
  void cancel() => repository.cancel();
}
