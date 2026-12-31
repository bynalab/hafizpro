import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hafiz_test/features/settings/data/settings_repository.dart';
import 'package:hafiz_test/services/audio_center.dart';
import 'package:hafiz_test/services/analytics_service.dart';

final reciterProvider =
    NotifierProvider<ReciterController, String>(ReciterController.new);

/// The id of the reciter people hear in the app.
class ReciterController extends Notifier<String> {
  @override
  String build() => ref.watch(settingsRepositoryProvider).reciterId;

  /// Audio that is open carries on with the new reciter, unless
  /// [updatePlayer] is false.
  Future<void> choose(String id, {bool updatePlayer = true}) async {
    AnalyticsService.trackSettingsChanged('reciter', state, id);
    state = id;
    await ref.read(settingsRepositoryProvider).setReciterId(id);
    if (updatePlayer) {
      await ref.read(audioCenterProvider.notifier).onReciterChanged();
    }
  }
}
