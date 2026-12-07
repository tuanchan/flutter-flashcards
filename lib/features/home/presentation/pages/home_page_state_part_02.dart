part of flutterflashcard_main;

extension HomePageStatePart02 on _HomePageState {
  Future<void> loadCourseListSettings() async {
    final savedSort = await AppSettingsStore.getString(_courseSortSettingKey);
    final savedLanguage = await AppSettingsStore.getString(
      _courseLanguageFilterSettingKey,
    );

    if (!mounted) return;

    setState(() {
      if (savedSort != null && _courseSortTypes.contains(savedSort)) {
        courseSortType = savedSort;
      }

      final language = savedLanguage?.trim();
      if (language != null && language.isNotEmpty) {
        courseLanguageFilter = language;
      }
    });
  }

  Future<void> setCourseSortType(String value) async {
    if (!_courseSortTypes.contains(value)) return;

    setState(() {
      courseSortType = value;
    });

    await AppSettingsStore.setString(_courseSortSettingKey, value);
  }

  Future<void> setCourseLanguageFilter(String value) async {
    setState(() {
      courseLanguageFilter = value.trim().isEmpty ? 'all' : value.trim();
    });

    await AppSettingsStore.setString(
      _courseLanguageFilterSettingKey,
      courseLanguageFilter,
    );
  }

  Future<void> toggleMenu() async {
    if (isOpen) {
      this.closeMenu();
      return;
    }

    await this.openMenu();
  }

  Future<void> openMenu() async {
    if (isOpen) return;

    setState(() {
      isOpen = true;
    });

    await this.loadCourses();
  }

  void closeMenu() {
    setState(() {
      isOpen = false;
    });
  }

