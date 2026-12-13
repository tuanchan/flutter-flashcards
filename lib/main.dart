library flutterflashcard_main;

import 'core/theme/studiphe_glass.dart';
import 'dart:async';
import 'dart:developer' as developer;
import 'dart:ui';
import 'dart:ui' as ui;
import 'dart:math' as math;
import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/material.dart' as material;
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as glass;
import 'package:flutter_inappwebview/flutter_inappwebview.dart' as webview;
import 'package:flutter/scheduler.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:just_audio/just_audio.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:archive/archive_io.dart' hide Duration;
import 'package:flutter/services.dart';
import 'package:http/http.dart' as webImageHttp;
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:file_picker/file_picker.dart';
import 'package:camera/camera.dart';
import 'package:flutter_login/flutter_login.dart';
import 'package:flutter_datetime_picker_plus/flutter_datetime_picker_plus.dart'
    as dt_picker;
import 'package:flutter_time_picker_spinner/flutter_time_picker_spinner.dart';
import 'package:path/path.dart' as p;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/database/app_database.dart';
import 'core/network/chatgpt_client.dart';
import 'core/network/speaking_tts_client.dart';
import 'core/network/windows_debug_audio_player.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:record/record.dart';
import 'package:crypto/crypto.dart' as crypto;
import 'modules/chat/domain/repository/tutor_repository.dart';
import 'modules/chat/domain/use_case/ask_tutor.dart';
import 'modules/selection_tools/domain/speech_practice.dart';
import 'modules/selection_tools/data/local_speech_repository.dart';
import 'modules/selection_tools/presentation/selection_tools_cubit.dart';
import 'modules/selection_tools/presentation/selection_tools_host.dart';

import 'core/widgets/windows_phone_preview.dart';
import 'core/network/supabase_config.dart';
import 'core/network/supabase_sync_service.dart';
import 'core/network/server_log_service.dart';
import 'core/notifications/vocabulary_reminder_service.dart';

