// dart format width=80
// GENERATED CODE - DO NOT MODIFY BY HAND

// **************************************************************************
// AutoRouterGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

part of 'app_router.dart';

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
