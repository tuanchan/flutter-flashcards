part of flutterflashcard_main;

class _CreateCoursePageState extends State<CreateCoursePage> {
  String termSeparatorType = "tab";
  String cardSeparatorType = "newline";
  String selectedLanguage = "Tiếng Trung Phồn thể (Traditional Chinese)";
  List<CourseTopicItem> availableTopics = [];
  int? selectedTopicId;

  bool showPreview = false;
  List<FlashCardItem> previewItems = [];
  final GlobalKey _createCoursePreviewKey = GlobalKey();

  final TextEditingController titleController = TextEditingController();
  final TextEditingController dataController = TextEditingController();
  final TextEditingController customTermSepController = TextEditingController(
    text: "|",
  );
  final TextEditingController customCardSepController = TextEditingController(
    text: "###",
  );

  @override
  void initState() {
    super.initState();
    selectedTopicId = widget.initialTopicId;
    this.loadCreateCourseSettings().then((_) {
      if (!mounted || widget.initialImportContent == null) return;
      setState(() {
        titleController.text = widget.initialImportName ?? 'Import TXT';
        dataController.text = TxtImportFormat.normalize(widget.initialImportContent!);
        termSeparatorType = 'custom';
        customTermSepController.text = TxtImportFormat.detect(dataController.text);
        cardSeparatorType = 'newline';
        if (widget.initialImportLanguage != null) {
          selectedLanguage = this.normalizeLanguageName(widget.initialImportLanguage!);
        }
      });
      this.updatePreview();
    });
  }

  @override
  void dispose() {
    titleController.dispose();
    dataController.dispose();
    customTermSepController.dispose();
    customCardSepController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // Observe appearance changes for legacy explicit styles.
    return AppRefreshFrame(onRefresh: () => Future<void>.sync(() { if (mounted) setState(() {}); }), child: this._buildCreateCoursePagePage(context));
  }
}
