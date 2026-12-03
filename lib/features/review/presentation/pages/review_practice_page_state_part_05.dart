part of flutterflashcard_main;

extension ReviewPracticePageStatePart05 on _ReviewPracticePageState {
  Future<void> _openSetupSheet() async {
    if (_cards.isEmpty) return;

    final initialQuestionLimit = _questionLimit.clamp(1, _cards.length).toInt();
    final questionCountController = FixedExtentScrollController(
      initialItem: initialQuestionLimit - 1,
    );

    try {
      await showAppDialog<void>(
        context: context,
        barrierColor: Colors.black.withOpacity(0.55),
        builder: (sheetContext) {
          int localLimit = initialQuestionLimit;
          bool localMc = _multipleChoice;
          bool localEssay = _essay;
          bool localListening = _listening;
          bool localMatchingPairs = _matchingPairs;
          bool localSentenceMode = _sentenceMode;
          bool localAnswerByDefinition = _answerByDefinition;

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
                        color: AppAppearance.dark
                            ? Colors.black
                            : AppAppearance.controlFill,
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
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      AppText(
                                        widget.courseTitle,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: Color(0xffa8b6d6),
                                          fontWeight: FontWeight.w400,
                                          fontSize: compactDialog ? 12 : 13,
                                        ),
                                      ),
                                      SizedBox(height: 3),
                                      AppText(
                                        'Thiết lập bài kiểm tra',
                                        maxLines: compactDialog ? 2 : 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: Color(0xffeaf1ff),
                                          fontSize: compactDialog ? 21 : 28,
                                          height: 1.15,
                                          fontWeight: FontWeight.w400,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                SizedBox(width: 8),
                                StudipheIconButton(
                                  liquidGlass: AppAppearance.liquidGlass,
                                  tooltip: 'Đóng',
                                  onPressed: () => Navigator.pop(sheetContext),
                                  style: IconButton.styleFrom(
                                    foregroundColor: Color(0xffeaf1ff),
                                    backgroundColor: Color(0x0fffffff),
                                    side: BorderSide(
                                      color: AppUi.of(context).border,
                                    ),
                                    minimumSize: Size(36, 36),
                                    padding: EdgeInsets.zero,
                                  ),
                                  icon: AppIcon(Icons.close_rounded, size: 20),
                                ),
                              ],
                            ),
                            SizedBox(height: 14),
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
                                        'Câu hỏi (1–${_cards.length})',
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
                                        max: _cards.length,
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
                            Divider(color: AppUi.of(context).border),
                            SizedBox(height: 8),
                            if (!_isBatchReview)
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
                                onPressed: () async {
                                  if (localSentenceMode) {
                                    final navigator = Navigator.of(context);
                                    navigator.pop();
                                    await navigator.push(
                                      MaterialPageRoute(
                                        builder: (_) => DeepLearnPage(
                                          courseId: widget.courseId,
                                          courseTitle: widget.courseTitle,
                                          courseLanguageCode:
                                              widget.courseLanguageCode,
                                        ),
                                      ),
                                    );
                                    return;
                                  }
                                  setState(() {
                                    _questionLimit = localLimit;
                                    _multipleChoice = localMc;
                                    _essay = localEssay;
                                    _listening = localListening;
                                    _matchingPairs = localMatchingPairs;
                                    _sentenceMode = localSentenceMode;
                                    if (!_multipleChoice &&
                                        !_essay &&
                                        !_listening &&
                                        !_matchingPairs &&
                                        !_sentenceMode) {
                                      _multipleChoice = true;
                                    }
                                    _answerByDefinition =
                                        localAnswerByDefinition;
                                  });
                                  this._saveReviewSettings();
                                  Navigator.pop(sheetContext);
                                  this._startQuiz();
                                },
                                icon: AppIcon(
                                  Icons.play_arrow_rounded,
                                  size: 18,
                                ),
                                label: AppText(
                                  'Bắt đầu làm kiểm tra',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontWeight: FontWeight.w400),
                                ),
                                style: ElevatedButton.styleFrom(
                                  elevation: 0,
                                  backgroundColor: AppUi.primary,
                                  foregroundColor: (AppAppearance.dark
                                      ? Colors.white
                                      : AppAppearance.lightText),
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 18,
                                    vertical: 15,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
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

  Widget _buildResultActivity() {
    final colors = AiUiColors.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(16, 18, 16, 100),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 460),
          child: AppResultPanel(
            child: _isGeminiTextGrading
                ? Padding(
                    padding: EdgeInsets.symmetric(vertical: 22),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        aiProviderIcon(size: 42),
                        SizedBox(height: 16),
                        AppText(
                          '${AppAi.name} đang chấm tự luận...',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: (AppAppearance.dark
                                ? Colors.white
                                : AppAppearance.lightText),
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(height: 10),
                        AppText(
                          'Kết quả sẽ hiển thị ngay tại đây',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xffa8b6d6),
                            fontSize: 14,
                          ),
                        ),
                        SizedBox(height: 20),
                        SizedBox(
                          width: 28,
                          height: 28,
                          child: CircularProgressIndicator(
                            strokeWidth: 3,
                            color: Color(0xff4257ff),
                          ),
                        ),
                      ],
                    ),
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _geminiTextResultScript.trim().isNotEmpty
                          ? aiProviderIcon(size: 42)
                          : AppIcon(
                              Icons.emoji_events_outlined,
                              color: Color(0xff4257ff),
                              size: 42,
                            ),
                      SizedBox(height: 10),
                      AppText(
                        _matchingPairs
                            ? 'Chúc mừng hoàn thành'
                            : 'Kết quả ôn tập',
                        style: TextStyle(
                          color: (AppAppearance.dark
                              ? Colors.white
                              : AppAppearance.lightText),
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: this._resultBox(
                              'Đúng',
                              '$_correct',
                              accent: AppAppearance.dark
                                  ? Color(0xff78e0a0)
                                  : Color(0xff167443),
                            ),
                          ),
                          AppSurface(
                            width: 1,
                            height: 42,
                            color: (AppAppearance.dark
                                ? Color(0xff242832)
                                : AiUiColors(false).border),
                          ),
                          Expanded(
                            child: this._resultBox(
                              'Sai',
                              '$_wrong',
                              accent: AppAppearance.dark
                                  ? Color(0xffff9caa)
                                  : Color(0xffb52c45),
                            ),
                          ),
                          AppSurface(
                            width: 1,
                            height: 42,
                            color: (AppAppearance.dark
                                ? Color(0xff242832)
                                : AiUiColors(false).border),
                          ),
                          Expanded(
                            child: this._resultBox(
                              'Tổng',
                              '$_total',
                              accent: colors.blue,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 14),
                      if (_geminiTextResultScript.trim().isNotEmpty) ...[
                        this._geminiReviewBox(_geminiTextResultScript.trim()),
                        SizedBox(height: 14),
                      ],
                      if ((_essay || _listening || _sentenceMode) &&
                          !_multipleChoice &&
                          _wrong > 0) ...[
                        SizedBox(
                          width: double.infinity,
                          child: this._solidButton(
                            text: 'Xem lại câu sai',
                            icon: Icons.fact_check_rounded,
                            showIcon: false,
                            color: Color(0xff4257ff),
                            onTap: this._openWrongReviewFromResult,
                          ),
                        ),
                        SizedBox(height: 12),
                        if (_essay && !_listening && !_sentenceMode) ...[
                          SizedBox(
                            width: double.infinity,
                            child: this._solidButton(
                              text: 'Ôn lại câu sai',
                              icon: Icons.replay_rounded,
                              showIcon: false,
                              color: (AppAppearance.dark
                                  ? Color(0xff171c28)
                                  : AiUiColors(false).panel2),
                              onTap: () {
                                this._startWrongEssayReview();
                              },
                            ),
                          ),
                          SizedBox(height: 12),
                        ],
                      ],
                      Row(
                        children: [
                          Expanded(
                            child: this._resultActionButton(
                              text: 'Thoát',
                              icon: Icons.logout_rounded,
                              onTap: () {
                                Navigator.pop(context, {
                                  'courseId': widget.courseId,
                                });
                              },
                            ),
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: this._resultActionButton(
                              text: 'Ôn lại',
                              icon: Icons.refresh_rounded,
                              primary: true,
                              onTap: () {
                                this._restart();
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _resultActionButton({
    required String text,
    required IconData icon,
    required VoidCallback onTap,
    bool primary = false,
  }) {
    final colors = AiUiColors.of(context);
    final foreground = primary && AppAppearance.liquidGlass
        ? Colors.white
        : (primary ? colors.blue : colors.text);
    if (AppAppearance.liquidGlass) {
      return StudipheGlassButton(
        onTap: onTap,
        height: 48,
        quality: glass.GlassQuality.standard,
        shape: glass.LiquidRoundedSuperellipse(borderRadius: 12),
        color: primary
            ? AppUi.primary.withValues(alpha: .88)
            : colors.panel.withValues(alpha: .28),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: foreground),
            SizedBox(width: 7),
            Text(
              text,
              style: TextStyle(color: foreground, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      );
    }
    return AppOutlinedButton.icon(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        foregroundColor: foreground,
        minimumSize: Size(0, 48),
      ),
      icon: Icon(icon, color: foreground, size: 18),
      label: Text(text, style: TextStyle(color: foreground)),
    );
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

  Widget _questionCountSpinner({
    required FixedExtentScrollController controller,
    required int value,
    required int min,
    required int max,
    required ValueChanged<int> onChanged,
  }) {
    return AppQuestionCountPicker(
      controller: controller,
      value: value,
      min: min,
      max: max,
      onChanged: onChanged,
    );
  }
}
