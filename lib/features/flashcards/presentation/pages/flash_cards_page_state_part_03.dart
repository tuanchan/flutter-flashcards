part of flutterflashcard_main;

extension FlashCardsPageStatePart03 on _FlashCardsPageState {
  Future<void> resetMemorizedCards() async {
    try {
      final db = await AppDatabase.instance.database;
      final cardRows = await db.query(
        'cards',
        columns: ['id'],
        where: 'courseId = ? AND deletedAt IS NULL',
        whereArgs: [selectedCourseId],
      );
      final cardIds = cardRows
          .map((row) => row['id'] as int?)
          .whereType<int>()
          .toList(growable: false);

      await AppDatabase.instance.ensureSyncOutboxTable();
      await db.transaction((txn) async {
        await txn.delete(
          'review_states',
          where: '''
          cardId IN (
            SELECT id FROM cards
            WHERE courseId = ? AND deletedAt IS NULL
          )
        ''',
          whereArgs: [selectedCourseId],
        );
      });
      if (SupabaseConfig.isLoggedIn) {
        unawaited(
          SupabaseSyncService.instance.deleteRemoteReviewStatesForCards(
            cardIds,
          ),
        );
      }

      if (!mounted) return;

      setState(() {
        progressKnownCount = 0;
        progressUnknownCount = 0;
        _progressHistory.clear();
        _sessionUnknownCardIds.clear();
        currentPos = 0;
        showCompletion = false;
        isFlipped = false;
        this.rebuildVisibleOrder(resetPosition: true);
      });

      await this._finishStudySession();
      await this._startStudySessionIfNeeded();

      this.showFlashMessage("Đã đặt lại thẻ ghi nhớ");
    } catch (e) {
      this.showFlashMessage("Không đặt lại được thẻ ghi nhớ");
      debugPrint("RESET MEMORY ERROR: $e");
    }
  }

  void exitFlashCards() {
    this._finishStudySession();
    Navigator.pop(context, {'courseId': selectedCourseId});
  }

  Future<void> undoLastCard() async {
    if (_progressHistory.isEmpty) return;

    final undoItem = _progressHistory.removeLast();

    try {
      final db = await AppDatabase.instance.database;

      if (undoItem.previousReviewState == null) {
        await AppDatabase.instance.ensureSyncOutboxTable();
        await db.transaction((txn) async {
          await txn.delete(
            'review_states',
            where: 'cardId = ?',
            whereArgs: [undoItem.cardId],
          );
        });
        if (SupabaseConfig.isLoggedIn) {
          unawaited(
            SupabaseSyncService.instance.deleteRemoteReviewStatesForCards([
              undoItem.cardId,
            ]),
          );
        }
      } else {
        final restored = Map<String, Object?>.from(
          undoItem.previousReviewState!,
        );
        restored.remove('id');
        final now = DateTime.now();
        restored['updatedAt'] = now.toIso8601String();
        await AppDatabase.instance.ensureSyncOutboxTable();
        await db.transaction((txn) async {
          await txn.update(
            'review_states',
            restored,
            where: 'cardId = ?',
            whereArgs: [undoItem.cardId],
          );
        });
        if (SupabaseConfig.isLoggedIn) {
          unawaited(
            SupabaseSyncService.instance.syncReviewStatesAfterStudy(
              cardIds: [undoItem.cardId],
            ),
          );
        }
      }
    } catch (e) {
      debugPrint("UNDO ERROR: $e");
    }

    setState(() {
      if (undoItem.known && progressKnownCount > 0) {
        progressKnownCount--;
      }
      if (!undoItem.known && progressUnknownCount > 0) {
        progressUnknownCount--;
        _sessionUnknownCardIds.remove(undoItem.cardId);
      }

      currentPos = undoItem.previousPos;
      showCompletion = undoItem.previousCompletion;
      isFlipped = false;
    });

    await this._deleteFlashStudyResult(undoItem.studyResultId, undoItem.known);
  }

  void openMicOverlay() {
    final card = currentCard;
    if (card == null) return;
    if (!LocalSpeechRepository.supports(_getCourseLanguageCode())) {
      showAppDialog<void>(
        context: context,
        barrierColor: Colors.black.withOpacity(0.55),
        builder: (_) => PronunciationOverlay(
          targetText: card.term,
          subText: card.pronunciation.isNotEmpty
              ? card.pronunciation
              : card.definition,
          languageCode: _getCourseLanguageCode(),
        ),
      );
      return;
    }
    unawaited(
      showReadingPractice(
        context,
        card.term,
        languageCode: _getCourseLanguageCode(),
      ),
    );
  }

