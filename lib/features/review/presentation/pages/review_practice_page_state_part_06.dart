part of flutterflashcard_main;

extension ReviewPracticePageStatePart06 on _ReviewPracticePageState {
  Widget _buildReviewStandardHeader(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width <= 680;
    final sideWidth = compact ? 56.0 : 150.0;
    return AppSurface(
      glassSurface: true,
      width: double.infinity,
      height: 66,
      decoration: BoxDecoration(
        color: (AppAppearance.dark ? Color(0xff0b0c10) : Colors.transparent),
        border: Border(
          bottom: BorderSide(
            color: (AppAppearance.dark
                ? Color(0xff242832)
                : AiUiColors(false).border),
          ),
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: sideWidth,
            child: AppTextButton.icon(
              onPressed: () =>
                  Navigator.pop(context, {'courseId': widget.courseId}),
              icon: AppIcon(Icons.arrow_back, size: 17),
              label: compact ? SizedBox.shrink() : AppText('Trang chủ'),
              style: TextButton.styleFrom(
                foregroundColor: (AppAppearance.dark
                    ? Colors.white
                    : AppAppearance.lightText),
                padding: EdgeInsets.symmetric(horizontal: 12),
                textStyle: TextStyle(fontWeight: FontWeight.w400),
              ),
            ),
          ),
          Expanded(
            child: AppText(
              'KIỂM TRA',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: (AppAppearance.dark
                    ? Colors.white
                    : AppAppearance.lightText),
                fontSize: 17,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
          SizedBox(
            width: sideWidth,
            child: Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: EdgeInsets.only(right: 8),
                child: StudipheIconButton(
                  liquidGlass: AppAppearance.liquidGlass,
                  tooltip: 'Tùy chọn kiểm tra',
                  onPressed: this._openSetupSheet,
                  color: (AppAppearance.dark
                      ? Colors.white
                      : AppAppearance.lightText),
                  icon: AppIcon(Icons.settings, size: 21),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _switchTile({
    required String text,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onChanged(!value),
              child: AppText(
                text,
                style: TextStyle(
                  color: AppUi.of(context).text,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
            ),
          ),
          AppSwitch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }

  Widget _solidButton({
    required String text,
    required IconData icon,
    bool showIcon = true,
    required Color color,
    required VoidCallback onTap,
  }) {
    final style = FilledButton.styleFrom(
      backgroundColor: color,
      foregroundColor: Colors.white,
      minimumSize: Size(0, 50),
      padding: EdgeInsets.symmetric(horizontal: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
    final label = Text(
      text,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
    );
    return showIcon
        ? AppFilledButton.icon(
            onPressed: onTap,
            style: style,
            icon: Icon(icon, color: Colors.white, size: 20),
            label: label,
          )
        : AppFilledButton(onPressed: onTap, style: style, child: label);
  }

  Widget _outlineButton({
    required String text,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AppSurface(
        glassSurface: true,
        height: 50,
        padding: EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: (AppAppearance.dark
              ? Color(0xff171c28)
              : AiUiColors(false).panel2),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: (AppAppearance.dark
                ? Color(0xff343b49)
                : AiUiColors(false).border),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AppIcon(
              icon,
              color: (AppAppearance.dark
                  ? Colors.white
                  : AppAppearance.lightText),
              size: 20,
            ),
            if (text.trim().isNotEmpty) ...[
              SizedBox(width: 7),
              Flexible(
                child: AppText(
                  text,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: (AppAppearance.dark
                        ? Colors.white
                        : AppAppearance.lightText),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _reviewAnswerBox({required String text, required IconData icon}) {
    return AppSurface(
      glassSurface: true,
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(
        color: (AppAppearance.dark
            ? Color(0xff111318)
            : AiUiColors(false).panel),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: (AppAppearance.dark
              ? Color(0xff242832)
              : AiUiColors(false).border),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIcon(
            icon,
            color: (AppAppearance.dark
                ? Colors.white
                : AppAppearance.lightText),
            size: 22,
          ),
          SizedBox(width: 10),
          Expanded(
            child: AppText(
              text,
              style: TextStyle(
                color: (AppAppearance.dark
                    ? Colors.white
                    : AppAppearance.lightText),
                fontSize: 18,
                fontWeight: FontWeight.w400,
                height: 1.25,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _geminiReviewBox(String text) {
    return AppSurface(
      glassSurface: true,
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(
        color: (AppAppearance.dark
            ? Color(0xff111318)
            : AiUiColors(false).panel),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: (AppAppearance.dark
              ? Color(0xff242832)
              : AiUiColors(false).border),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          aiProviderIcon(size: 21),
          SizedBox(width: 10),
          Expanded(
            child: AppText(
              text,
              style: TextStyle(
                color: (AppAppearance.dark
                    ? Colors.white
                    : AppAppearance.lightText),
                fontSize: 15,
                fontWeight: FontWeight.w400,
                height: 1.28,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _resultBox(String title, String value, {Color? accent}) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: [
          AppText(
            value,
            style: TextStyle(
              color:
                  accent ??
                  (AppAppearance.dark ? Colors.white : AppAppearance.lightText),
              fontSize: 22,
              fontWeight: FontWeight.w400,
            ),
          ),
          AppText(
            title,
            style: TextStyle(
              color: (AppAppearance.dark
                  ? Color(0xff9aa4b8)
                  : AiUiColors(false).muted),
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }

  Widget _statChip({required String text}) {
    return AppText(
      text,
      style: TextStyle(
        color: (AppAppearance.dark
            ? Color(0xff9aa4b8)
            : AiUiColors(false).muted),
        fontWeight: FontWeight.w400,
        fontSize: 14,
      ),
    );
  }

  Widget _buildQuestionCard(
    StudyCardItem card,
    int index, {
    bool reviewing = false,
  }) {
    final answered = _answeredCards.contains(card.id);
    final selected = _selectedAnswerMap[card.id];
    final correctAnswer = this._optionLabelOf(card);
    final isCorrect = _correctMap[card.id] == true;
    final choices = _choiceMap[card.id] ?? <String>[];

    return AppSurface(
      key: reviewing ? null : _questionKeys[card.id],
      glassSurface: true,
      margin: EdgeInsets.only(bottom: 16),
      padding: EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: (AppAppearance.dark
            ? Color(0xff111318)
            : AiUiColors(false).panel),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: reviewing
              ? (isCorrect ? const Color(0xff168445) : Colors.red)
              : (AppAppearance.dark
                    ? Color(0xff242832)
                    : AiUiColors(false).border),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (reviewing) ...[
            Text(
              isCorrect ? 'Đúng' : 'Sai',
              style: TextStyle(
                color: isCorrect ? const Color(0xff168445) : Colors.red,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
          ],
          Row(
            children: [
              AppText(
                _answerByDefinition ? 'Thuật ngữ' : 'Định nghĩa',
                style: TextStyle(
                  color: (AppAppearance.dark
                      ? Color(0xff9aa4b8)
                      : AiUiColors(false).muted),
                  fontWeight: FontWeight.w400,
                  fontSize: 13,
                ),
              ),
              Spacer(),
              AppText(
                '${index + 1} / $_total',
                style: TextStyle(
                  color: (AppAppearance.dark
                      ? Color(0xff9aa4b8)
                      : AiUiColors(false).muted),
                  fontWeight: FontWeight.w400,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          SizedBox(height: 18),
          Center(
            child: AppText(
              this._promptOf(card),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: (AppAppearance.dark
                    ? Colors.white
                    : AppAppearance.lightText),
                fontSize: this._promptOf(card).length > 28 ? 24 : 32,
                fontWeight: FontWeight.w400,
                height: 1.25,
              ),
            ),
          ),
          if (this._subPromptOf(card).trim().isNotEmpty) ...[
            SizedBox(height: 6),
            Center(
              child: AppText(
                this._subPromptOf(card),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: (AppAppearance.dark
                      ? Color(0xff9aa4b8)
                      : AiUiColors(false).muted),
                  fontSize: 15,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          ],
          SizedBox(height: 16),
          AppText(
            'Chọn đáp án đúng',
            style: TextStyle(
              color: (AppAppearance.dark
                  ? Colors.white
                  : AppAppearance.lightText),
              fontWeight: FontWeight.w400,
              fontSize: 15,
            ),
          ),
          SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final twoCols = constraints.maxWidth >= 340;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: choices.asMap().entries.map((entry) {
                  final choice = entry.value;
                  final isSelected = selected == choice;
                  final isCorrectChoice =
                      this._normalizeAnswer(choice) ==
                      this._normalizeAnswer(correctAnswer);
                  Color bg = Colors.transparent;
                  final highlighted =
                      (_finished && isCorrectChoice) || isSelected;
                  final answerInk = highlighted
                      ? Colors.white
                      : AppAppearance.dark
                      ? Colors.white
                      : AppAppearance.lightText;
                  Color choiceBorder = (AppAppearance.dark
                      ? Color(0xff343b49)
                      : AiUiColors(false).border);
                  if (_finished && isCorrectChoice) {
                    bg = const Color(0xff168445);
                    choiceBorder = bg;
                  }
                  if (_finished && isSelected && !isCorrectChoice) {
                    bg = const Color(0xffc7354d);
                    choiceBorder = bg;
                  }
                  if (!_finished && isSelected) {
                    bg = AppUi.primary;
                    choiceBorder = bg;
                  }

                  return SizedBox(
                    width: twoCols
                        ? (constraints.maxWidth - 10) / 2
                        : constraints.maxWidth,
                    child: GestureDetector(
                      onTap: (answered || _finished)
                          ? null
                          : () => this._answerCard(card, choice),
                      child: AppReviewAnimatedSurface(
                        glassSurface: !highlighted,
                        duration: Duration(milliseconds: 160),
                        constraints: BoxConstraints(minHeight: 52),
                        padding: EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: choiceBorder,
                            width: isSelected ? 2 : 1.5,
                          ),
                        ),
                        child: Row(
                          children: [
                            if (_finished && isCorrectChoice)
                              Icon(
                                Icons.check_rounded,
                                color: answerInk,
                                size: 25,
                              )
                            else if (_finished && isSelected)
                              Icon(
                                Icons.close_rounded,
                                color: answerInk,
                                size: 25,
                              )
                            else
                              SizedBox(
                                width: 25,
                                child: Text(
                                  '${entry.key + 1}',
                                  style: TextStyle(
                                    color: answerInk,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              ),
                            SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                choice,
                                textAlign: TextAlign.left,
                                style: TextStyle(
                                  color: answerInk,
                                  fontWeight: highlighted
                                      ? FontWeight.w700
                                      : FontWeight.w400,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
          SizedBox(height: 12),
          Center(
            child: AppTextButton(
              onPressed: (answered || _finished)
                  ? null
                  : () => this._skipCard(card),
              child: AppText(
                _finished && answered && !isCorrect
                    ? 'Đáp án: $correctAnswer'
                    : 'Bạn không biết?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xffaebcff),
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
