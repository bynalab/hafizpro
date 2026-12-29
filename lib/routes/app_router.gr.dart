// dart format width=80
// GENERATED CODE - DO NOT MODIFY BY HAND

// **************************************************************************
// AutoRouterGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

part of 'app_router.dart';

/// generated route for
/// [AdhkarDetailPage]
class AdhkarDetailRoute extends PageRouteInfo<AdhkarDetailRouteArgs> {
  AdhkarDetailRoute({
    Key? key,
    required String adhkarId,
    required int initialIndex,
    List<PageRouteInfo>? children,
  }) : super(
          AdhkarDetailRoute.name,
          args: AdhkarDetailRouteArgs(
            key: key,
            adhkarId: adhkarId,
            initialIndex: initialIndex,
          ),
          rawPathParams: {'adhkarId': adhkarId, 'initialIndex': initialIndex},
          initialChildren: children,
        );

  static const String name = 'AdhkarDetailRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      final pathParams = data.inheritedPathParams;
      final args = data.argsAs<AdhkarDetailRouteArgs>(
        orElse: () => AdhkarDetailRouteArgs(
          adhkarId: pathParams.getString('adhkarId'),
          initialIndex: pathParams.getInt('initialIndex'),
        ),
      );
      return AdhkarDetailPage(
        key: args.key,
        adhkarId: args.adhkarId,
        initialIndex: args.initialIndex,
      );
    },
  );
}

class AdhkarDetailRouteArgs {
  const AdhkarDetailRouteArgs({
    this.key,
    required this.adhkarId,
    required this.initialIndex,
  });

  final Key? key;

  final String adhkarId;

  final int initialIndex;

  @override
  String toString() {
    return 'AdhkarDetailRouteArgs{key: $key, adhkarId: $adhkarId, initialIndex: $initialIndex}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! AdhkarDetailRouteArgs) return false;
    return key == other.key &&
        adhkarId == other.adhkarId &&
        initialIndex == other.initialIndex;
  }

  @override
  int get hashCode => key.hashCode ^ adhkarId.hashCode ^ initialIndex.hashCode;
}

/// generated route for
/// [AdhkarListPage]
class AdhkarListRoute extends PageRouteInfo<AdhkarListRouteArgs> {
  AdhkarListRoute({
    Key? key,
    required String adhkarId,
    List<PageRouteInfo>? children,
  }) : super(
          AdhkarListRoute.name,
          args: AdhkarListRouteArgs(key: key, adhkarId: adhkarId),
          rawPathParams: {'adhkarId': adhkarId},
          initialChildren: children,
        );

  static const String name = 'AdhkarListRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      final pathParams = data.inheritedPathParams;
      final args = data.argsAs<AdhkarListRouteArgs>(
        orElse: () =>
            AdhkarListRouteArgs(adhkarId: pathParams.getString('adhkarId')),
      );
      return AdhkarListPage(key: args.key, adhkarId: args.adhkarId);
    },
  );
}

class AdhkarListRouteArgs {
  const AdhkarListRouteArgs({this.key, required this.adhkarId});

  final Key? key;

  final String adhkarId;

  @override
  String toString() {
    return 'AdhkarListRouteArgs{key: $key, adhkarId: $adhkarId}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! AdhkarListRouteArgs) return false;
    return key == other.key && adhkarId == other.adhkarId;
  }

  @override
  int get hashCode => key.hashCode ^ adhkarId.hashCode;
}

/// generated route for
/// [AyahFinderPage]
class AyahFinderRoute extends PageRouteInfo<void> {
  const AyahFinderRoute({List<PageRouteInfo>? children})
      : super(AyahFinderRoute.name, initialChildren: children);

  static const String name = 'AyahFinderRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const AyahFinderPage();
    },
  );
}

/// generated route for
/// [BookmarksPage]
class BookmarksRoute extends PageRouteInfo<void> {
  const BookmarksRoute({List<PageRouteInfo>? children})
      : super(BookmarksRoute.name, initialChildren: children);

  static const String name = 'BookmarksRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const BookmarksPage();
    },
  );
}

/// generated route for
/// [DownloadManagerScreen]
class DownloadManagerRoute extends PageRouteInfo<void> {
  const DownloadManagerRoute({List<PageRouteInfo>? children})
      : super(DownloadManagerRoute.name, initialChildren: children);

  static const String name = 'DownloadManagerRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const DownloadManagerScreen();
    },
  );
}

/// generated route for
/// [JuzListScreen]
class JuzListRoute extends PageRouteInfo<void> {
  const JuzListRoute({List<PageRouteInfo>? children})
      : super(JuzListRoute.name, initialChildren: children);

  static const String name = 'JuzListRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const JuzListScreen();
    },
  );
}

