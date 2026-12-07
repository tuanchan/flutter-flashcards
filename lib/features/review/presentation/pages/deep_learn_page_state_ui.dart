part of flutterflashcard_main;

extension _DeepLearnPageStateUi on _DeepLearnPageState {
  static Color get _bg => Color(0xff000000);
  static Color get _surface =>
      (AppAppearance.dark ? Color(0xff111318) : AiUiColors(false).panel);
  static Color get _surfaceDark => Color(0xff050609);
  static Color get _border =>
      (AppAppearance.dark ? Color(0xff242832) : AiUiColors(false).border);
  static Color get _borderStrong =>
      (AppAppearance.dark ? Color(0xff343b49) : AiUiColors(false).border);
  static Color get _primary => Color(0xff4257ff);
  static Color get _green => Color(0xff20d397);
  static Color get _greenLight => Color(0xff57f2bc);
  static Color get _orange => Color(0xffff6a00);
  static Color get _muted => Color(0xffa8b6d6);

  Widget _buildDeepLearnPage(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width <= 680;
    return Theme(
      data: Theme.of(context).copyWith(
        scaffoldBackgroundColor: _bg,
        colorScheme: AiUiColors(AppColors.activeIsDark).scheme,
      ),
      child: appScaffold(
        backgroundColor: _bg,
        appBar: AppAppBar(
          backgroundColor: (AppAppearance.dark
              ? Color(0xff0b0c10)
              : AiUiColors(false).panel),
          foregroundColor: (AppAppearance.dark
              ? Colors.white
              : AppAppearance.lightText),
          elevation: 0,
          toolbarHeight: 66,
          shape: Border(bottom: BorderSide(color: _border)),
          leadingWidth: compact ? 56 : 150,
          leading: AppTextButton.icon(
            onPressed: () =>
                Navigator.pop(context, {'courseId': widget.courseId}),
            icon: AppIcon(Icons.arrow_back, size: 17),
            label: compact ? SizedBox.shrink() : AppText('Trang chủ'),
            style: TextButton.styleFrom(
              foregroundColor: (AppAppearance.dark
                  ? Colors.white
                  : AppAppearance.lightText),
              textStyle: TextStyle(fontWeight: FontWeight.w400),
            ),
          ),
          title: AppText(
            'Kiểm tra',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w400),
          ),
          centerTitle: true,
          actions: [
            StudipheIconButton(
              liquidGlass: AppAppearance.liquidGlass,
              tooltip: 'Tùy chọn học',
              onPressed: () => setState(() => _settingsOpen = !_settingsOpen),
              color: _settingsOpen
                  ? Color(0xffa8a8ff)
                  : (AppAppearance.dark
                        ? Colors.white
                        : AppAppearance.lightText),
              icon: AppIcon(Icons.settings, size: 21),
            ),
            SizedBox(width: 8),
          ],
        ),
        body: Stack(
          children: [
            Positioned.fill(child: _buildLearnBody(compact)),
            if (_settingsOpen)
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: () => setState(() => _settingsOpen = false),
                ),
              ),
            if (_settingsOpen)
              Positioned(
                top: 12,
                right: compact ? 14 : 24,
                child: GestureDetector(
                  onTap: () {},
                  child: _buildSettingsPopover(compact),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildLearnBody(bool compact) {
    if (_isLoading) {
      return Center(child: CircularProgressIndicator(color: _primary));
    }
    if (_cards.isEmpty) {
      return Center(
        child: Padding(
          padding: EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppIcon(Icons.menu_book_outlined, color: _muted, size: 58),
              SizedBox(height: 16),
              AppText(
                'Cần có từ và nghĩa để bắt đầu học.',
                style: TextStyle(
                  color: (AppAppearance.dark
                      ? Colors.white
                      : AppAppearance.lightText),
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      );
    }
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        compact ? 14 : 40,
        compact ? 14 : 44,
        compact ? 14 : 40,
        compact ? 24 : 48,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 960),
          child: Column(
            children: [
              _buildProgress(),
              SizedBox(height: compact ? 16 : 26),
              if (_completed)
                _buildCompletion(compact)
              else
                _buildQuestionCard(compact),
              if (!_completed && _feedback?.correct == false)
                _buildContinueBar(compact),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProgress() {
    final progress = _total == 0
        ? 0.0
        : (_correct / _total).clamp(0.0, 1.0).toDouble();
    Widget badge(String value, Color color) => AppSurface(
      width: 38,
      height: 38,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: AppText(
        value,
        style: TextStyle(
          color: (AppAppearance.dark ? Colors.white : AppAppearance.lightText),
          fontWeight: FontWeight.w900,
        ),
      ),
    );
    return Row(
      children: [
        badge('$_correct', Color(0xff0ca579)),
        SizedBox(width: 8),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: AppSurface(
              height: 16,
              color: (AppAppearance.dark
                  ? Color(0xff303744)
                  : AiUiColors(false).panel2),
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: progress,
                child: AppSurface(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    gradient: LinearGradient(
                      colors: [Color(0xff10a57a), Color(0xff28c98f)],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        SizedBox(width: 8),
        badge(
          '$_total',
          (AppAppearance.dark ? Color(0xff303744) : AiUiColors(false).panel2),
        ),
      ],
    );
  }

  Widget _buildQuestionCard(bool compact) {
    final question = _current;
    if (question == null) return SizedBox.shrink();
    return AppSurface(
      width: double.infinity,
      constraints: BoxConstraints(minHeight: compact ? 390 : 468),
      padding: EdgeInsets.all(compact ? 18 : 30),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppText(
            question.promptLabel,
            style: TextStyle(
              color: (AppAppearance.dark
                  ? Colors.white
                  : AppAppearance.lightText),
              fontWeight: FontWeight.w900,
            ),
          ),
          SizedBox(
            height: question.type == _DeepLearnQuestionType.flashcard
                ? 12
                : (compact ? 14 : 26),
          ),
          _buildPrompt(question, compact),
          SizedBox(height: compact ? 14 : 24),
          if (_feedback != null &&
              question.type != _DeepLearnQuestionType.multipleChoice)
            _buildFeedback(_feedback!)
          else if (question.type == _DeepLearnQuestionType.multipleChoice)
            _buildMultipleChoice(question, compact)
          else if (question.type == _DeepLearnQuestionType.written)
            _buildWritten(question)
          else
            _buildFlashcardActions(question),
        ],
      ),
    );
  }

  Widget _buildPrompt(_DeepLearnQuestion question, bool compact) {
    final isFlash = question.type == _DeepLearnQuestionType.flashcard;
    return InkWell(
      onTap: isFlash
          ? () {
              if (!question.flipped) setState(() => question.flipped = true);
            }
          : null,
      borderRadius: BorderRadius.circular(10),
      child: AppSurface(
        alignment: isFlash ? Alignment.center : Alignment.centerLeft,
        constraints: BoxConstraints(
          minHeight: isFlash ? (compact ? 170 : 220) : (compact ? 72 : 118),
        ),
        child: Row(
          children: [
            Expanded(
              child: Align(
                alignment: isFlash ? Alignment.center : Alignment.centerLeft,
                child: SelectableText(
                  question.flipped ? question.answer : question.prompt,
                  textAlign: isFlash ? TextAlign.center : TextAlign.left,
                  style: TextStyle(
                    color: (AppAppearance.dark
                        ? Colors.white
                        : AppAppearance.lightText),
                    fontSize: 24,
                    height: 1.35,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            SizedBox(width: 4),
            StudipheIconButton(
              liquidGlass: AppAppearance.liquidGlass,
              tooltip: 'Phát âm từ vựng',
              onPressed: _speakVocabulary,
              icon: SvgPicture.asset(
                'assets/icon/volume-solid-full.svg',
                width: 22,
                height: 22,
                colorFilter: ColorFilter.mode(
                  (AppAppearance.dark ? Colors.white : AppAppearance.lightText),
                  BlendMode.srcIn,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMultipleChoice(_DeepLearnQuestion question, bool compact) {
    final feedback = _feedback;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText(
          feedback?.message ?? 'Chọn đáp án đúng',
          style: TextStyle(
            color: feedback == null
                ? (AppAppearance.dark ? Colors.white : AppAppearance.lightText)
                : (feedback.correct ? _greenLight : Color(0xffff8a1f)),
            fontWeight: FontWeight.w900,
          ),
        ),
        SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final oneColumn = compact || constraints.maxWidth < 620;
            final width = oneColumn
                ? constraints.maxWidth
                : (constraints.maxWidth - 16) / 2;
            return Wrap(
              spacing: 16,
              runSpacing: 16,
              children: question.choices.asMap().entries.map((entry) {
                return SizedBox(
                  width: width,
                  child: _buildChoice(question, entry.key, entry.value),
                );
              }).toList(),
            );
          },
        ),
        SizedBox(height: 22),
        Align(
          alignment: Alignment.centerRight,
          child: AppTextButton(
            onPressed: feedback == null
                ? () => _missCurrent(skipped: true)
                : null,
            child: AppText(
              'Bạn không biết?',
              style: TextStyle(
                color: Color(0xffaebcff),
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildChoice(_DeepLearnQuestion question, int index, String value) {
    final feedback = _feedback;
    final isCorrectChoice = _isChoiceCorrect(value, question.answer);
    final isPicked =
        feedback != null &&
        _normalizeAnswer(value, question.answer) ==
            _normalizeAnswer(feedback.pickedValue, question.answer);
    Color color = _borderStrong;
    double opacity = 1;
    IconData? mark;
    if (feedback != null) {
      if (isCorrectChoice) {
        color = _greenLight;
        mark = Icons.check;
      } else if (!feedback.correct && isPicked && !feedback.skipped) {
        color = _orange;
        mark = Icons.close;
      } else {
        opacity = .42;
      }
    }
    final showPinyin =
        feedback != null &&
        !feedback.correct &&
        isCorrectChoice &&
        _hasChineseTerm(question.card) &&
        question.card.pronunciation.trim().isNotEmpty;
    return Opacity(
      opacity: opacity,
      child: AppOutlinedButton(
        onPressed: feedback == null
            ? () => _submitChoice(value)
            : (!feedback.correct && isCorrectChoice ? _continueFeedback : null),
        style: OutlinedButton.styleFrom(
          minimumSize: Size.fromHeight(76),
          padding: EdgeInsets.symmetric(horizontal: 22, vertical: 12),
          foregroundColor: (AppAppearance.dark
              ? Colors.white
              : AppAppearance.lightText),
          side: BorderSide(color: color, width: 2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          alignment: Alignment.centerLeft,
        ),
        child: Row(
          children: [
            if (mark != null) ...[
              AppIcon(mark, color: color, size: 26),
              SizedBox(width: 12),
            ],
            AppText(
              '${index + 1}',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            SizedBox(width: 22),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AppText(
                    value,
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                  ),
                  if (showPinyin) ...[
                    SizedBox(height: 5),
                    AppText(
                      question.card.pronunciation.trim(),
                      style: TextStyle(
                        color: _greenLight,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWritten(_DeepLearnQuestion question) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText(
          'Đáp án của bạn',
          style: TextStyle(
            color: (AppAppearance.dark
                ? Colors.white
                : AppAppearance.lightText),
            fontWeight: FontWeight.w900,
          ),
        ),
        SizedBox(height: 10),
        TextField(
          controller: _answerController,
          autofocus: true,
          onSubmitted: (_) => _submitWritten(),
          style: TextStyle(
            color: (AppAppearance.dark
                ? Colors.white
                : AppAppearance.lightText),
            fontWeight: FontWeight.w800,
          ),
          decoration: InputDecoration(
            hintText: 'Nhập đáp án',
            hintStyle: TextStyle(color: _muted),
            filled: true,
            fillColor: AppAppearance.controlFill,
            enabledBorder: OutlineInputBorder(
              borderSide: BorderSide(color: _borderStrong, width: 2),
              borderRadius: BorderRadius.circular(8),
            ),
            focusedBorder: OutlineInputBorder(
              borderSide: BorderSide(color: _primary, width: 2),
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
        SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            AppTextButton(
              onPressed: () => _missCurrent(skipped: true),
              child: AppText(
                'Bạn không biết?',
                style: TextStyle(
                  color: Color(0xffaebcff),
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            SizedBox(width: 16),
            _primaryButton('Kiểm tra', _submitWritten),
          ],
        ),
      ],
    );
  }

  Widget _buildFlashcardActions(_DeepLearnQuestion question) {
    return Column(
      children: [
        AppText(
          question.flipped ? 'Bạn có biết đáp án này không?' : 'Bấm thẻ để lật',
          style: TextStyle(
            color: (AppAppearance.dark
                ? Colors.white
                : AppAppearance.lightText),
            fontWeight: FontWeight.w900,
          ),
        ),
        SizedBox(height: 24),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 22,
          runSpacing: 12,
          children: question.flipped
              ? [
                  AppTextButton(
                    onPressed: () => _missCurrent(skipped: true),
                    child: AppText(
                      'Không biết',
                      style: TextStyle(
                        color: Color(0xffaebcff),
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  _primaryButton('Biết', () => _passCurrent()),
                ]
              : [
                  _primaryButton(
                    'Lật thẻ',
                    () => setState(() => question.flipped = true),
                  ),
                  AppTextButton(
                    onPressed: () => _missCurrent(skipped: true),
                    child: AppText(
                      'Bạn không biết?',
                      style: TextStyle(
                        color: Color(0xffaebcff),
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
        ),
      ],
    );
  }

  Widget _buildFeedback(_DeepLearnFeedback feedback) {
    final card = _current?.card;
    final showPinyin =
        !feedback.correct &&
        card != null &&
        _hasChineseTerm(card) &&
        card.pronunciation.trim().isNotEmpty;
    return AppSurface(
      padding: EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _surfaceDark,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: feedback.correct ? _green : _orange),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText(
            feedback.correct ? feedback.message : 'Đáp án đúng',
            style: TextStyle(
              color: feedback.correct ? _greenLight : Color(0xffff8a1f),
              fontWeight: FontWeight.w900,
            ),
          ),
          SizedBox(height: 8),
          SelectableText(
            feedback.answer,
            style: TextStyle(
              color: (AppAppearance.dark
                  ? Colors.white
                  : AppAppearance.lightText),
              fontSize: 24,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (showPinyin) ...[
            SizedBox(height: 8),
            SelectableText(
              card.pronunciation.trim(),
              style: TextStyle(
                color: _greenLight,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ],
      ),
    );
  }

  bool _hasChineseTerm(StudyCardItem card) {
    return RegExp(r'[\u3400-\u9fff\uf900-\ufaff]').hasMatch(card.term);
  }

  Widget _buildContinueBar(bool compact) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        compact ? 4 : 60,
        compact ? 12 : 28,
        compact ? 4 : 60,
        0,
      ),
      child: Row(
        children: [
          Expanded(
            child: AppText(
              'Nhấn vào câu trả lời đúng hoặc nút tiếp tục.',
              style: TextStyle(
                color: Color(0xffdce3ff),
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          SizedBox(width: 18),
          _primaryButton('Tiếp tục', _continueFeedback),
        ],
      ),
    );
  }

  Widget _primaryButton(String text, VoidCallback? onPressed) {
    return AppFilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: _primary,
        foregroundColor: (AppAppearance.dark
            ? Colors.white
            : AppAppearance.lightText),
        padding: EdgeInsets.symmetric(horizontal: 22, vertical: 12),
        shape: StadiumBorder(),
      ),
      child: AppText(text, style: TextStyle(fontWeight: FontWeight.w900)),
    );
  }

  Widget _buildSettingsPopover(bool compact) {
    final question = _current;
    final starred = question != null && _starred.contains(question.card.id);
    return AppMaterial(
      color: Colors.transparent,
      child: AppSurface(
        width: compact ? MediaQuery.sizeOf(context).width - 28 : 386,
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Color(0xff080719),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Color(0xff343b5c)),
          boxShadow: [
            BoxShadow(
              color: Color(0x73000000),
              blurRadius: 48,
              offset: Offset(0, 18),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                _sideAction(Icons.shuffle, () {
                  setState(() => _queue.shuffle(_random));
                  _saveState();
                }),
                SizedBox(width: 14),
                _sideAction(
                  starred ? Icons.star : Icons.star_border,
                  _toggleStar,
                  active: starred,
                ),
                SizedBox(width: 14),
                _sideAction(
                  _correctSoundEnabled
                      ? Icons.volume_up_outlined
                      : Icons.volume_off_outlined,
                  () => unawaited(_toggleCorrectSound()),
                  active: _correctSoundEnabled,
                ),
              ],
            ),
            SizedBox(height: 16),
            AppSurface(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              decoration: BoxDecoration(
                color: _surface,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: _border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    'Loại câu hỏi',
                    style: TextStyle(
                      color: (AppAppearance.dark
                          ? Colors.white
                          : AppAppearance.lightText),
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  SizedBox(height: 14),
                  _settingToggle(
                    Icons.checklist,
                    'Trắc nghiệm',
                    _multipleChoice,
                    () => _toggleType(_DeepLearnQuestionType.multipleChoice),
                  ),
                  _settingToggle(
                    Icons.edit_outlined,
                    'Tự luận',
                    _written,
                    () => _toggleType(_DeepLearnQuestionType.written),
                  ),
                  _settingToggle(
                    Icons.style_outlined,
                    'Thẻ ghi nhớ',
                    _flashcard,
                    () => _toggleType(_DeepLearnQuestionType.flashcard),
                  ),
                ],
              ),
            ),
            SizedBox(height: 16),
            AppSurface(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: _surface,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: _border),
              ),
              child: Row(
                children: [
                  AppIcon(
                    Icons.translate_outlined,
                    color: Color(0xffdce3ff),
                    size: 20,
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: AppText(
                      'Loại ngôn ngữ',
                      style: TextStyle(
                        color: (AppAppearance.dark
                            ? Colors.white
                            : AppAppearance.lightText),
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  DropdownButtonHideUnderline(
                    child: StudipheDropdownButton<_DeepLearnLanguageMode>(
                      liquidGlass: AppAppearance.liquidGlass,
                      value: _languageMode,
                      dropdownColor: AppAppearance.controlFill,
                      style: TextStyle(
                        color: (AppAppearance.dark
                            ? Colors.white
                            : AppAppearance.lightText),
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                      borderRadius: BorderRadius.circular(8),
                      items: [
                        DropdownMenuItem(
                          value: _DeepLearnLanguageMode.both,
                          child: AppText('Cả hai'),
                        ),
                        DropdownMenuItem(
                          value: _DeepLearnLanguageMode.termOnly,
                          child: AppText('Từ vựng'),
                        ),
                        DropdownMenuItem(
                          value: _DeepLearnLanguageMode.definitionOnly,
                          child: AppText('Nghĩa'),
                        ),
                      ],
                      onChanged: (mode) {
                        if (mode != null) _setLanguageMode(mode);
                      },
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: AppOutlinedButton(
                onPressed: _reset,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppAppearance.dark
                      ? const Color(0xffdce3ff)
                      : AppAppearance.lightAction,
                  side: BorderSide(color: _borderStrong),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  padding: EdgeInsets.symmetric(vertical: 14),
                ),
                child: Text(
                  'Reset học lại',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sideAction(IconData icon, VoidCallback onTap, {bool active = false}) {
    return Expanded(
      child: AppOutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          foregroundColor: (AppAppearance.dark
              ? Colors.white
              : AppAppearance.lightText),
          backgroundColor: active ? Color(0x2e4257ff) : Colors.transparent,
          minimumSize: Size(0, 56),
          side: BorderSide(color: Color(0xffa8a8ff), width: 2),
          shape: StadiumBorder(),
        ),
        child: AppIcon(icon, size: 24),
      ),
    );
  }

  Widget _settingToggle(
    IconData icon,
    String text,
    bool value,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      child: SizedBox(
        height: 56,
        child: Row(
          children: [
            AppIcon(icon, color: Color(0xffdce3ff), size: 20),
            SizedBox(width: 12),
            Expanded(
              child: AppText(
                text,
                style: TextStyle(
                  color: (AppAppearance.dark
                      ? Colors.white
                      : AppAppearance.lightText),
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            AppSwitch(value: value, onChanged: (_) => onTap()),
          ],
        ),
      ),
    );
  }

  Widget _buildCompletion(bool compact) {
    final wrongCards = _cards
        .where((card) => _wrongMap.containsKey(card.id))
        .toList();
    final wrongCount = _wrongMap.values.fold<int>(
      0,
      (sum, count) => sum + count,
    );
    return AppSurface(
      width: double.infinity,
      constraints: BoxConstraints(minHeight: 468),
      padding: EdgeInsets.all(compact ? 22 : 30),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIcon(Icons.celebration_outlined, color: _greenLight, size: 54),
          SizedBox(height: 16),
          AppText(
            'Hoàn thành chế độ Học',
            style: TextStyle(
              color: (AppAppearance.dark
                  ? Colors.white
                  : AppAppearance.lightText),
              fontSize: compact ? 27 : 32,
              fontWeight: FontWeight.w900,
            ),
          ),
          SizedBox(height: 12),
          AppText(
            'Bạn đã học xong ${_mastered.length} thuật ngữ.',
            style: TextStyle(
              color: Color(0xffdce3ff),
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 8),
          AppText(
            'Số câu sai: $wrongCount',
            style: TextStyle(
              color: Color(0xffdce3ff),
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 18),
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: 280),
            child: wrongCards.isEmpty
                ? AppText(
                    'Không có từ sai.',
                    style: TextStyle(
                      color: _muted,
                      fontWeight: FontWeight.w800,
                    ),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    itemCount: wrongCards.length,
                    separatorBuilder: (_, __) => SizedBox(height: 10),
                    itemBuilder: (_, index) {
                      final card = wrongCards[index];
                      return AppSurface(
                        padding: EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _surfaceDark,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: _border),
                        ),
                        child: compact
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  AppText(
                                    card.term,
                                    style: TextStyle(
                                      color: (AppAppearance.dark
                                          ? Colors.white
                                          : AppAppearance.lightText),
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  SizedBox(height: 4),
                                  AppText(
                                    card.definition,
                                    style: TextStyle(color: Color(0xffdce3ff)),
                                  ),
                                ],
                              )
                            : Row(
                                children: [
                                  SizedBox(
                                    width: 220,
                                    child: AppText(
                                      card.term,
                                      style: TextStyle(
                                        color: (AppAppearance.dark
                                            ? Colors.white
                                            : AppAppearance.lightText),
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: AppText(
                                      card.definition,
                                      style: TextStyle(
                                        color: Color(0xffdce3ff),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                      );
                    },
                  ),
          ),
          SizedBox(height: 24),
          Wrap(
            spacing: 16,
            runSpacing: 12,
            children: [
              AppOutlinedButton(
                onPressed: wrongCards.isEmpty
                    ? null
                    : () => _reset(onlyCards: wrongCards),
                child: AppText('Học lại từ sai'),
              ),
              AppOutlinedButton(
                onPressed: () =>
                    Navigator.pop(context, {'courseId': widget.courseId}),
                child: AppText('Trang chủ'),
              ),
              _primaryButton('Làm lại từ đầu', _reset),
            ],
          ),
        ],
      ),
    );
  }
}
