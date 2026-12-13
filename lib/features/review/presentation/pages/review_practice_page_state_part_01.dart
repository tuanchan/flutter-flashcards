part of flutterflashcard_main;

extension ReviewPracticePageStatePart01 on _ReviewPracticePageState {
  Widget _buildReviewPracticePagePage(BuildContext context) {
    if (_isLoading) {
      return appScaffold(
        backgroundColor: Colors.black,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_cards.isEmpty) {
      return appScaffold(
        backgroundColor: Colors.black,
        appBar: AppAppBar(
          backgroundColor: Colors.black,
          foregroundColor: (AppAppearance.dark
              ? Colors.white
              : AppAppearance.lightText),
          title: AppText('Ôn tập'),
        ),
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: AppText(
              widget.dueOnly
                  ? 'Hôm nay chưa có thẻ đến hạn để ôn tập'
                  : 'Học phần này chưa có thẻ để ôn tập',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: (AppAppearance.dark
                    ? Colors.white
                    : AppAppearance.lightText),
                fontWeight: FontWeight.w400,
                fontSize: 18,
              ),
            ),
          ),
        ),
      );
    }

    return appScaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            Column(
              children: [
                this._buildReviewStandardHeader(context),
                Expanded(
                  child: _finished
                      ? this._buildResultActivity()
                      : _isGeneratingSentenceQuiz
                      ? this._buildSentenceGeneratingMode()
                      : (_isGeminiTextGrading
                            ? this._buildGeminiTextGradingMode()
                            : (_showSetup || _quizCards.isEmpty
                                  ? Center(
                                      child: Padding(
                                        padding: EdgeInsets.all(22),
                                        child: AppSurface(
                                          glassSurface: true,
                                          constraints: BoxConstraints(
                                            maxWidth: 460,
                                          ),
                                          padding: EdgeInsets.all(22),
                                          decoration: BoxDecoration(
                                            color: AppColors.activeIsDark
                                                ? AppColors.panel
                                                : (AppAppearance.dark
                                                      ? Colors.white
                                                      : AppAppearance
                                                            .lightText),
                                            borderRadius: BorderRadius.circular(
                                              24,
                                            ),
                                            border: Border.all(
                                              color: AppColors.border,
                                              width: 1.5,
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: AppColors.border,
                                                offset: Offset(0, 7),
                                                blurRadius: 0,
                                              ),
                                            ],
                                          ),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              AppIcon(
                                                Icons.school_outlined,
                                                color: AppColors.border,
                                                size: 56,
                                              ),
                                              SizedBox(height: 12),
                                              AppText(
                                                'Sẵn sàng ôn tập',
                                                style: TextStyle(
                                                  color: AppColors.text,
                                                  fontSize: 24,
                                                  fontWeight: FontWeight.w400,
                                                ),
                                              ),
                                              SizedBox(height: 8),
                                              AppText(
                                                'Có ${_cards.length} thẻ. Chọn kiểu câu hỏi rồi bắt đầu.',
                                                textAlign: TextAlign.center,
                                                style: TextStyle(
                                                  color: AppColors.muted,
                                                  fontWeight: FontWeight.w400,
                                                  height: 1.35,
                                                ),
                                              ),
                                              SizedBox(height: 20),
                                              this._solidButton(
                                                text: 'Thiết lập ôn tập',
                                                icon: Icons.tune_rounded,
                                                color: Color(0xff4257ff),
                                                onTap: this._openSetupSheet,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    )
                                  : _listening
                                  ? this._buildListeningMode()
                                  : _matchingPairs
                                  ? this._buildMatchingPairsMode()
                                  : _sentenceMode
                                  ? (_currentEssayIndex % 3 == 0
                                        ? this._buildSingleCardMultipleChoiceMode()
                                        : (_currentEssayIndex % 3 == 1
                                              ? this._buildEssayMode()
                                              : this._buildListeningMode()))
                                  : ((_essay || _sentenceMode) &&
                                            !_multipleChoice
                                        ? this._buildEssayMode()
                                        : this._buildMultipleChoiceMode()))),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ─── Pronunciation helpers ────────────────────────────────────────────────────

  Future<void> _loadCards() async {
    try {
      await this._loadReviewSettings();
      final db = await AppDatabase.instance.database;

      List<Map<String, Object?>> rows;

      if (widget.courseIds != null && widget.courseIds!.isNotEmpty) {
        final ids = widget.courseIds!.toSet().toList();
        final placeholders = List.filled(ids.length, '?').join(',');
        rows = await db.rawQuery('''
          SELECT ca.* FROM cards ca
          INNER JOIN courses c ON c.id = ca.courseId
          WHERE ca.courseId IN ($placeholders)
            AND ca.deletedAt IS NULL AND ca.isHidden = 0
            AND c.deletedAt IS NULL
          ORDER BY ca.courseId, ca.position, ca.id
        ''', ids);
        final languageRows = await db.query(
          'courses',
          columns: ['id', 'languageCode'],
          where: 'id IN ($placeholders)',
          whereArgs: ids,
        );
        _courseLanguages.clear();
        for (final row in languageRows) {
          _courseLanguages[row['id'] as int] =
              row['languageCode'] as String? ?? '';
        }
      } else if (widget.cardIds != null && widget.cardIds!.isNotEmpty) {
        final placeholders = List.filled(widget.cardIds!.length, '?').join(',');
        rows = await db.rawQuery(
          '''
          SELECT * FROM cards
          WHERE courseId = ?
            AND deletedAt IS NULL
            AND isHidden = 0
            AND id IN ($placeholders)
          ORDER BY position ASC, id ASC
          ''',
          [widget.courseId, ...widget.cardIds!],
        );
      } else if (widget.dueOnly) {
        // Load due cards across all courses
        final now = DateTime.now();
        final tomorrowStart = DateTime(
          now.year,
          now.month,
          now.day,
        ).add(Duration(days: 1));
        rows = await db.rawQuery(
          '''
          SELECT ca.* FROM cards ca
          INNER JOIN courses c ON c.id = ca.courseId
          INNER JOIN review_states rs ON rs.cardId = ca.id
          WHERE ca.deletedAt IS NULL
            AND ca.isHidden = 0
            AND c.deletedAt IS NULL
            AND COALESCE(rs.repetitionCount, 0) > 0
            AND rs.nextReviewAt IS NOT NULL
            AND rs.nextReviewAt < ?
          ORDER BY rs.nextReviewAt ASC, ca.position ASC, ca.id ASC
        ''',
          [tomorrowStart.toIso8601String()],
        );
      } else {
        rows = await db.query(
          'cards',
          where: 'courseId = ? AND deletedAt IS NULL AND isHidden = 0',
          whereArgs: [widget.courseId],
          orderBy: 'position ASC, id ASC',
        );
      }

      if (!mounted) return;

      // Apply presetMode if specified
      if (widget.presetMode != null) {
        setState(() {
          _multipleChoice = widget.presetMode == 'multipleChoice';
          _essay = widget.presetMode == 'essay';
          _listening = widget.presetMode == 'listening';
          _matchingPairs = widget.presetMode == 'matchingPairs';
          _sentenceMode = widget.presetMode == 'sentence';
          if (!_multipleChoice &&
              !_essay &&
              !_listening &&
              !_matchingPairs &&
              !_sentenceMode) {
            _multipleChoice = true;
          }
        });
      }

      setState(() {
        _cards = rows.map((e) => StudyCardItem.fromMap(e)).toList();
        _questionLimit = _cards.isEmpty
            ? 0
            : (_questionLimit <= 0
                  ? _cards.length
                  : _questionLimit.clamp(1, _cards.length).toInt());
        _isLoading = false;
      });

      if (_cards.isNotEmpty) {
        if (widget.presetMode != null) {
          // Auto-start quiz with preset mode
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) this._startQuiz();
          });
        } else {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) this._startQuiz();
          });
        }
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      this._showMessage('Không tải được thẻ ôn tập');
      debugPrint('LOAD REVIEW CARDS ERROR: $e');
    }
  }

  Future<void> _loadReviewSettings() async {
    final savedMultipleChoice = await AppSettingsStore.getBool(
      'review.multipleChoice',
    );
    final savedEssay = await AppSettingsStore.getBool('review.essay');
    final savedListening = await AppSettingsStore.getBool('review.listening');
    final savedMatchingPairs = await AppSettingsStore.getBool(
      'review.matchingPairs',
    );
    final savedSentenceMode = await AppSettingsStore.getBool(
      'review.sentenceMode',
    );
    final savedAnswerByDefinition = await AppSettingsStore.getBool(
      'review.answerByDefinition',
    );
    final savedQuestionLimit = await AppSettingsStore.getInt(
      'review.questionLimit',
    );

    if (!mounted) return;

    setState(() {
      _multipleChoice = savedMultipleChoice ?? _multipleChoice;
      _essay = savedEssay ?? _essay;
      _listening = savedListening ?? _listening;
      _matchingPairs = savedMatchingPairs ?? _matchingPairs;
      _sentenceMode = !_isBatchReview && (savedSentenceMode ?? _sentenceMode);

      final activeModes = [
        _multipleChoice,
        _essay,
        _listening,
        _matchingPairs,
        _sentenceMode,
      ].where((e) => e).length;
      if (activeModes == 0) {
        _multipleChoice = true;
      }
      if (activeModes > 1) {
        _essay = false;
        _listening = false;
        _matchingPairs = false;
        _sentenceMode = false;
        _multipleChoice = true;
      }

      _answerByDefinition = savedAnswerByDefinition ?? _answerByDefinition;
      if (savedQuestionLimit != null && savedQuestionLimit > 0) {
        _questionLimit = savedQuestionLimit;
      }
    });
  }

  Future<void> _saveReviewSettings() async {
    await Future.wait([
      AppSettingsStore.setBool('review.multipleChoice', _multipleChoice),
      AppSettingsStore.setBool('review.essay', _essay),
      AppSettingsStore.setBool('review.listening', _listening),
      AppSettingsStore.setBool('review.matchingPairs', _matchingPairs),
      AppSettingsStore.setBool('review.sentenceMode', _sentenceMode),
      AppSettingsStore.setBool(
        'review.answerByDefinition',
        _answerByDefinition,
      ),
      AppSettingsStore.setInt('review.questionLimit', _questionLimit),
    ]);
  }

  Future<void> _startStudySession({
    required String mode,
    required int totalCards,
  }) async {
    await this._finishStudySession();

    final db = await AppDatabase.instance.database;
    final now = DateTime.now();
    _sessionStartedAt = now;

    _studySessionIdsByCourse.clear();
    final counts = <int, int>{};
    for (final card in _quizCards) {
      final owner = _isBatchReview ? card.courseId : widget.courseId;
      counts.update(owner, (value) => value + 1, ifAbsent: () => 1);
    }
    if (counts.isEmpty) counts[widget.courseId] = totalCards;
    await db.transaction((txn) async {
      for (final entry in counts.entries) {
        _studySessionIdsByCourse[entry.key] = await txn
            .insert('study_sessions', {
              'courseId': entry.key,
              'mode': mode,
              'totalCards': entry.value,
              'correctCount': 0,
              'wrongCount': 0,
              'startedAt': now.toIso8601String(),
              'endedAt': null,
            });
      }
    });
    _studySessionId = _studySessionIdsByCourse.values.first;

    _studySessionFinished = false;
    _recordedResultCardIds.clear();
    _cardStartedAtMap
      ..clear()
      ..addEntries(_quizCards.map((card) => MapEntry(card.id, now)));
  }
}
