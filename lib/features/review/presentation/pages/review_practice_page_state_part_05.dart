part of flutterflashcard_main;

extension ReviewPracticePageStatePart05 on _ReviewPracticePageState {
  Future<void> _openSetupSheet() => this._restart();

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
                            glassSurface: true,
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
                            glassSurface: true,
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
                      if ((_multipleChoice ||
                              _essay ||
                              _listening ||
                              _sentenceMode) &&
                          !_matchingPairs &&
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
