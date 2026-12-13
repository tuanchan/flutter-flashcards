part of flutterflashcard_main;

extension ReviewPracticePageStatePart04 on _ReviewPracticePageState {
  Future<void> _showWrongReviewSheet({int initialIndex = 0}) async {
    final wrongCards = _wrongReviewCards;
    if (wrongCards.isEmpty) return;

    var reviewIndex = initialIndex.clamp(0, wrongCards.length - 1).toInt();

    await showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final wrongCard = wrongCards[reviewIndex];
            final realIndex = _quizCards.indexWhere(
              (e) => e.id == wrongCard.id,
            );
            final yourAnswer = (_selectedAnswerMap[wrongCard.id] ?? '').trim();
            final promptText = _listening
                ? wrongCard.term.trim()
                : this._promptOf(wrongCard).trim();
            final correctAnswer =
                (_listening ? wrongCard.definition : this._answerOf(wrongCard))
                    .trim();
            final geminiFeedback =
                _geminiTextFeedbackMap[wrongCard.id]?.trim() ?? '';
            final promptTitle = _listening
                ? 'Âm thanh đã phát'
                : (_sentenceMode
                      ? (_answerByDefinition
                            ? 'Câu ngoại ngữ'
                            : 'Câu tiếng Việt')
                      : (_answerByDefinition ? 'Thuật ngữ' : 'Định nghĩa'));

            void moveReview(int delta) {
              final nextIndex = (reviewIndex + delta)
                  .clamp(0, wrongCards.length - 1)
                  .toInt();
              if (nextIndex == reviewIndex) return;

              setSheetState(() {
                reviewIndex = nextIndex;
              });

              final nextCard = wrongCards[nextIndex];
              final nextRealIndex = _quizCards.indexWhere(
                (e) => e.id == nextCard.id,
              );
              if ((_essay || _listening || _sentenceMode) &&
                  !_multipleChoice &&
                  nextRealIndex >= 0) {
                setState(() {
                  _currentEssayIndex = nextRealIndex;
                  _selectedListeningAnswer = null;
                  _essayController.clear();
                });
              }
            }

            Widget reviewArrow({required bool previous}) {
              final enabled = previous
                  ? reviewIndex > 0
                  : reviewIndex < wrongCards.length - 1;
              return SizedBox(
                width: 54,
                height: 50,
                child: AppOutlinedButton(
                  onPressed: enabled
                      ? () => moveReview(previous ? -1 : 1)
                      : null,
                  style: OutlinedButton.styleFrom(
                    minimumSize: Size.zero,
                    padding: EdgeInsets.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    foregroundColor: AppAppearance.dark
                        ? Colors.white
                        : AppAppearance.lightAction,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Tooltip(
                    message: previous ? 'Câu trước' : 'Câu sau',
                    child: Icon(
                      previous
                          ? Icons.chevron_left_rounded
                          : Icons.chevron_right_rounded,
                      size: 24,
                    ),
                  ),
                ),
              );
            }

            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 16,
                bottom: MediaQuery.of(context).viewInsets.bottom + 16,
              ),
              child: Center(
                child: AppSurface(
                  glassSurface: true,
                  constraints: BoxConstraints(maxWidth: 760),
                  padding: EdgeInsets.fromLTRB(18, 16, 18, 16),
                  decoration: BoxDecoration(
                    color: (AppAppearance.dark
                        ? Color(0xff0b0c10)
                        : AiUiColors(false).panel),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: (AppAppearance.dark
                          ? Color(0xff242832)
                          : AiUiColors(false).border),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Color(0x66000000),
                        offset: Offset(0, 12),
                        blurRadius: 24,
                      ),
                    ],
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  AppText(
                                    'Câu sai ${reviewIndex + 1}/${wrongCards.length}',
                                    style: TextStyle(
                                      color: (AppAppearance.dark
                                          ? Color(0xff9aa4b8)
                                          : AiUiColors(false).muted),
                                      fontSize: 13,
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                  SizedBox(height: 3),
                                  AppText(
                                    realIndex >= 0
                                        ? 'Câu ${realIndex + 1}/$_total'
                                        : 'Xem lại câu sai',
                                    style: TextStyle(
                                      color: (AppAppearance.dark
                                          ? Colors.white
                                          : AppAppearance.lightText),
                                      fontSize: 22,
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (geminiFeedback.isNotEmpty) ...[
                              SizedBox(width: 8),
                              aiProviderIcon(size: 22),
                            ],
                            StudipheIconButton(
                              liquidGlass: AppAppearance.liquidGlass,
                              onPressed: () => Navigator.pop(sheetContext),
                              icon: AppIcon(
                                Icons.close_rounded,
                                color: (AppAppearance.dark
                                    ? Colors.white
                                    : AppAppearance.lightText),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 14),
                        AppText(
                          promptTitle,
                          style: TextStyle(
                            color: (AppAppearance.dark
                                ? Color(0xff9aa4b8)
                                : AiUiColors(false).muted),
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        SizedBox(height: 8),
                        AppSurface(
                          glassSurface: true,
                          width: double.infinity,
                          padding: EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: (AppAppearance.dark
                                    ? Color(0xff242832)
                                    : AiUiColors(false).border),
                              ),
                            ),
                          ),
                          child: AppText(
                            promptText.isEmpty
                                ? 'Không có nội dung'
                                : promptText,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: (AppAppearance.dark
                                  ? Colors.white
                                  : AppAppearance.lightText),
                              fontSize: promptText.length > 22 ? 24 : 30,
                              fontWeight: FontWeight.w400,
                              height: 1.15,
                            ),
                          ),
                        ),
                        SizedBox(height: 14),
                        AppText(
                          'Bạn trả lời',
                          style: TextStyle(
                            color: (AppAppearance.dark
                                ? Color(0xff9aa4b8)
                                : AiUiColors(false).muted),
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        SizedBox(height: 8),
                        this._reviewAnswerBox(
                          text: yourAnswer.isEmpty ? 'Đã bỏ qua' : yourAnswer,
                          icon: yourAnswer.isEmpty
                              ? Icons.skip_next_rounded
                              : Icons.close_rounded,
                        ),
                        SizedBox(height: 12),
                        AppText(
                          'Đáp án đúng',
                          style: TextStyle(
                            color: (AppAppearance.dark
                                ? Color(0xff9aa4b8)
                                : AiUiColors(false).muted),
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        SizedBox(height: 8),
                        this._reviewAnswerBox(
                          text: correctAnswer.isEmpty
                              ? 'Chưa có đáp án'
                              : correctAnswer,
                          icon: Icons.check_rounded,
                        ),
                        if (geminiFeedback.isNotEmpty) ...[
                          SizedBox(height: 12),
                          this._geminiReviewBox(geminiFeedback),
                        ],
                        SizedBox(height: 16),
                        Row(
                          children: [
                            reviewArrow(previous: true),
                            Spacer(),
                            this._statChip(
                              text: '${reviewIndex + 1}/${wrongCards.length}',
                            ),
                            Spacer(),
                            reviewArrow(previous: false),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _scrollToQuestion(int cardId) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final context = _questionKeys[cardId]?.currentContext;
      if (context == null) return;

      Scrollable.ensureVisible(
        context,
        duration: Duration(milliseconds: 520),
        curve: Curves.easeOutCubic,
        alignment: 0.08,
      );
    });
  }

  Future<void> _submitMultipleChoice() async {
    if (_quizCards.isEmpty) return;

    final skippedCards = <StudyCardItem>[];

    setState(() {
      for (final card in _quizCards) {
        if (!_answeredCards.contains(card.id)) {
          skippedCards.add(card);
          _answeredCards.add(card.id);
          _correctMap[card.id] = false;
          _selectedAnswerMap[card.id] = '';
        }
      }
      _finished = true;
    });

    for (final card in skippedCards) {
      await this._recordStudyResult(
        card: card,
        answerText: '',
        isCorrect: false,
      );
    }

    await this._finishStudySession();
    this._scrollToFirstWrong();
  }

  void _moveEssayPrevious() {
    if (_currentEssayIndex <= 0 || _finished) return;

    final previousIndex = _currentEssayIndex - 1;
    final previousCard = _quizCards[previousIndex];

    setState(() {
      _currentEssayIndex = previousIndex;
      _essayController.text = _selectedAnswerMap[previousCard.id] ?? '';
      _essayQuestionStartedAt = DateTime.now();
    });
    if (_listening || (_sentenceMode && previousIndex % 3 == 2)) {
      unawaited(this._playListeningAudio());
    }
  }

  Future<void> _submitEssay({bool allowEmptyAsSkip = false}) async {
    if (_quizCards.isEmpty ||
        _finished ||
        _isGeminiTextGrading ||
        _choosingEssayGrading)
      return;
    final card = _quizCards[_currentEssayIndex];
    final typed = _essayController.text.trim();

    if (typed.isEmpty && !allowEmptyAsSkip) {
      this._showMessage('Nhập câu trả lời trước');
      return;
    }

    final wasLast = _currentEssayIndex + 1 >= _quizCards.length;
    var useAi = false;
    if (wasLast && _usesGeminiTextGrading) {
      _choosingEssayGrading = true;
      final choice = await showAppDialog<bool>(
        context: context,
        builder: (dialogContext) => AppAlertDialog(
          title: const AppText('Chọn cách chấm'),
          content: const AppText(
            'Chấm thường đối chiếu với đáp án. Chấm AI đánh giá cả câu trả lời tương đương nghĩa.',
          ),
          actions: [
            Row(
              children: [
                Expanded(
                  child: AppOutlinedButton(
                    onPressed: () => Navigator.pop(dialogContext, false),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    child: const Text('Chấm thường'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: AppElevatedButton.icon(
                    onPressed: () => Navigator.pop(dialogContext, true),
                    icon: aiProviderIcon(size: 18, color: Colors.white),
                    label: const Text('Chấm AI'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      backgroundColor: AppUi.primary,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ).whenComplete(() => _choosingEssayGrading = false);
      if (!mounted || choice == null || _finished) return;
      useAi = choice;
    }
    final ok = this._isEssayAnswerCorrect(card, typed);

    setState(() {
      _answeredCards.add(card.id);
      _correctMap[card.id] = ok;
      _selectedAnswerMap[card.id] = typed;

      if (wasLast) {
        _finished = true;
        _essayController.clear();
      } else {
        _currentEssayIndex++;
        final nextCard = _quizCards[_currentEssayIndex];
        _essayController.text = _selectedAnswerMap[nextCard.id] ?? '';
        _essayQuestionStartedAt = DateTime.now();
      }
    });

    if (!_usesGeminiTextGrading) {
      await this._recordStudyResult(
        card: card,
        answerText: typed,
        isCorrect: ok,
      );
    }

    if (_finished) {
      if (_usesGeminiTextGrading) {
        if (useAi) {
          await this._finalizeTextModeWithGemini();
        } else {
          await this._recordFinalTextResults();
          await this._finishStudySession();
        }
      } else {
        await this._finishStudySession();
      }
    } else {
      final isNextListening =
          _listening || (_sentenceMode && _currentEssayIndex % 3 == 2);
      if (isNextListening) {
        Future.delayed(Duration(milliseconds: 260), () {
          if (mounted) this._playListeningAudio();
        });
      }
    }
  }

  List<String> _buildListeningChoices(StudyCardItem target) {
    final correctOptions = this._splitListeningChoiceParts(target.definition);
    final correctKeys = correctOptions
        .map(_normalizeAnswer)
        .where((e) => e.isNotEmpty)
        .toSet();
    final seenWrongKeys = <String>{};

    final wrongPool = _cards
        .where((e) => e.id != target.id)
        .expand((e) => this._splitListeningChoiceParts(e.definition))
        .where((e) {
          final key = this._normalizeAnswer(e);
          if (key.isEmpty ||
              correctKeys.contains(key) ||
              seenWrongKeys.contains(key))
            return false;
          seenWrongKeys.add(key);
          return true;
        })
        .toList();

    wrongPool.shuffle(_random);
    final targetCount = correctOptions.length >= 6
        ? correctOptions.length + 2
        : 6;
    final options = <String>[
      ...correctOptions.where((e) => e.trim().isNotEmpty),
      ...wrongPool.take(targetCount - correctOptions.length),
    ];

    while (options.length < 4) {
      options.add('Lựa chọn ${options.length + 1}');
    }

    options.shuffle(_random);
    return options;
  }

  Future<void> _playListeningAudio() async {
    if (_quizCards.isEmpty || _finished) return;

    final card = _quizCards[_currentEssayIndex];
    final pending = _listeningPlaybackFuture;
    if (pending != null) {
      try {
        await pending;
      } catch (_) {}
      if (!mounted || _finished || _quizCards[_currentEssayIndex].id != card.id)
        return;
      if (_isPlayingListeningAudio) return;
    }
    final count = _listeningPlayCounts[card.id] ?? 0;
    if (count >= 2) return;
    setState(() {
      _isPlayingListeningAudio = true;
      _listeningPlayCounts[card.id] = count + 1;
    });

    try {
      final playback = TtsAudioCache.instance.playText(
        text: card.term,
        languageCode: this._languageForCard(card).isNotEmpty
            ? this._languageForCard(card)
            : 'zh-TW',
        courseId: card.courseId,
      );
      _listeningPlaybackFuture = playback;
      await playback;
    } catch (e) {
      _listeningPlayCounts[card.id] = count;
      this._showMessage('Không phát được âm thanh');
      debugPrint('PLAY LISTENING TTS ERROR: $e');
    } finally {
      _listeningPlaybackFuture = null;
      if (mounted) setState(() => _isPlayingListeningAudio = false);
    }
  }

  Future<void> _submitListeningAnswer() async {
    if (_quizCards.isEmpty || _finished) return;

    final selected = (_selectedListeningAnswer ?? '').trim().replaceAll(
      RegExp(r'\s+'),
      ' ',
    );
    if (selected.isEmpty) {
      this._showMessage('Hãy chọn đáp án trước');
      return;
    }

    final card = _quizCards[_currentEssayIndex];
    final ok = this
        ._acceptedListeningAnswersOf(card)
        .contains(this._normalizeAnswer(selected));
    final wasLast = _currentEssayIndex + 1 >= _quizCards.length;

    setState(() {
      _answeredCards.add(card.id);
      _correctMap[card.id] = ok;
      _selectedAnswerMap[card.id] = selected;
      _finished = wasLast;
      if (!wasLast) {
        _currentEssayIndex++;
        _selectedListeningAnswer = null;
        _essayQuestionStartedAt = DateTime.now();
        _cardStartedAtMap[_quizCards[_currentEssayIndex].id] =
            _essayQuestionStartedAt;
      }
    });

    await this._recordStudyResult(
      card: card,
      answerText: selected,
      isCorrect: ok,
    );

    if (_finished) {
      await this._finishStudySession();
    } else {
      final isNextListening =
          _listening || (_sentenceMode && _currentEssayIndex % 3 == 2);
      Future.delayed(Duration(milliseconds: 220), () {
        if (mounted && isNextListening) this._playListeningAudio();
      });
    }
  }
}