  String _getCourseLanguageCode() {
    return _languageCode;
  }

  void showFlashMessage(String text) {
    showAppToast(context, text);
  }

  void openSettingsSheet() {
    showAppDialog<void>(
      context: context,
      barrierColor: Colors.black.withOpacity(0.55),
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            Widget settingsToggle({
              required bool value,
              required FutureOr<void> Function() onTap,
            }) {
              return AppSwitch(
                value: value,
                onChanged: (_) async {
                  await onTap();
                  if (context.mounted) setDialogState(() {});
                },
              );
            }

            Widget settingsRow({
              required String title,
              String? description,
              required bool value,
              required FutureOr<void> Function() onTap,
              bool last = false,
            }) {
              return AppSurface(
                width: double.infinity,
                padding: EdgeInsets.only(bottom: last ? 0 : 20),
                margin: EdgeInsets.only(bottom: last ? 0 : 20),
                decoration: BoxDecoration(
                  border: last
                      ? null
                      : Border(
                          bottom: BorderSide(color: AppUi.of(context).border),
                        ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      title.toUpperCase(),
                      style: TextStyle(
                        color: AppUi.of(context).text,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (description != null) ...[
                      SizedBox(height: 6),
                      AppText(
                        description,
                        style: TextStyle(
                          color: AppUi.of(context).muted,
                          fontSize: 10,
                          height: 1.4,
                        ),
                      ),
                    ],
                    SizedBox(height: 10),
                    settingsToggle(value: value, onTap: onTap),
                  ],
                ),
              );
            }

            final screenHeight = MediaQuery.sizeOf(context).height;
            return AppDialog(
              backgroundColor: Colors.transparent,
              insetPadding: EdgeInsets.symmetric(horizontal: 18, vertical: 24),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: 520),
                child: AppSurface(
                  padding: EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppUi.of(context).panel,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppUi.of(context).border),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: AppText(
                              'Tùy chọn',
                              style: TextStyle(
                                color: AppUi.of(context).text,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          StudipheIconButton(
                            liquidGlass: AppAppearance.liquidGlass,
                            tooltip: 'Đóng',
                            onPressed: () => Navigator.pop(dialogContext),
                            icon: AppIcon(
                              Icons.close_rounded,
                              color: AppUi.of(context).text,
                              size: 20,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 18),
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxHeight: screenHeight * 0.6,
                        ),
                        child: SingleChildScrollView(
                          child: Column(
                            children: [
                              settingsRow(
                                title: 'Theo dõi tiến độ',
                                description:
                                    'Sắp xếp thẻ để theo dõi những gì bạn đã biết và đang học.',
                                value: progressTracking,
                                onTap: this.toggleProgressMode,
                              ),
                              settingsRow(
                                title: 'Chỉ học thuật ngữ có gắn sao',
                                value: starredOnly,
                                onTap: this.toggleStarredOnly,
                              ),
                              settingsRow(
                                title: 'Trộn thẻ',
                                value: shuffleEnabled,
                                onTap: this.toggleShuffle,
                              ),
                              settingsRow(
                                title: 'Tự động phát âm',
                                description:
                                    'Tự động đọc thuật ngữ khi đổi hoặc lật thẻ.',
                                value: autoPlayAudio,
                                onTap: this.toggleAutoPlayAudio,
                                last: true,
                              ),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(height: 18),
                      Divider(color: AppUi.of(context).border, height: 1),
                      SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          AppOutlinedButton(
                            onPressed: () => Navigator.pop(dialogContext),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppUi.of(context).text,
                              backgroundColor: AppUi.of(context).panel2,
                              side: BorderSide(color: AppUi.of(context).border),
                              padding: EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 10,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: AppText(
                              'Hủy',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          SizedBox(width: 10),
                          AppElevatedButton(
                            onPressed: () => Navigator.pop(dialogContext),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppUi.primary,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: EdgeInsets.symmetric(
                                horizontal: 28,
                                vertical: 10,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: AppText(
                              'Lưu',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
