part of flutterflashcard_main;

extension FlashCardsPageStatePart06 on _FlashCardsPageState {
  Widget buildCardFace({
    required String label,
    required String mainText,
    required String subText,
    required bool isBack,
    required bool isStarred,
    bool showLabelChip = true,
  }) {
    return AppSurface(
      glassSurface: false,
      glassQuality: glass.GlassQuality.minimal,
      width: double.infinity,
      height: double.infinity,
      decoration: BoxDecoration(
        color: Color(0xff000000),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Color(0x8cffffff), width: 0.75),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Column(
          children: [
            SizedBox(
              height: 44,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    if (showLabelChip)
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 7,
                        ),
                        child: AppText(
                          label,
                          style: TextStyle(
                            color: Color(0xff8f96aa),
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    Spacer(),
                    this.buildCardIcon(Icons.edit, openEditCardDialog),
                    this.buildCardIcon(
                      Icons.volume_up_outlined,
                      playCurrentCardAudio,
                    ),
                    this.buildCardIcon(Icons.mic_none, openMicOverlay),
                    this.buildGeminiCardIcon(openGeminiExampleDialog),
                    this.buildCardIcon(
                      isStarred ? Icons.star : Icons.star_border,
                      toggleStar,
                      active: isStarred,
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 24),
                  child: this.buildAdaptiveCardText(
                    mainText.isEmpty ? "Chưa có thẻ" : mainText,
                  ),
                ),
              ),
            ),
            !isBack || subText.trim().isEmpty
                ? SizedBox(height: 48)
                : AppSurface(
                    height: 56,
                    alignment: Alignment.center,
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    child: AppText(
                      subText,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Color(0xffb8bfd2),
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
          ],
        ),
      ),
    );
  }