/// generated route for
/// [JuzReaderPage]
class JuzReaderRoute extends PageRouteInfo<JuzReaderRouteArgs> {
  JuzReaderRoute({
    required int juzNumber,
    int? initialAyahIndex,
    int? initialSurahNumber,
    int? initialAyahNumber,
    Key? key,
    List<PageRouteInfo>? children,
  }) : super(
          JuzReaderRoute.name,
          args: JuzReaderRouteArgs(
            juzNumber: juzNumber,
            initialAyahIndex: initialAyahIndex,
            initialSurahNumber: initialSurahNumber,
            initialAyahNumber: initialAyahNumber,
            key: key,
          ),
          rawPathParams: {'juzNumber': juzNumber},
          initialChildren: children,
        );

  static const String name = 'JuzReaderRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      final pathParams = data.inheritedPathParams;
      final args = data.argsAs<JuzReaderRouteArgs>(
        orElse: () =>
            JuzReaderRouteArgs(juzNumber: pathParams.getInt('juzNumber')),
      );
      return JuzReaderPage(
        juzNumber: args.juzNumber,
        initialAyahIndex: args.initialAyahIndex,
        initialSurahNumber: args.initialSurahNumber,
        initialAyahNumber: args.initialAyahNumber,
        key: args.key,
      );
    },
  );
}

class JuzReaderRouteArgs {
  const JuzReaderRouteArgs({
    required this.juzNumber,
    this.initialAyahIndex,
    this.initialSurahNumber,
    this.initialAyahNumber,
    this.key,
  });

  final int juzNumber;

  final int? initialAyahIndex;

  final int? initialSurahNumber;

  final int? initialAyahNumber;

  final Key? key;

  @override
  String toString() {
    return 'JuzReaderRouteArgs{juzNumber: $juzNumber, initialAyahIndex: $initialAyahIndex, initialSurahNumber: $initialSurahNumber, initialAyahNumber: $initialAyahNumber, key: $key}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! JuzReaderRouteArgs) return false;
    return juzNumber == other.juzNumber &&
        initialAyahIndex == other.initialAyahIndex &&
        initialSurahNumber == other.initialSurahNumber &&
        initialAyahNumber == other.initialAyahNumber &&
        key == other.key;
  }

  @override
  int get hashCode =>
      juzNumber.hashCode ^
      initialAyahIndex.hashCode ^
      initialSurahNumber.hashCode ^
      initialAyahNumber.hashCode ^
      key.hashCode;
}

/// generated route for
/// [MainMenu]
class MainMenuRoute extends PageRouteInfo<void> {
  const MainMenuRoute({List<PageRouteInfo>? children})
      : super(MainMenuRoute.name, initialChildren: children);

  static const String name = 'MainMenuRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const MainMenu();
    },
  );
}

/// generated route for
/// [OnboardingScreen]
class OnboardingRoute extends PageRouteInfo<void> {
  const OnboardingRoute({List<PageRouteInfo>? children})
      : super(OnboardingRoute.name, initialChildren: children);

  static const String name = 'OnboardingRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const OnboardingScreen();
    },
  );
}

/// generated route for
/// [QuranReaderPage]
class QuranReaderRoute extends PageRouteInfo<QuranReaderRouteArgs> {
  QuranReaderRoute({
    required int surahNumber,
    int? initialAyahNumber,
    Key? key,
    List<PageRouteInfo>? children,
  }) : super(
          QuranReaderRoute.name,
          args: QuranReaderRouteArgs(
            surahNumber: surahNumber,
            initialAyahNumber: initialAyahNumber,
            key: key,
          ),
          rawPathParams: {'surahNumber': surahNumber},
          initialChildren: children,
        );

  static const String name = 'QuranReaderRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      final pathParams = data.inheritedPathParams;
      final args = data.argsAs<QuranReaderRouteArgs>(
        orElse: () =>
            QuranReaderRouteArgs(surahNumber: pathParams.getInt('surahNumber')),
      );
      return QuranReaderPage(
        surahNumber: args.surahNumber,
        initialAyahNumber: args.initialAyahNumber,
        key: args.key,
      );
    },
  );
}

class QuranReaderRouteArgs {
  const QuranReaderRouteArgs({
    required this.surahNumber,
    this.initialAyahNumber,
    this.key,
  });

  final int surahNumber;

  final int? initialAyahNumber;

  final Key? key;

  @override
  String toString() {
    return 'QuranReaderRouteArgs{surahNumber: $surahNumber, initialAyahNumber: $initialAyahNumber, key: $key}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! QuranReaderRouteArgs) return false;
    return surahNumber == other.surahNumber &&
        initialAyahNumber == other.initialAyahNumber &&
        key == other.key;
  }

  @override
  int get hashCode =>
      surahNumber.hashCode ^ initialAyahNumber.hashCode ^ key.hashCode;
}

/// generated route for
/// [ReadingInsightsPage]
class ReadingInsightsRoute extends PageRouteInfo<void> {
  const ReadingInsightsRoute({List<PageRouteInfo>? children})
      : super(ReadingInsightsRoute.name, initialChildren: children);

  static const String name = 'ReadingInsightsRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const ReadingInsightsPage();
    },
  );
}

/// generated route for
/// [SettingsScreen]
class SettingsRoute extends PageRouteInfo<void> {
  const SettingsRoute({List<PageRouteInfo>? children})
      : super(SettingsRoute.name, initialChildren: children);