part 'core/network/ai_provider_part.dart';
part 'features/settings/presentation/pages/gemini_model_picker.dart';
part 'features/pronunciation/presentation/pages/speaking_practice_page.dart';
part 'features/pronunciation/presentation/pages/speaking_tts_settings.dart';
part 'features/pronunciation/presentation/pages/speaking_library.dart';
part 'features/settings/presentation/pages/chatgpt_settings_part.dart';
part 'core/theme/app_theme_and_settings_part.dart';
part 'core/theme/app_ui_part.dart';
part 'core/theme/app_appearance_part.dart';
part 'features/settings/presentation/pages/appearance_settings_part.dart';
part 'core/utils/app_helpers_part_01.dart';
part 'core/utils/txt_import_intake_part.dart';
part 'features/app/presentation/pages/app_shell_part.dart';
part 'features/courses/data/datasources/builtin_vocabulary_importer_part.dart';
part 'features/courses/presentation/pages/create_course_page_state_core.dart';
part 'features/courses/presentation/pages/create_course_page_state_part_01.dart';
part 'features/courses/presentation/pages/create_course_page_state_part_02.dart';
part 'features/courses/presentation/pages/create_course_import_part.dart';
part 'features/flashcards/domain/entities/flashcard_entities_part.dart';
part 'features/flashcards/presentation/pages/flash_cards_page_state_core.dart';
part 'features/flashcards/presentation/pages/flash_cards_page_state_part_01.dart';
part 'features/flashcards/presentation/pages/flash_cards_page_state_part_01_split_02.dart';
part 'features/flashcards/presentation/pages/flash_cards_page_state_part_02.dart';
part 'features/flashcards/presentation/pages/flash_cards_page_state_part_03.dart';
part 'features/flashcards/presentation/pages/flash_cards_page_state_part_04.dart';
part 'features/flashcards/presentation/pages/flash_cards_page_state_part_05.dart';
part 'features/flashcards/presentation/pages/flash_cards_page_state_part_06.dart';
part 'features/home/presentation/pages/home_page_state_core.dart';
part 'features/home/presentation/pages/home_page_state_part_01.dart';
part 'features/home/presentation/pages/home_page_state_part_02.dart';
part 'features/home/presentation/pages/home_page_state_part_02_split_02.dart';
part 'features/home/presentation/pages/home_page_state_part_03.dart';
part 'features/home/presentation/pages/home_page_selection_part.dart';
part 'features/home/presentation/pages/home_page_inbox_part.dart';
part 'features/home/presentation/pages/vocabulary_reminder_dialog.dart';
part 'features/home/presentation/widgets/home_page_state_drawer.dart';
part 'features/image_learning/presentation/pages/image_learning_page.dart';
part 'features/image_learning/presentation/pages/web_image_studio.dart';
part 'features/pronunciation/presentation/widgets/pronunciation_overlay_state_core.dart';
part 'features/pronunciation/presentation/widgets/pronunciation_overlay_state_part_01.dart';
part 'features/pronunciation/presentation/widgets/pronunciation_overlay_state_part_02.dart';
part 'features/review/domain/entities/review_match_pair_models.dart';
part 'features/review/presentation/pages/deep_learn_page_state_core.dart';
part 'features/review/presentation/pages/deep_learn_page_state_ui.dart';
part 'features/review/presentation/pages/review_practice_page_state_core.dart';
part 'features/review/presentation/pages/review_practice_page_state_part_01.dart';
part 'features/review/presentation/pages/review_practice_page_state_part_01_split_02.dart';
part 'features/review/presentation/pages/review_practice_page_state_part_02.dart';
part 'features/review/presentation/pages/review_practice_page_state_part_03.dart';
part 'features/review/presentation/pages/review_practice_page_state_part_04.dart';
part 'features/review/presentation/pages/review_practice_page_state_part_05.dart';
part 'features/review/presentation/pages/review_practice_page_state_part_06.dart';
part 'features/review/presentation/pages/review_practice_page_state_part_07.dart';
part 'features/review/presentation/pages/review_practice_page_state_part_08.dart';
part 'features/review/presentation/widgets/review_matching_pairs.dart';
part 'features/settings/presentation/pages/settings_page_state_core.dart';
part 'features/settings/presentation/pages/settings_page_state_part_01.dart';
part 'features/settings/presentation/pages/settings_page_state_part_02.dart';
part 'features/settings/presentation/pages/settings_page_state_part_03_auth.dart';
part 'features/shared/presentation/widgets/shared_widgets_part.dart';
part 'features/statistics/domain/entities/statistics_entities_part.dart';
part 'features/statistics/presentation/pages/statistics_page_state_core.dart';
part 'features/statistics/presentation/pages/statistics_page_state_part_01.dart';
part 'features/statistics/presentation/pages/statistics_page_state_part_02.dart';
part 'features/statistics/presentation/pages/statistics_page_state_part_03.dart';
part 'features/statistics/presentation/pages/statistics_page_state_part_04.dart';
part 'features/statistics/presentation/pages/statistics_page_state_part_05.dart';
part 'features/statistics/presentation/pages/statistics_page_state_part_06.dart';
part 'features/statistics/presentation/pages/statistics_page_state_part_06_split_02.dart';
part 'features/statistics/presentation/pages/statistics_page_state_part_06_split_03.dart';
part 'features/statistics/presentation/pages/statistics_page_state_part_06_split_04.dart';
part 'features/statistics/presentation/pages/statistics_page_state_part_07.dart';
part 'features/statistics/presentation/widgets/statistics_due_review_part_01.dart';
part 'features/statistics/presentation/widgets/statistics_due_review_part_02.dart';
part 'features/writing/presentation/pages/writing_practice_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await glass.LiquidGlassWidgets.initialize();

  if (!kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  // Initialize Supabase
  await SupabaseConfig.initialize();
  await VocabularyReminderService.instance.initialize();
  await VocabularyReminderService.instance.refreshEnabledSchedule();

  await AppAi.load();
  runApp(MyApp());
  TxtImportIntake.instance.start();
}

Duration getDuration({
  int days = 0,
  int hours = 0,
  int minutes = 0,
  int seconds = 0,
  int milliseconds = 0,
  int microseconds = 0,
}) {
  return Duration(
    days: days,
    hours: hours,
    minutes: minutes,
    seconds: seconds,
    milliseconds: milliseconds,
    microseconds: microseconds,
  );
}
