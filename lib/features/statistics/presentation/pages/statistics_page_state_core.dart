part of flutterflashcard_main;

const int _hardCardWrongThreshold = 5;

class _StatisticsPageState extends State<StatisticsPage> {
  late Future<StatisticsData> _future;
  late Future<List<_SrsEditorItem>> _srsManagerFuture;
  late final StreamSubscription<SyncResult> _statisticsSyncSubscription;
  late final StreamSubscription<void> _statisticsRealtimeSubscription;
  late final StreamSubscription<AuthState> _statisticsAuthSubscription;
  final Set<int> _expandedCourseIds = {};
  final TextEditingController _srsSearchController = TextEditingController();
  final ValueNotifier<bool> _srsOnlyDueTodayNotifier = ValueNotifier<bool>(
    true,
  );
  final Map<int, int> _courseSrsLevelDraft = {};
  final Map<int, DateTime> _courseSrsDateDraft = {};
  bool _isDashboardRefreshing = false;
  Timer? _statisticsReloadTimer, _srsSearchTimer;
  bool _statisticsReloadRunning = false, _statisticsReloadQueued = false;
  int _statisticsLoadGeneration = 0;
  final ValueNotifier<String> _srsSearchQuery = ValueNotifier<String>('');

  void _scheduleSrsSearch(String query) {
    _srsSearchTimer?.cancel();
    _srsSearchTimer = Timer(const Duration(milliseconds: 180), () {
      if (mounted) _srsSearchQuery.value = query;
    });
  }

  void _clearSrsSearch() {
    _srsSearchTimer?.cancel();
    _srsSearchController.clear();
    _srsSearchQuery.value = '';
  }

  List<Map<String, Object?>> _extractSrsImportItems(Object? decoded) {
    final source = decoded is Map ? decoded['items'] : decoded;
    if (source is! List) return [];

    return source
        .whereType<Map>()
        .map((item) => Map<String, Object?>.from(item))
        .toList();
  }

  Future<int?> _findSrsImportCardId(
    DatabaseExecutor executor,
    Map<String, Object?> item,
  ) async {
    final term = item['term']?.toString().trim() ?? '';
    final definition = item['definition']?.toString().trim() ?? '';
    final courseTitle = item['courseTitle']?.toString().trim() ?? '';
    final languageCode = item['languageCode']?.toString().trim() ?? '';

    Future<int?> firstId(String sql, List<Object?> args) async {
      final rows = await executor.rawQuery(sql, args);
      if (rows.isEmpty) return null;
      final id = _dbInt(rows.first['id']);
      return id > 0 ? id : null;
    }

    if (term.isNotEmpty && definition.isNotEmpty && courseTitle.isNotEmpty) {
      final id = await firstId(
        '''
        SELECT ca.id
        FROM cards ca
        INNER JOIN courses c ON c.id = ca.courseId
        WHERE ca.deletedAt IS NULL
          AND ca.isHidden = 0
          AND c.deletedAt IS NULL
          AND lower(trim(c.title)) = lower(trim(?))
          AND (? = '' OR c.languageCode = ?)
          AND lower(trim(ca.term)) = lower(trim(?))
          AND lower(trim(ca.definition)) = lower(trim(?))
        LIMIT 1
        ''',
        [courseTitle, languageCode, languageCode, term, definition],
      );
      if (id != null) return id;
    }

    if (term.isNotEmpty && definition.isNotEmpty) {
      final id = await firstId(
        '''
        SELECT ca.id
        FROM cards ca
        INNER JOIN courses c ON c.id = ca.courseId
        WHERE ca.deletedAt IS NULL
          AND ca.isHidden = 0
          AND c.deletedAt IS NULL
          AND (? = '' OR c.languageCode = ?)
          AND lower(trim(ca.term)) = lower(trim(?))
          AND lower(trim(ca.definition)) = lower(trim(?))
        ORDER BY c.updatedAt DESC, c.createdAt DESC, ca.id ASC
        LIMIT 1
        ''',
        [languageCode, languageCode, term, definition],
      );
      if (id != null) return id;
    }

    final staleCardId = _dbInt(item['cardId']);
    if (staleCardId > 0) {
      return firstId(
        '''
        SELECT ca.id
        FROM cards ca
        INNER JOIN courses c ON c.id = ca.courseId
        WHERE ca.id = ?
          AND ca.deletedAt IS NULL
          AND ca.isHidden = 0
          AND c.deletedAt IS NULL
        LIMIT 1
        ''',
        [staleCardId],
      );
    }

    return null;
  }

  String _formatSrsDate(String value) {
    final date = DateTime.tryParse(value);
    if (date == null) return 'chưa có ngày';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(date.day)}/${two(date.month)}/${date.year}';
  }

  String _srsStamp() {
    final n = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${n.year}${two(n.month)}${two(n.day)}_${two(n.hour)}${two(n.minute)}${two(n.second)}';
  }

  @override
  void initState() {
    super.initState();
    _future = this.loadStatistics();
    _srsManagerFuture = this._loadSrsEditorItems();
    _statisticsSyncSubscription = SupabaseSyncService.instance.syncCompleted
        .listen((result) {
          if (mounted && !_isDashboardRefreshing) {
            this.reloadStatistics();
          }
        });
    _statisticsRealtimeSubscription = SupabaseSyncService
        .instance
        .remoteDataChanged
        .listen((_) {
          if (mounted) this.reloadStatistics();
        });
    _statisticsAuthSubscription = SupabaseConfig.onAuthStateChange.listen((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _statisticsReloadTimer?.cancel();
    _srsSearchTimer?.cancel();
    _srsSearchQuery.dispose();
    _statisticsSyncSubscription.cancel();
    _statisticsRealtimeSubscription.cancel();
    _statisticsAuthSubscription.cancel();
    _srsSearchController.dispose();
    _srsOnlyDueTodayNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // Observe appearance changes for legacy explicit styles.
    return AppRefreshFrame(
      onRefresh: () => this._refreshDashboard(),
      child: this._buildStatisticsPagePage(context),
    );
  }
}

// Lazily mount the editor, then preserve unsaved field edits when scrolled away.
class _StatisticsKeepAlive extends StatefulWidget {
  final Widget child;
  const _StatisticsKeepAlive({required this.child});
  @override
  State<_StatisticsKeepAlive> createState() => _StatisticsKeepAliveState();
}

class _StatisticsKeepAliveState extends State<_StatisticsKeepAlive>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}

// Create card editors on first expansion, retaining edits and the collapse animation.
class _StatisticsCourseExpansion extends StatefulWidget {
  final bool expanded;
  final WidgetBuilder builder;
  const _StatisticsCourseExpansion({
    required this.expanded,
    required this.builder,
  });
  @override
  State<_StatisticsCourseExpansion> createState() =>
      _StatisticsCourseExpansionState();
}

class _StatisticsCourseExpansionState
    extends State<_StatisticsCourseExpansion> {
  Widget? _content;
  @override
  Widget build(BuildContext context) {
    if (widget.expanded) _content = widget.builder(context);
    return AnimatedCrossFade(
      firstChild: const SizedBox.shrink(),
      secondChild: _content ?? const SizedBox.shrink(),
      crossFadeState: widget.expanded
          ? CrossFadeState.showSecond
          : CrossFadeState.showFirst,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 180),
    );
  }
}
