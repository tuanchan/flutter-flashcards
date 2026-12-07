part of flutterflashcard_main;

extension ReviewPracticePageStatePart07 on _ReviewPracticePageState {
  Widget _buildEssayMode() {
    final card = _quizCards[_currentEssayIndex];
    final displayIndex = _currentEssayIndex + 1;

    return ColoredBox(
      color: Colors.transparent,
      child: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(16, 18, 16, 100),
          child: AppSurface(
            constraints: BoxConstraints(
              maxWidth: 1040,
              minHeight: math.max(
                430.0,
                MediaQuery.sizeOf(context).height - 190,
              ),
            ),
            padding: EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    this._statChip(text: '$displayIndex/$_total'),
                    Spacer(),
                    if (_sentenceMode) aiProviderIcon(size: 21),
                  ],
                ),
                SizedBox(height: 18),
                AppText(
                  _sentenceMode
                      ? (_answerByDefinition
                            ? 'Câu ngoại ngữ'
                            : 'Câu tiếng Việt')
                      : (_answerByDefinition ? 'Thuật ngữ' : 'Định nghĩa'),
                  style: TextStyle(
                    color: (AppAppearance.dark
                        ? Color(0xff9aa4b8)
                        : AiUiColors(false).muted),
                    fontWeight: FontWeight.w400,
                  ),
                ),
                SizedBox(height: 8),
                SizedBox(
                  height: 180,
                  child: Center(
                    child: AppText(
                      this._promptOf(card),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: (AppAppearance.dark
                            ? Colors.white
                            : AppAppearance.lightText),
                        fontSize: this._promptOf(card).length > 28 ? 30 : 40,
                        fontWeight: FontWeight.w500,
                        height: 1.2,
                      ),
                    ),
                  ),
                ),
                if (this._subPromptOf(card).trim().isNotEmpty) ...[
                  SizedBox(height: 8),
                  Center(
                    child: AppText(
                      this._subPromptOf(card),
                      style: TextStyle(
                        color: (AppAppearance.dark
                            ? Color(0xff9aa4b8)
                            : AiUiColors(false).muted),
                        fontSize: 16,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                ],
                SizedBox(height: 18),
                AppText(
                  'Đáp án của bạn',
                  style: TextStyle(
                    color: (AppAppearance.dark
                        ? Colors.white
                        : AppAppearance.lightText),
                    fontSize: 17,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                SizedBox(height: 10),
                TextField(
                  controller: _essayController,
                  minLines: 1,
                  maxLines: 3,
                  style: TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w400,
                    fontSize: 16,
                  ),
                  decoration: InputDecoration(
                    hintText: _sentenceMode
                        ? (_answerByDefinition
                              ? 'Nhập bản dịch tiếng Việt'
                              : 'Nhập câu ngoại ngữ tương ứng')
                        : (_answerByDefinition
                              ? 'Nhập Tiếng Việt'
                              : 'Nhập thuật ngữ'),
                    filled: true,
                    fillColor: AppAppearance.controlFill,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 16,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: (AppAppearance.dark
                            ? Color(0xff343b49)
                            : AiUiColors(false).border),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: Color(0xff4257ff),
                        width: 2,
                      ),
                    ),
                  ),
                  onSubmitted: (_) => this._submitEssay(),
                ),
                SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: this._outlineButton(
                        text: 'Trước',
                        icon: Icons.arrow_back_rounded,
                        onTap: _currentEssayIndex <= 0
                            ? () {}
                            : this._moveEssayPrevious,
                      ),
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: this._solidButton(
                        text: 'Sau',
                        icon: Icons.arrow_forward_rounded,
                        color: Color(0xff4257ff),
                        onTap: () => this._submitEssay(allowEmptyAsSkip: true),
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

  Widget _listeningChip({
    required String text,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final cardId = _quizCards[_currentEssayIndex].id;
    final identity = '$cardId:$text';
    final key = _listeningChipKeys.putIfAbsent(
      '$identity:$selected',
      () => GlobalKey(),
    );
    return Opacity(
      key: key,
      opacity: _flyingListeningChips.contains(identity)
          ? 0
          : _queuedListeningChipTaps.contains(key)
          ? .55
          : 1,
      child: this._listeningChipFace(
        text: text,
        selected: selected,
        onTap: () {
          if (_flyingListeningChips.isNotEmpty || _settlingListeningChips) {
            if (!_flyingListeningChips.contains(identity) &&
                !_queuedListeningChipTaps.contains(key)) {
              setState(() => _queuedListeningChipTaps.add(key));
            }
            return;
          }
          final overlay = Overlay.of(context);
          final overlayBox = overlay.context.findRenderObject();
          Rect? bounds(GlobalKey chipKey) {
            final box = chipKey.currentContext?.findRenderObject();
            if (box is! RenderBox || !box.hasSize || overlayBox is! RenderBox)
              return null;
            return MatrixUtils.transformRect(
              box.getTransformTo(overlayBox),
              Offset.zero & box.size,
            );
          }

          final start = bounds(key);
          final sourceBox = key.currentContext?.findRenderObject();
          final flightTextStyle = DefaultTextStyle.of(
            key.currentContext ?? context,
          ).style;
          final flightMedia = MediaQuery.of(key.currentContext ?? context);
          final logicalSize = sourceBox is RenderBox && sourceBox.hasSize
              ? sourceBox.size
              : start?.size;
          if (start == null || MediaQuery.disableAnimationsOf(context)) {
            onTap();
            return;
          }
          Rect? destination;
          final answerBox = _listeningAnswerAreaKey.currentContext
              ?.findRenderObject();
          final heldHeight =
              selected && answerBox is RenderBox && answerBox.hasSize
              ? answerBox.size.height
              : null;
          late final OverlayEntry entry;
          void finish() {
            if (!_listeningChipOverlays.remove(entry)) return;
            final stillCurrent =
                mounted && _quizCards[_currentEssayIndex].id == cardId;
            if (stillCurrent && selected) onTap();
            entry.remove();
            entry.dispose();
            if (mounted)
              setState(() {
                _flyingListeningChips.remove(identity);
                _heldListeningAnswerHeight = null;
                _settlingListeningChips = true;
              });
            Future<void>.delayed(
              Duration(milliseconds: selected ? 150 : 0),
              () {
                if (!mounted) return;
                setState(() => _settlingListeningChips = false);
                while (_queuedListeningChipTaps.isNotEmpty) {
                  final next = _queuedListeningChipTaps
                      .removeAt(0)
                      .currentWidget;
                  if (next is Opacity && next.child is GestureDetector) {
                    (next.child as GestureDetector).onTap?.call();
                    break;
                  }
                }
              },
            );
          }

          entry = OverlayEntry(
            builder: (_) => TweenAnimationBuilder<Rect?>(
              tween: RectTween(
                begin: start,
                end: destination == null
                    ? start
                    : Rect.fromLTWH(
                        destination!.left,
                        destination!.top,
                        start.width,
                        start.height,
                      ),
              ),
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeInOutCubic,
              onEnd: () {
                if (destination != null) finish();
              },
              builder: (_, rect, child) =>
                  Positioned.fromRect(rect: rect!, child: child!),
              child: IgnorePointer(
                child: InheritedTheme.captureAll(
                  key.currentContext ?? context,
                  MediaQuery(
                    data: flightMedia,
                    child: OverflowBox(
                      alignment: Alignment.topLeft,
                      minWidth: 0,
                      minHeight: 0,
                      maxWidth: double.infinity,
                      maxHeight: double.infinity,
                      child: Transform.scale(
                        alignment: Alignment.topLeft,
                        scale: start.width / logicalSize!.width,
                        child: SizedBox(
                          width: logicalSize.width + 2,
                          height: logicalSize.height,
                          child: Material(
                            type: MaterialType.transparency,
                            child: DefaultTextStyle(
                              style: flightTextStyle,
                              child: this._listeningChipFace(
                                text: text,
                                selected: !selected,
                                flying: true,
                                onTap: () {},
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          _listeningChipOverlays.add(entry);
          overlay.insert(entry);
          setState(() {
            _flyingListeningChips.add(identity);
            _heldListeningAnswerHeight = heldHeight;
          });
          if (!selected) onTap();
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted || !_listeningChipOverlays.contains(entry)) return;
            final targetKey = _listeningChipKeys['$identity:${!selected}'];
            destination = targetKey == null ? null : bounds(targetKey);
            if (destination == null) {
              finish();
              return;
            }
            entry.markNeedsBuild();
          });
        },
      ),
    );
  }

  Widget _listeningChipFace({
    bool flying = false,
    required String text,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AppReviewAnimatedSurface(
        glassSurface: !flying,
        duration: flying ? Duration.zero : const Duration(milliseconds: 140),
        curve: Curves.easeOut,
        padding: EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: selected
              ? Color(0xff4257ff)
              : (AppAppearance.dark
                    ? Color(0xff2f3545)
                    : AiUiColors(false).panel2),
          borderRadius: BorderRadius.circular(12),
          border: flying
              ? null
              : Border.all(
                  color: selected
                      ? Color(0xff84a1ff)
                      : (AppAppearance.dark
                            ? Color(0xff3a4154)
                            : AiUiColors(false).panel2),
                ),
        ),
        child: Text(
          text,
          maxLines: 1,
          softWrap: false,
          style: TextStyle(
            color: (selected || AppAppearance.dark
                ? Colors.white
                : AppAppearance.lightText),
            fontWeight: FontWeight.w400,
            fontSize: 14,
          ),
        ),
      ),
    );
  }

  Widget _buildListeningMode() {
    final card = _quizCards[_currentEssayIndex];
    final displayIndex = _currentEssayIndex + 1;
    final choices = _choiceMap[card.id] ?? this._buildListeningChoices(card);
    final selected = (_selectedListeningAnswer ?? '').trim();
    final selectedParts = selected.isEmpty
        ? <String>[]
        : selected
              .split(RegExp(r'\s+'))
              .where((part) => part.trim().isNotEmpty)
              .toList();

    return ColoredBox(
      color: Colors.transparent,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return ListView(
            padding: EdgeInsets.fromLTRB(14, 14, 14, 96),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: 900),
                  child: AppSurface(
                    constraints: BoxConstraints(
                      minHeight: math.max(430.0, constraints.maxHeight - 124),
                    ),
                    padding: EdgeInsets.all(8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            AppText(
                              'NGHE',
                              style: TextStyle(
                                color: (AppAppearance.dark
                                    ? Color(0xff9aa4b8)
                                    : AiUiColors(false).muted),
                                fontSize: 12,
                                fontWeight: FontWeight.w400,
                                letterSpacing: 1.2,
                              ),
                            ),
                            Spacer(),
                            AppText(
                              '$displayIndex / $_total',
                              style: TextStyle(
                                color: (AppAppearance.dark
                                    ? Color(0xff9aa4b8)
                                    : AiUiColors(false).muted),
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 24),
                        AppText(
                          'Nghe và sắp xếp đáp án đúng',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: (AppAppearance.dark
                                ? Colors.white
                                : AppAppearance.lightText),
                            fontSize: 24,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        SizedBox(height: 20),
                        AppMaterial(
                          color: (AppAppearance.dark
                              ? Color(0xff171c28)
                              : AiUiColors(false).panel2),
                          borderRadius: BorderRadius.circular(12),
                          child: InkWell(
                            onTap:
                                _isPlayingListeningAudio ||
                                    (_listeningPlayCounts[card.id] ?? 0) >= 2
                                ? null
                                : this._playListeningAudio,
                            borderRadius: BorderRadius.circular(12),
                            child: AppSurface(
                              glassSurface: true,
                              height: 76,
                              padding: EdgeInsets.symmetric(horizontal: 18),
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: _isPlayingListeningAudio
                                      ? Color(0xff84a1ff)
                                      : (AppAppearance.dark
                                            ? Color(0xff343b49)
                                            : AiUiColors(false).border),
                                ),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  AppIcon(
                                    _isPlayingListeningAudio
                                        ? Icons.graphic_eq_rounded
                                        : Icons.volume_up_rounded,
                                    color: Color(0xffaebcff),
                                    size: 34,
                                  ),
                                  SizedBox(width: 14),
                                  AppText(
                                    _isPlayingListeningAudio
                                        ? 'Đang phát âm thanh'
                                        : (_listeningPlayCounts[card.id] ??
                                                  0) >=
                                              2
                                        ? 'Đã nghe 2/2 lần'
                                        : 'Nhấn để nghe (${_listeningPlayCounts[card.id] ?? 0}/2)',
                                    style: TextStyle(
                                      color: (AppAppearance.dark
                                          ? Colors.white
                                          : AppAppearance.lightText),
                                      fontSize: 17,
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: 26),
                        AppText(
                          'Đáp án của bạn',
                          style: TextStyle(
                            color: (AppAppearance.dark
                                ? Colors.white
                                : AppAppearance.lightText),
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        SizedBox(height: 10),
                        AnimatedSize(
                          duration:
                              MediaQuery.disableAnimationsOf(context) ||
                                  _flyingListeningChips.isNotEmpty
                              ? Duration.zero
                              : const Duration(milliseconds: 140),
                          curve: Curves.easeOutCubic,
                          alignment: Alignment.topCenter,
                          child: AppSurface(
                            key: _listeningAnswerAreaKey,
                            glassSurface: true,
                            width: double.infinity,
                            constraints: BoxConstraints(
                              minHeight: _heldListeningAnswerHeight ?? 72,
                            ),
                            padding: EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppAppearance.dark
                                  ? Colors.black
                                  : AppAppearance.controlFill,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: (AppAppearance.dark
                                    ? Color(0xff343b49)
                                    : AiUiColors(false).border),
                              ),
                            ),
                            child: selectedParts.isEmpty
                                ? Center(
                                    child: AppText(
                                      'Chọn các từ bên dưới để tạo đáp án',
                                      style: TextStyle(
                                        color: (AppAppearance.dark
                                            ? Color(0xff737d91)
                                            : AiUiColors(false).muted),
                                        fontWeight: FontWeight.w400,
                                      ),
                                    ),
                                  )
                                : Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: selectedParts.map((part) {
                                      return this._listeningChip(
                                        text: part,
                                        selected: true,
                                        onTap: () {
                                          final next = List<String>.from(
                                            selectedParts,
                                          )..remove(part);
                                          setState(() {
                                            _selectedListeningAnswer =
                                                next.isEmpty
                                                ? null
                                                : next.join(' ');
                                          });
                                        },
                                      );
                                    }).toList(),
                                  ),
                          ),
                        ),
                        SizedBox(height: 18),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: choices.map((choice) {
                            final used = selectedParts.contains(choice);
                            return AnimatedOpacity(
                              opacity: used ? 0.22 : 1,
                              duration: Duration(milliseconds: 140),
                              child: IgnorePointer(
                                ignoring: used,
                                child: this._listeningChip(
                                  text: choice,
                                  selected: false,
                                  onTap: () {
                                    setState(() {
                                      _selectedListeningAnswer = [
                                        ...selectedParts,
                                        choice,
                                      ].join(' ');
                                    });
                                  },
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                        SizedBox(height: 26),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            AppTextButton(
                              onPressed:
                                  selectedParts.isEmpty ||
                                      _flyingListeningChips.isNotEmpty
                                  ? null
                                  : () async {
                                      for (final part
                                          in selectedParts.reversed) {
                                        if (!mounted ||
                                            _quizCards[_currentEssayIndex].id !=
                                                card.id)
                                          return;
                                        final chip =
                                            _listeningChipKeys['${card.id}:$part:true']
                                                ?.currentWidget;
                                        if (chip is Opacity &&
                                            chip.child is GestureDetector) {
                                          (chip.child as GestureDetector).onTap
                                              ?.call();
                                          if (!MediaQuery.disableAnimationsOf(
                                            context,
                                          )) {
                                            await Future<void>.delayed(
                                              const Duration(milliseconds: 500),
                                            );
                                          }
                                        }
                                      }
                                    },
                              child: AppText('Xóa đáp án'),
                            ),
                            SizedBox(width: 12),
                            SizedBox(
                              width: 150,
                              child: this._solidButton(
                                text: displayIndex >= _total
                                    ? 'Hoàn thành'
                                    : 'Kiểm tra',
                                icon: Icons.check_rounded,
                                color: Color(0xff4257ff),
                                onTap: () {
                                  if (_flyingListeningChips.isEmpty)
                                    this._submitListeningAnswer();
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
            ],
          );
        },
      ),
    );
  }

  Widget _buildLegacyListeningMode() {
    final card = _quizCards[_currentEssayIndex];
    final displayIndex = _currentEssayIndex + 1;
    final choices = _choiceMap[card.id] ?? this._buildListeningChoices(card);
    final selected = (_selectedListeningAnswer ?? '').trim();
    final selectedParts = selected.isEmpty
        ? <String>[]
        : selected
              .split(RegExp(r'\s+'))
              .where((e) => e.trim().isNotEmpty)
              .toList();

    return ColoredBox(
      color: Colors.transparent,
      child: ListView(
        padding: EdgeInsets.fromLTRB(16, 18, 16, 110),
        children: [
          AnimatedSwitcher(
            duration: Duration(milliseconds: 380),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) {
              final slide = Tween<Offset>(
                begin: Offset(0, 0.18),
                end: Offset.zero,
              ).animate(animation);

              return FadeTransition(
                opacity: animation,
                child: SlideTransition(position: slide, child: child),
              );
            },
            child: Center(
              key: ValueKey('listening-card-${card.id}'),
              child: AppSurface(
                glassSurface: true,
                constraints: BoxConstraints(maxWidth: 560),
                padding: EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: (AppAppearance.dark
                      ? Color(0xff0b0c0f)
                      : AiUiColors(false).panel),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: (AppAppearance.dark
                        ? Color(0xff2f3545)
                        : AiUiColors(false).panel2),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x66000000),
                      offset: Offset(0, 16),
                      blurRadius: 28,
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        this._statChip(text: '$displayIndex/$_total'),
                        Spacer(),
                        AppText(
                          'Nghe và chọn nghĩa đúng',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 22),
                    Center(
                      child: GestureDetector(
                        onTap:
                            _isPlayingListeningAudio ||
                                (_listeningPlayCounts[card.id] ?? 0) >= 2
                            ? null
                            : this._playListeningAudio,
                        child: AppReviewAnimatedSurface(
                          glassSurface: true,
                          duration: Duration(milliseconds: 180),
                          width: 116,
                          height: 116,
                          decoration: BoxDecoration(
                            color: _isPlayingListeningAudio
                                ? Color(0xff3346e8)
                                : Color(0xff4257ff),
                            shape: BoxShape.circle,
                            border: Border.all(color: Color(0xff84a1ff)),
                            boxShadow: [
                              BoxShadow(
                                color: Color(0x594257ff),
                                blurRadius: 24,
                              ),
                            ],
                          ),
                          child: AppIcon(
                            _isPlayingListeningAudio
                                ? Icons.graphic_eq_rounded
                                : Icons.volume_up_rounded,
                            color: (AppAppearance.dark
                                ? Colors.white
                                : AppAppearance.lightText),
                            size: 52,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: 18),
                    AppText(
                      'Ấn loa để nghe lại',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.muted,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 20),
                    AppReviewAnimatedSurface(
                      glassSurface: true,
                      duration: Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      width: double.infinity,
                      constraints: BoxConstraints(minHeight: 62),
                      padding: EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: (AppAppearance.dark
                            ? Color(0xff171c28)
                            : AiUiColors(false).panel2),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: (AppAppearance.dark
                              ? Color(0xff343b49)
                              : AiUiColors(false).border),
                        ),
                      ),
                      child: selectedParts.isEmpty
                          ? Center(
                              child: AppText(
                                'Chọn nhiều chip để ghép đáp án',
                                style: TextStyle(
                                  color: AppColors.muted,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            )
                          : Align(
                              alignment: Alignment.centerLeft,
                              child: Wrap(
                                spacing: 8,
                                runSpacing: 10,
                                children: selectedParts.map((part) {
                                  return this._listeningChip(
                                    text: part,
                                    selected: true,
                                    onTap: () {
                                      final next = List<String>.from(
                                        selectedParts,
                                      )..remove(part);
                                      setState(() {
                                        _selectedListeningAnswer = next.isEmpty
                                            ? null
                                            : next.join(' ');
                                      });
                                    },
                                  );
                                }).toList(),
                              ),
                            ),
                    ),
                    SizedBox(height: 18),
                    Wrap(
                      spacing: 10,
                      runSpacing: 12,
                      children: choices.map((choice) {
                        final isSelected = selectedParts.contains(choice);
                        return AnimatedOpacity(
                          duration: Duration(milliseconds: 180),
                          opacity: isSelected ? 0.28 : 1,
                          child: IgnorePointer(
                            ignoring: isSelected,
                            child: this._listeningChip(
                              text: choice,
                              selected: false,
                              onTap: () {
                                final next = [...selectedParts, choice];
                                setState(() {
                                  _selectedListeningAnswer = next.join(' ');
                                });
                              },
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    SizedBox(height: 22),
                    this._solidButton(
                      text: displayIndex >= _total ? 'Hoàn thành' : 'Kiểm tra',
                      icon: Icons.check_rounded,
                      color: Color(0xff4257ff),
                      onTap: this._submitListeningAnswer,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMultipleChoiceMode() {
    return ColoredBox(
      color: Colors.transparent,
      child: ListView.builder(
        controller: _mcScrollController,
        padding: EdgeInsets.fromLTRB(16, 18, 16, 28),
        itemCount: _quizCards.length + 1,
        itemBuilder: (context, index) {
          if (index < _quizCards.length) {
            return Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: 760),
                child: this._buildQuestionCard(_quizCards[index], index),
              ),
            );
          }

          return Padding(
            padding: EdgeInsets.fromLTRB(0, 6, 0, 18),
            child: Align(
              alignment: Alignment.centerRight,
              child: this._solidButton(
                text: 'Nộp bài',
                icon: Icons.flag_rounded,
                color: Color(0xff4257ff),
                onTap: this._submitMultipleChoice,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSingleCardMultipleChoiceMode() {
    final card = _quizCards[_currentEssayIndex];
    return ColoredBox(
      color: Colors.transparent,
      child: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(16, 18, 16, 100),
          child: AppSurface(
            glassSurface: true,
            constraints: BoxConstraints(maxWidth: 720),
            child: this._buildQuestionCard(card, _currentEssayIndex),
          ),
        ),
      ),
    );
  }

  Widget _loadingShimmer({
    double? width,
    required double height,
    double radius = 14,
  }) {
    return _SilverShimmerBlock(
      width: width,
      height: height,
      borderRadius: BorderRadius.circular(radius),
    );
  }
}