  Future<void> openCreateCourse() async {
    final initialTopicId = _activeHomeTopic?.id ?? selectedHomeCourse?.topicId;
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CreateCoursePage(initialTopicId: initialTopicId),
      ),
    );

    if (result == true) {
      await this.loadCourses();
    }
  }

  Future<void> openReviewPractice([CourseListItem? course]) async {
    CourseListItem? targetCourse = course ?? selectedHomeCourse;

    if (targetCourse == null) {
      if (courses.isEmpty) {
        await this.loadCourses();
      }

      if (courses.length == 1) {
        targetCourse = courses.first;
      }
    }

    if (targetCourse == null) {
      setState(() {
        isOpen = true;
      });
      this.showHomeMessage("Hãy chọn học phần trong danh sách trước");
      return;
    }

    if (targetCourse.cardCount == 0) {
      final result = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ReviewPracticePage(
            courseId: targetCourse!.id,
            courseTitle: targetCourse.title,
            courseLanguageCode: targetCourse.languageCode,
          ),
        ),
      );
      final targetId = (result is Map && result['courseId'] != null)
          ? (result['courseId'] as int)
          : targetCourse.id;
      if (true) {
        await this.loadCourses();
        this._navigateHomeToCourse(targetId);
      }
      return;
    }

    await this._openReviewSetupSheet(targetCourse);
  }

  Future<void> _openReviewSetupSheet(CourseListItem targetCourse) async {
    final savedAnswerByDefinition =
        await AppSettingsStore.getBool('review.answerByDefinition') ?? true;
    final savedQuestionLimit =
        await AppSettingsStore.getInt('review.questionLimit') ?? 10;

    if (!mounted) return;

    final initialQuestionLimit = savedQuestionLimit
        .clamp(1, targetCourse.cardCount)
        .toInt();
    final questionCountController = FixedExtentScrollController(
      initialItem: initialQuestionLimit - 1,
    );

    try {
      await showAppDialog<void>(
        context: context,
        barrierColor: Colors.black.withOpacity(0.55),
        builder: (sheetContext) {
          int localLimit = initialQuestionLimit;
          bool localMc = false;
          bool localEssay = false;
          bool localListening = false;
          bool localMatchingPairs = false;
          bool localSentenceMode = true;
          bool localAnswerByDefinition = savedAnswerByDefinition;

          return StatefulBuilder(
            builder: (context, setSheetState) {
              void setMode({
                bool? mc,
                bool? essay,
                bool? listening,
                bool? matchingPairs,
                bool? sentence,
              }) {
                setSheetState(() {
                  if (mc == true) {
                    localMc = true;
                    localEssay = false;
                    localListening = false;
                    localMatchingPairs = false;
                    localSentenceMode = false;
                    return;
                  }

                  if (essay == true) {
                    localEssay = true;
                    localMc = false;
                    localListening = false;
                    localMatchingPairs = false;
                    localSentenceMode = false;
                    return;
                  }

                  if (listening == true) {
                    localListening = true;
                    localMc = false;
                    localEssay = false;
                    localMatchingPairs = false;
                    localSentenceMode = false;
                    return;
                  }

                  if (matchingPairs == true) {
                    localMatchingPairs = true;
                    localMc = false;
                    localEssay = false;
                    localListening = false;
                    localSentenceMode = false;
                    return;
                  }

                  if (sentence == true) {
                    localSentenceMode = true;
                    localMc = false;
                    localEssay = false;
                    localListening = false;
                    localMatchingPairs = false;
                    return;
                  }

                  localMc = true;
                  localEssay = false;
                  localListening = false;
                  localMatchingPairs = false;
                  localSentenceMode = false;
                });
              }

              final compactDialog = MediaQuery.sizeOf(context).width < 600;
              return AppMaterial(
                type: MaterialType.transparency,
                child: Padding(
                  padding: EdgeInsets.only(
                    left: compactDialog ? 12 : 18,
                    right: compactDialog ? 12 : 18,
                    top: compactDialog ? 12 : 18,
                    bottom:
                        MediaQuery.of(context).viewInsets.bottom +
                        (compactDialog ? 12 : 18),
                  ),
                  child: Center(
                    child: AppSurface(
                      constraints: BoxConstraints(
                        maxWidth: 760,
                        maxHeight: MediaQuery.sizeOf(context).height * 0.9,
                      ),
                      padding: EdgeInsets.all(compactDialog ? 16 : 22),
                      decoration: BoxDecoration(
                        color: Colors.black,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppUi.of(context).border),
                        boxShadow: [
                          BoxShadow(
                            color: Color(0x59000000),
                            offset: Offset(0, 18),
                            blurRadius: 46,
                          ),
                        ],
                      ),
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Align(
                              alignment: Alignment.centerRight,
                              child: IconButton(
                                tooltip: 'Đóng',
                                icon: const Icon(Icons.close, size: 20),
                                onPressed: () =>
                                    Navigator.of(sheetContext).pop(),
                              ),
                            ),
                            Column(
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: AppText(
                                        'Trả lời bằng',
                                        style: TextStyle(
                                          color: AppUi.of(context).muted,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ),
                                    SizedBox(width: 14),
                                    SizedBox(
                                      width: 100,
                                      child: AppText(
                                        'Câu hỏi (1–${targetCourse.cardCount})',
                                        style: TextStyle(
                                          color: AppUi.of(context).muted,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                SizedBox(height: 8),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Expanded(
                                      child: AppSurface(
                                        height: 46,
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 12,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Color(0x0fffffff),
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                          border: Border.all(
                                            color: AppUi.of(context).border,
                                          ),
                                        ),
                                        child: DropdownButtonHideUnderline(
                                          child: StudipheDropdownButton<bool>(
                                            liquidGlass:
                                                AppAppearance.liquidGlass,
                                            value: localAnswerByDefinition,
                                            isExpanded: true,
                                            dropdownColor:
                                                AppAppearance.menuFill,
                                            style: TextStyle(
                                              color: AppAppearance.dark
                                                  ? Color(0xffeaf1ff)
                                                  : AppAppearance.lightBody,
                                              fontWeight: FontWeight.w400,
                                            ),
                                            icon: AppIcon(
                                              Icons.keyboard_arrow_down_rounded,
                                              color: Color(0xffa8b6d6),
                                            ),
                                            items: [
                                              AppDropdownMenuItem(
                                                value: true,
                                                child: AppText('Tiếng Việt'),
                                              ),
                                              AppDropdownMenuItem(
                                                value: false,
                                                child: AppText('Thuật ngữ'),
                                              ),
                                            ],
                                            onChanged: (value) {
                                              if (value == null) return;
                                              setSheetState(
                                                () => localAnswerByDefinition =
                                                    value,
                                              );
                                            },
                                          ),
                                        ),
                                      ),
                                    ),
                                    SizedBox(width: 14),
                                    SizedBox(
                                      width: 100,
                                      child: this._questionCountSpinner(
                                        controller: questionCountController,
                                        value: localLimit,
                                        min: 1,
                                        max: targetCourse.cardCount,
                                        onChanged: (value) => setSheetState(
                                          () => localLimit = value,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            SizedBox(height: 14),
                            SizedBox(height: 16),
                            SizedBox(height: 8),
                            this._switchTile(
                              text: 'Học Chuyên Sâu',
                              value: localSentenceMode,
                              onChanged: (v) => setMode(sentence: v),
                            ),
                            this._switchTile(
                              text: 'Trắc nghiệm (4 đáp án)',
                              value: localMc,
                              onChanged: (v) => setMode(mc: v),
                            ),
                            this._switchTile(
                              text: 'Tự luận',
                              value: localEssay,
                              onChanged: (v) => setMode(essay: v),
                            ),
                            this._switchTile(
                              text: 'Nghe',
                              value: localListening,
                              onChanged: (v) => setMode(listening: v),
                            ),
                            this._switchTile(
                              text: 'Kiểm tra cặp thẻ',
                              value: localMatchingPairs,
                              onChanged: (v) => setMode(matchingPairs: v),
                            ),
                            SizedBox(height: 18),
                            Align(
                              alignment: Alignment.centerRight,
                              child: AppStartQuizButton(
                                label: AppText('Bắt đầu làm kiểm tra'),
                                icon: AppIcon(
                                  Icons.play_arrow_rounded,
                                  size: 18,
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppUi.primary,
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: () async {
                                  await Future.wait([
                                    AppSettingsStore.setBool(
                                      'review.multipleChoice',
                                      localMc,
                                    ),
                                    AppSettingsStore.setBool(
                                      'review.essay',
                                      localEssay,
                                    ),
                                    AppSettingsStore.setBool(
                                      'review.listening',
                                      localListening,
                                    ),
                                    AppSettingsStore.setBool(
                                      'review.matchingPairs',
                                      localMatchingPairs,
                                    ),
                                    AppSettingsStore.setBool(
                                      'review.sentenceMode',
                                      localSentenceMode,
                                    ),
                                    AppSettingsStore.setBool(
                                      'review.answerByDefinition',
                                      localAnswerByDefinition,
                                    ),
                                    AppSettingsStore.setInt(
                                      'review.questionLimit',
                                      localLimit,
                                    ),
                                  ]);

                                  String presetMode = 'multipleChoice';
                                  if (localEssay) presetMode = 'essay';
                                  if (localListening) presetMode = 'listening';
                                  if (localMatchingPairs) {
                                    presetMode = 'matchingPairs';
                                  }
                                  if (localSentenceMode)
                                    presetMode = 'sentence';

                                  if (!sheetContext.mounted) return;
                                  Navigator.pop(sheetContext);

                                  final navResult = await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => localSentenceMode
                                          ? DeepLearnPage(
                                              courseId: targetCourse.id,
                                              courseTitle: targetCourse.title,
                                              courseLanguageCode:
                                                  targetCourse.languageCode,
                                            )
                                          : ReviewPracticePage(
                                              courseId: targetCourse.id,
                                              courseTitle: targetCourse.title,
                                              courseLanguageCode:
                                                  targetCourse.languageCode,
                                              presetMode: presetMode,
                                            ),
                                    ),
                                  );
                                  final targetId =
                                      (navResult is Map &&
                                          navResult['courseId'] != null)
                                      ? (navResult['courseId'] as int)
                                      : targetCourse.id;
                                  if (true) {
                                    await this.loadCourses();
                                    if (!mounted) return;
                                    this._navigateHomeToCourse(targetId);
                                  }
                                  if (mounted &&
                                      navResult is Map &&
                                      navResult['reopenReviewSetup'] == true) {
                                    await this._openReviewSetupSheet(
                                      targetCourse,
                                    );
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      );
    } finally {
      questionCountController.dispose();
    }
  }

  Widget _setupRow({required String label, required Widget child}) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final narrow = constraints.maxWidth < 430;
        final labelWidget = AppText(
          label,
          style: TextStyle(
            color: Color(0xffa8b6d6),
            fontWeight: FontWeight.w400,
            fontSize: 14,
          ),
        );

        if (narrow) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [labelWidget, SizedBox(height: 8), child],
          );
        }

        return Row(
          children: [
            Expanded(child: labelWidget),
            SizedBox(width: 210, child: child),
          ],
        );
      },
    );
  }
}