  Widget buildAdaptiveCardText(String value) {
    final displayText = value.trim();

    return LayoutBuilder(
      builder: (context, constraints) {
        final words = displayText
            .split(RegExp(r'\s+'))
            .where((word) => word.isNotEmpty)
            .toList(growable: false);
        final baseFontSize = displayText.length > 100
            ? 25.0
            : displayText.length > 70
            ? 29.0
            : displayText.length > 40
            ? 33.0
            : displayText.length > 22
            ? 38.0
            : 44.0;
        final availableWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 320.0;

        double longestWordWidth = 0;
        for (final word in words) {
          final painter = TextPainter(
            text: TextSpan(
              text: word,
              style: TextStyle(
                fontSize: baseFontSize,
                fontWeight: FontWeight.w500,
                fontFamily: 'Segoe UI',
              ),
            ),
            maxLines: 1,
            textDirection: Directionality.of(context),
          )..layout();
          longestWordWidth = math.max(longestWordWidth, painter.width);
        }

        final wordFitScale = longestWordWidth > availableWidth
            ? availableWidth / longestWordWidth
            : 1.0;
        final fontSize = math.max(18.0, baseFontSize * wordFitScale * 0.97);
        final textStyle = TextStyle(
          color: Color(0xffeef0f7),
          fontSize: fontSize,
          height: 1.12,
          fontWeight: FontWeight.w500,
          fontFamily: 'Segoe UI',
        );

        return Semantics(
          label: displayText,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.center,
            child: SizedBox(
              width: availableWidth,
              child: Wrap(
                alignment: WrapAlignment.center,
                runAlignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: fontSize * 0.24,
                runSpacing: fontSize * 0.12,
                children: [
                  for (final word in words)
                    AppText(
                      word,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.visible,
                      textAlign: TextAlign.center,
                      style: textStyle,
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget buildCardIcon(
    IconData icon,
    VoidCallback onTap, {
    bool active = false,
  }) {
    return AppMaterial(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        hoverColor: Color(0x14ffffff),
        splashColor: Color(0x1fffffff),
        child: AppSurface(
          width: 34,
          height: 30,
          alignment: Alignment.center,
          child: AppIcon(
            icon,
            size: 18,
            color: active ? Color(0xffffd166) : Color(0xffcfcfe8),
          ),
        ),
      ),
    );
  }

  Widget buildGeminiCardIcon(VoidCallback onTap) {
    return AppMaterial(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        hoverColor: Color(0x14ffffff),
        splashColor: Color(0x1fffffff),
        child: AppSurface(
          width: 34,
          height: 30,
          alignment: Alignment.center,
          child: aiProviderIcon(size: 18),
        ),
      ),
    );
  }

  Widget buildVocabularyTableView() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isPhoneTable = constraints.maxWidth < 700;
        final tableWidth = isPhoneTable
            ? math.max(constraints.maxWidth - 36, 260).toDouble()
            : math.max(constraints.maxWidth - 46, 1000).toDouble();
        const indexWidth = 64.0;
        const actionWidth = 72.0;
        final remaining = tableWidth - indexWidth - actionWidth;
        final termWidth = isPhoneTable ? remaining : remaining * 0.27;
        final definitionWidth = isPhoneTable ? 0.0 : remaining * 0.51;
        final pronunciationWidth = isPhoneTable ? 0.0 : remaining * 0.22;

        Widget tableCell({
          required double width,
          required Widget child,
          Color color = const Color(0xff0b0c0f),
          Alignment alignment = Alignment.centerLeft,
          EdgeInsets padding = const EdgeInsets.symmetric(horizontal: 9),
          bool rightBorder = true,
        }) {
          return AppSurface(
            width: width,
            height: 38,
            alignment: alignment,
            padding: padding,
            decoration: BoxDecoration(
              color: AppAppearance.liquidGlass && AppAppearance.neutral(color)
                  ? color.withValues(alpha: .30)
                  : color,
              border: Border(
                right: rightBorder
                    ? BorderSide(color: Color(0xff1f2026))
                    : BorderSide.none,
                bottom: BorderSide(color: Color(0xff1f2026)),
              ),
            ),
            child: child,
          );
        }

        Widget headerCell({
          required double width,
          required Widget child,
          Alignment alignment = Alignment.centerLeft,
          bool rightBorder = true,
        }) {
          return AppSurface(
            width: width,
            height: 40,
            alignment: alignment,
            padding: EdgeInsets.symmetric(horizontal: 9),
            decoration: BoxDecoration(
              color: const Color(
                0xff0f1117,
              ).withValues(alpha: AppAppearance.liquidGlass ? .40 : 1),
              border: Border(
                right: rightBorder
                    ? BorderSide(color: Color(0xff1f2026))
                    : BorderSide.none,
                bottom: BorderSide(color: Color(0xff1f2026)),
              ),
            ),
            child: child,
          );
        }

        final rows = visibleOrder
            .where((index) => index >= 0 && index < allCards.length)
            .map((index) => allCards[index])
            .toList();

        return AppSurface(
          color: Color(0xff0b0c0f),
          padding: EdgeInsets.fromLTRB(18, 18, isPhoneTable ? 18 : 28, 24),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: AppSurface(
              glassSurface: true,
              decoration: BoxDecoration(
                color: Color(0xff000000),
                border: Border.all(color: Color(0xff1f2026)),
                borderRadius: BorderRadius.circular(10),
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: isPhoneTable
                    ? NeverScrollableScrollPhysics()
                    : ClampingScrollPhysics(),
                child: SizedBox(
                  width: tableWidth,
                  height: constraints.maxHeight - 42,
                  child: Column(
                    children: [
                      Row(
                        children: [
                          headerCell(
                            width: indexWidth,
                            child: SizedBox.shrink(),
                            alignment: Alignment.center,
                          ),
                          headerCell(
                            width: actionWidth,
                            child: SizedBox.shrink(),
                            alignment: Alignment.center,
                          ),
                          headerCell(
                            width: termWidth,
                            child: AppText(
                              'Từ mới',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          if (!isPhoneTable) ...[
                            headerCell(
                              width: definitionWidth,
                              child: Row(
                                children: [
                                  Expanded(
                                    child: AppText(
                                      'Định nghĩa',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  StudipheIconButton(
                                    liquidGlass: AppAppearance.liquidGlass,
                                    tooltip: tableDefinitionVisible
                                        ? 'Ẩn định nghĩa'
                                        : 'Hiện định nghĩa',
                                    onPressed: () {
                                      setState(() {
                                        tableDefinitionVisible =
                                            !tableDefinitionVisible;
                                      });
                                    },
                                    icon: AppIcon(
                                      tableDefinitionVisible
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                      color: Color(0xffcbd5e1),
                                      size: 18,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            headerCell(
                              width: pronunciationWidth,
                              rightBorder: false,
                              child: AppText(
                                'Phiên âm',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      Expanded(
                        child: rows.isEmpty
                            ? Center(
                                child: AppText(
                                  'Chưa có từ vựng để hiển thị.',
                                  style: TextStyle(
                                    color: Color(0xffa8b6d6),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              )
                            : ListView.builder(
                                itemCount: rows.length,
                                itemExtent: 38,
                                itemBuilder: (context, rowIndex) {
                                  final card = rows[rowIndex];
                                  final selected = selectedVocabRow == rowIndex;
                                  final rowColor = selected
                                      ? Color(0xff123dff)
                                      : Color(0xff0b0c0f);
                                  final indexColor = selected
                                      ? Color(0xff123dff)
                                      : Color(0xff0f1117);

                                  void selectRow() {
                                    setState(() {
                                      selectedVocabRow = rowIndex;
                                      currentPos = rowIndex;
                                      isFlipped = false;
                                    });
                                  }

                                  return InkWell(
                                    onTap: selectRow,
                                    child: Row(
                                      children: [
                                        tableCell(
                                          width: indexWidth,
                                          color: indexColor,
                                          alignment: Alignment.center,
                                          child: AppText(
                                            '${rowIndex + 1}',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                        tableCell(
                                          width: actionWidth,
                                          color: rowColor,
                                          alignment: Alignment.center,
                                          padding: EdgeInsets.zero,
                                          child: StudipheIconButton(
                                            liquidGlass:
                                                AppAppearance.liquidGlass,
                                            tooltip: 'Sửa',
                                            onPressed: () {
                                              selectRow();
                                              this.openEditCardDialog();
                                            },
                                            icon: AppIcon(
                                              Icons.edit_outlined,
                                              color: Color(0xffcbd5e1),
                                              size: 18,
                                            ),
                                          ),
                                        ),
                                        tableCell(
                                          width: termWidth,
                                          color: rowColor,
                                          child: Row(
                                            children: [
                                              Expanded(
                                                child: AppText(
                                                  card.term,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ),
                                              StudipheIconButton(
                                                liquidGlass:
                                                    AppAppearance.liquidGlass,
                                                tooltip: 'Nghe',
                                                onPressed: () {
                                                  selectRow();
                                                  this.playCurrentCardAudio();
                                                },
                                                icon: AppIcon(
                                                  Icons.volume_up_outlined,
                                                  color: Color(0xffcfd7ff),
                                                  size: 18,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        if (!isPhoneTable) ...[
                                          tableCell(
                                            width: definitionWidth,
                                            color: rowColor,
                                            child: AppText(
                                              tableDefinitionVisible
                                                  ? card.definition
                                                  : '••••••',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                color: tableDefinitionVisible
                                                    ? Colors.white
                                                    : Color(0xff94a3b8),
                                                fontWeight: FontWeight.w600,
                                                letterSpacing:
                                                    tableDefinitionVisible
                                                    ? 0
                                                    : 2.2,
                                              ),
                                            ),
                                          ),
                                          tableCell(
                                            width: pronunciationWidth,
                                            color: rowColor,
                                            rightBorder: false,
                                            child: AppText(
                                              card.pronunciation,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  );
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
  }

  Widget buildCompletionOverlay() {
    final colors = AiUiColors.of(context);
    final green = AppAppearance.dark
        ? const Color(0xff78e0a0)
        : const Color(0xff167443);
    final red = AppAppearance.dark
        ? const Color(0xffff9caa)
        : const Color(0xffb52c45);
    Widget statistic(String label, int count, Color accent) => Expanded(
      child: material.Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: .10),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Text(
              '$count',
              style: TextStyle(
                color: accent,
                fontSize: 24,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: accent,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
    return Positioned.fill(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: ColoredBox(
          color: Colors.black.withValues(alpha: AppAppearance.dark ? .68 : .28),
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: AppResultPanel(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Hoàn thành thẻ ghi nhớ',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: colors.text,
                          fontSize: 20,
                          height: 1.25,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        progressTracking
                            ? 'Bạn đã hoàn thành lượt học này.'
                            : 'Bạn đã đi hết $displayTotal thẻ.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: colors.muted,
                          fontSize: 13,
                          height: 1.5,
                        ),
                      ),
                      if (progressTracking) ...[
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            statistic('Đã thuộc', progressKnownCount, green),
                            const SizedBox(width: 10),
                            statistic('Chưa thuộc', progressUnknownCount, red),
                          ],
                        ),
                      ],
                      const SizedBox(height: 20),
                      LayoutBuilder(
                        builder: (context, bounds) {
                          final width = (bounds.maxWidth - 10) / 2;
                          return Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              SizedBox(
                                width: width,
                                child: buildFinishButton(
                                  text: 'Học lại',
                                  icon: Icons.refresh_rounded,
                                  color: colors.blue,
                                  onTap: restartStudy,
                                ),
                              ),
                              SizedBox(
                                width: width,
                                child: buildFinishButton(
                                  text: 'Thẻ chưa thuộc',
                                  icon: Icons.school_outlined,
                                  color: red,
                                  onTap: restartUnknownCards,
                                ),
                              ),
                              SizedBox(
                                width: width,
                                child: buildFinishButton(
                                  text: 'Đặt lại ghi nhớ',
                                  icon: Icons.restart_alt_rounded,
                                  color: colors.blue,
                                  onTap: resetMemorizedCards,
                                ),
                              ),
                              SizedBox(
                                width: width,
                                child: buildFinishButton(
                                  text: 'Thoát',
                                  icon: Icons.logout_rounded,
                                  color: colors.muted,
                                  onTap: exitFlashCards,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget buildFinishButton({
    required String text,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    final colors = AiUiColors.of(context);
    final label = Text(
      text,
      textAlign: TextAlign.center,
      style: TextStyle(
        color: colors.text,
        fontWeight: FontWeight.w700,
        fontSize: 13,
      ),
    );
    if (AppAppearance.liquidGlass) {
      return StudipheGlassButton(
        onTap: onTap,
        height: 54,
        quality: glass.GlassQuality.standard,
        shape: const glass.LiquidRoundedSuperellipse(borderRadius: 13),
        color: colors.panel.withValues(alpha: .22),
        child: label,
      );
    }
    return AppOutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(minimumSize: const Size(0, 54)),
      child: label,
    );
  }

  Widget buildBottomBar() {
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    return AppSurface(
      width: double.infinity,
      height: 70 + bottomInset,
      padding: EdgeInsets.fromLTRB(12, 8, 12, 10 + bottomInset),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 680;
          return Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    this._buildFlashBottomIcon(
                      icon: Icons.undo_rounded,
                      onTap: _progressHistory.isNotEmpty ? undoLastCard : null,
                    ),
                    if (!compact) ...[
                      SizedBox(width: 12),
                      AppText(
                        'Theo dõi tiến độ',
                        style: TextStyle(
                          color: Color(0xff9aa3b8),
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                    SizedBox(width: compact ? 8 : 12),
                    AppSwitch(
                      value: progressTracking,
                      onChanged: widget.dueOnly
                          ? null
                          : (_) => this.toggleProgressMode(),
                    ),
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  this._buildFlashNavButton(
                    icon: progressTracking ? Icons.close : Icons.chevron_left,
                    onTap: showCompletion
                        ? null
                        : progressTracking
                        ? () => this.moveCard(-1)
                        : (canPrev ? () => this.moveCard(-1) : null),
                  ),
                  SizedBox(
                    width: compact ? 58 : 82,
                    child: AppText(
                      '$displayIndex / $displayTotal',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Color(0xffeef0f7),
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  this._buildFlashNavButton(
                    icon: progressTracking ? Icons.check : Icons.chevron_right,
                    onTap: showCompletion ? null : () => this.moveCard(1),
                  ),
                ],
              ),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    this._buildFlashBottomIcon(
                      icon: Icons.shuffle_rounded,
                      active: shuffleEnabled,
                      onTap: this.toggleShuffle,
                    ),
                    SizedBox(width: 6),
                    this._buildFlashBottomIcon(
                      icon: Icons.settings_outlined,
                      onTap: this.openSettingsSheet,
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildFlashNavButton({
    required IconData icon,
    required VoidCallback? onTap,
  }) {
    if (AppAppearance.liquidGlass) {
      return StudipheGlassButton(
        onTap: onTap ?? () {},
        enabled: onTap != null,
        width: 44,
        height: 44,
        shape: const glass.LiquidRoundedSuperellipse(borderRadius: 14),
        child: Opacity(
          opacity: onTap == null ? .3 : 1,
          child: AppIcon(icon, size: 23),
        ),
      );
    }
    return Opacity(
      opacity: onTap == null ? 0.22 : 1,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: 52,
          height: 52,
          child: AppIcon(icon, color: Colors.white, size: 25),
        ),
      ),
    );
  }

  Widget _buildFlashBottomIcon({
    required IconData icon,
    required VoidCallback? onTap,
    bool active = false,
  }) {
    if (AppAppearance.liquidGlass) {
      return StudipheGlassButton(
        onTap: onTap ?? () {},
        enabled: onTap != null,
        width: 44,
        height: 44,
        shape: const glass.LiquidRoundedSuperellipse(borderRadius: 14),
        child: Opacity(
          opacity: onTap == null ? .3 : 1,
          child: AppIcon(
            icon,
            size: 19,
            color: active ? AppColors.blue : AppColors.text,
          ),
        ),
      );
    }
    return Opacity(
      opacity: onTap == null ? 0.28 : 1,
      child: InkWell(
        onTap: onTap,
        child: AppSurface(
          width: 38,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Color(0xff000000),
            border: Border.all(color: Color(0x59ffffff), width: 0.75),
          ),
          child: AppIcon(
            icon,
            size: 19,
            color: active ? Color(0xff4c92f5) : Color(0xff9fa8c8),
          ),
        ),
      ),
    );
  }

  Widget buildRoundNavButton({
    required IconData icon,
    required VoidCallback? onTap,
    required Color color,
    Color? iconColor,
    bool chromeless = false,
  }) {
    return Opacity(
      opacity: onTap == null ? 0.42 : 1,
      child: GestureDetector(
        onTap: onTap,
        child: AppSurface(
          width: 54,
          height: 54,
          decoration: chromeless
              ? null
              : BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.border, width: 1.4),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.border,
                      offset: Offset(0, 4),
                      blurRadius: 0,
                    ),
                  ],
                ),
          child: AppIcon(
            icon,
            color: iconColor ?? AppColors.onIconButton,
            size: 34,
          ),
        ),
      ),
    );
  }

  Widget buildSmallBottomIcon({
    required IconData icon,
    required bool active,
    required VoidCallback onTap,
  }) {
    return StudipheIconButton(
      liquidGlass: AppAppearance.liquidGlass,
      onPressed: onTap,
      icon: AppIcon(
        icon,
        color: active ? Color(0xffffb020) : AppColors.onIconButton,
      ),
    );
  }
}
