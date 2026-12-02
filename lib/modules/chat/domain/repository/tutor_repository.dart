abstract interface class TutorRepository {
  Stream<String> ask(String prompt);
  void cancel();
}