  static const String name = 'SettingsRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const SettingsScreen();
    },
  );
}

/// generated route for
/// [SplashScreen]
class SplashRoute extends PageRouteInfo<void> {
  const SplashRoute({List<PageRouteInfo>? children})
      : super(SplashRoute.name, initialChildren: children);

  static const String name = 'SplashRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const SplashScreen();
    },
  );
}

/// generated route for
/// [SurahListScreen]
class SurahListRoute extends PageRouteInfo<SurahListRouteArgs> {
  SurahListRoute({
    Key? key,
    SurahSelectionAction actionType = SurahSelectionAction.test,
    List<PageRouteInfo>? children,
  }) : super(
          SurahListRoute.name,
          args: SurahListRouteArgs(key: key, actionType: actionType),
          initialChildren: children,
        );

  static const String name = 'SurahListRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<SurahListRouteArgs>(
        orElse: () => const SurahListRouteArgs(),
      );
      return SurahListScreen(key: args.key, actionType: args.actionType);
    },
  );
}

class SurahListRouteArgs {
  const SurahListRouteArgs({
    this.key,
    this.actionType = SurahSelectionAction.test,
  });

  final Key? key;

  final SurahSelectionAction actionType;

  @override
  String toString() {
    return 'SurahListRouteArgs{key: $key, actionType: $actionType}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! SurahListRouteArgs) return false;
    return key == other.key && actionType == other.actionType;
  }

  @override
  int get hashCode => key.hashCode ^ actionType.hashCode;
}

/// generated route for
/// [TakbeerScreen]
class TakbeerRoute extends PageRouteInfo<void> {
  const TakbeerRoute({List<PageRouteInfo>? children})
      : super(TakbeerRoute.name, initialChildren: children);

  static const String name = 'TakbeerRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const TakbeerScreen();
    },
  );
}

/// generated route for
/// [TestByJuz]
class TestByJuzRoute extends PageRouteInfo<TestByJuzRouteArgs> {
  TestByJuzRoute({
    Key? key,
    required int juzNumber,
    List<PageRouteInfo>? children,
  }) : super(
          TestByJuzRoute.name,
          args: TestByJuzRouteArgs(key: key, juzNumber: juzNumber),
          rawPathParams: {'juzNumber': juzNumber},
          initialChildren: children,
        );

  static const String name = 'TestByJuzRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      final pathParams = data.inheritedPathParams;
      final args = data.argsAs<TestByJuzRouteArgs>(
        orElse: () =>
            TestByJuzRouteArgs(juzNumber: pathParams.getInt('juzNumber')),
      );
      return TestByJuz(key: args.key, juzNumber: args.juzNumber);
    },
  );
}

class TestByJuzRouteArgs {
  const TestByJuzRouteArgs({this.key, required this.juzNumber});

  final Key? key;

  final int juzNumber;

  @override
  String toString() {
    return 'TestByJuzRouteArgs{key: $key, juzNumber: $juzNumber}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! TestByJuzRouteArgs) return false;
    return key == other.key && juzNumber == other.juzNumber;
  }

  @override
  int get hashCode => key.hashCode ^ juzNumber.hashCode;
}

/// generated route for
/// [TestBySurah]
class TestBySurahRoute extends PageRouteInfo<TestBySurahRouteArgs> {
  TestBySurahRoute({
    Key? key,
    int? surahNumber,
    int? ayahNumber,
    List<int>? surahNumbers,
    List<PageRouteInfo>? children,
  }) : super(
          TestBySurahRoute.name,
          args: TestBySurahRouteArgs(
            key: key,
            surahNumber: surahNumber,
            ayahNumber: ayahNumber,
            surahNumbers: surahNumbers,
          ),
          initialChildren: children,
        );

  static const String name = 'TestBySurahRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<TestBySurahRouteArgs>(
        orElse: () => const TestBySurahRouteArgs(),
      );
      return TestBySurah(
        key: args.key,
        surahNumber: args.surahNumber,
        ayahNumber: args.ayahNumber,
        surahNumbers: args.surahNumbers,
      );
    },
  );
}

class TestBySurahRouteArgs {
  const TestBySurahRouteArgs({
    this.key,
    this.surahNumber,
    this.ayahNumber,
    this.surahNumbers,
  });

  final Key? key;

  final int? surahNumber;

  final int? ayahNumber;

  final List<int>? surahNumbers;

  @override
  String toString() {
    return 'TestBySurahRouteArgs{key: $key, surahNumber: $surahNumber, ayahNumber: $ayahNumber, surahNumbers: $surahNumbers}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! TestBySurahRouteArgs) return false;
    return key == other.key &&
        surahNumber == other.surahNumber &&
        ayahNumber == other.ayahNumber &&
        const ListEquality<int>().equals(surahNumbers, other.surahNumbers);
  }

  @override
  int get hashCode =>
      key.hashCode ^
      surahNumber.hashCode ^
      ayahNumber.hashCode ^
      const ListEquality<int>().hash(surahNumbers);
}
