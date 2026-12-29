import 'package:adhkar/adhkar.dart';

class AdhkarService {
  static const String idWakingUp = 'c1';
  static const String idMorningEvening = 'c27';
  static const String idBeforeSleeping = 'c26';

  static Adhkar getById(String id) {
    final all = AdhkarFactory.getAdhkar() as List<Adhkar>;
    // The package uses c26 twice. "Before sleeping" is the second one.
    return all.lastWhere((adhkar) => adhkar.id == id);
  }
}
