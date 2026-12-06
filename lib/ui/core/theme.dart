import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// 앱 전체 색. v0.5 에서 토스 앱에 가까운 밝은 파랑과 회색 단계로 맞췄다(이전 값은 의뢰인 피그마 ver1).
/// 색을 바꿀 때는 이 파일만 고치면 모든 화면에 반영된다.
abstract final class AppColors {
  static const pri = Color(0xFF2272EB);
  static const priDark = Color(0xFF1B64DA);
  static const priLight = Color(0xFFE8F3FF);
  static const priMid = Color(0xFFC9E2FF);

  static const ink = Color(0xFF191F28);
  static const ink2 = Color(0xFF4E5968);
  static const ink3 = Color(0xFF6B7684);
  static const ink4 = Color(0xFF8B95A1);

  /// 구분선 · 꺼진 표시
  static const line = Color(0xFFE5E8EB);
  static const line2 = Color(0xFFD1D6DB);

  /// 회색 면(입력칸 · 칩 · 안내 상자). 테두리 대신 면으로 구분한다.
  static const fill = Color(0xFFF2F4F6);

  /// 카드를 올리는 화면 바탕
  static const bg = Color(0xFFF2F4F6);
  static const paper = Colors.white;

  static const amber = Color(0xFFFFC342);
  static const amberLight = Color(0xFFFFF5DB);
  static const amberText = Color(0xFF8A5300);
  static const star = Color(0xFFF5A300);

  static const green = Color(0xFF0C8554);
  static const greenLight = Color(0xFFE7F6EE);
  static const greenDark = Color(0xFF0A6B45);

  static const red = Color(0xFFE42939);
  static const redLight = Color(0xFFFFEEEE);

  static const purple = Color(0xFFA234C7);
  static const purpleLight = Color(0xFFF6EAFB);
}

/// 둥근 모서리. 카드 20, 큰 버튼 16, 입력칸 14, 아래에서 올라오는 시트 24.
abstract final class AppRadius {
  static const card = 20.0;
  static const button = 16.0;
  static const input = 14.0;
  static const sheet = 24.0;
}

ThemeData buildAppTheme() {
  const font = 'Pretendard';
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: font,
    colorScheme: ColorScheme.fromSeed(seedColor: AppColors.pri, primary: AppColors.pri, surface: AppColors.paper, error: AppColors.red),
    scaffoldBackgroundColor: AppColors.paper,
    // 물결 대신 옅은 눌림 색만 쓴다. 눌림 크기 효과는 Tappable · AppButton 이 맡는다.
    splashFactory: NoSplash.splashFactory,
    highlightColor: const Color(0x0D191F28),
    hoverColor: const Color(0x08191F28),
    // PC 브라우저에서도 휴대폰과 같은 크기로 보이게 한다(기본값은 PC 에서 촘촘해진다).
    visualDensity: VisualDensity.standard,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    // 어느 기기에서나 옆에서 밀려 들어오는 화면 전환
    pageTransitionsTheme: PageTransitionsTheme(builders: {for (final p in TargetPlatform.values) p: const CupertinoPageTransitionsBuilder()}),
  );
  return base.copyWith(
    textTheme: _tighten(base.textTheme.apply(bodyColor: AppColors.ink, displayColor: AppColors.ink, fontFamily: font)),
    iconTheme: const IconThemeData(color: AppColors.ink),
    dividerTheme: const DividerThemeData(color: AppColors.line, thickness: 1, space: 1),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.paper,
      foregroundColor: AppColors.ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleSpacing: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(fontFamily: font, fontSize: 18, fontWeight: FontWeight.w700, letterSpacing: -0.4, color: AppColors.ink),
    ),
    actionIconTheme: ActionIconThemeData(backButtonIconBuilder: (_) => const Icon(Icons.arrow_back_ios_new_rounded, size: 20)),
    inputDecorationTheme: InputDecorationTheme(
      isDense: true,
      filled: true,
      fillColor: AppColors.fill,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      hintStyle: const TextStyle(color: AppColors.ink4, fontSize: 16, fontWeight: FontWeight.w400),
      prefixIconColor: AppColors.ink3,
      suffixIconColor: AppColors.ink3,
      border: _outline(Colors.transparent),
      enabledBorder: _outline(Colors.transparent),
      focusedBorder: _outline(AppColors.pri),
      errorBorder: _outline(AppColors.red),
      focusedErrorBorder: _outline(AppColors.red),
      errorStyle: const TextStyle(color: AppColors.red, fontSize: 13, fontWeight: FontWeight.w600),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.pri,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        textStyle: const TextStyle(fontFamily: font, fontSize: 15.5, fontWeight: FontWeight.w700, letterSpacing: -0.3),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        backgroundColor: AppColors.fill,
        foregroundColor: AppColors.ink,
        side: BorderSide.none,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        textStyle: const TextStyle(fontFamily: font, fontSize: 15.5, fontWeight: FontWeight.w600, letterSpacing: -0.3),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.ink2,
        textStyle: const TextStyle(fontFamily: font, fontSize: 15, fontWeight: FontWeight.w600, letterSpacing: -0.3),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    ),
    listTileTheme: const ListTileThemeData(
      iconColor: AppColors.ink2,
      titleTextStyle: TextStyle(fontFamily: font, fontSize: 16.5, fontWeight: FontWeight.w600, letterSpacing: -0.3, color: AppColors.ink),
      subtitleTextStyle: TextStyle(fontFamily: font, fontSize: 13.5, letterSpacing: -0.2, color: AppColors.ink3),
    ),
    checkboxTheme: CheckboxThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      side: const BorderSide(color: AppColors.line2, width: 1.5),
    ),
    tabBarTheme: const TabBarThemeData(
      labelColor: AppColors.ink,
      unselectedLabelColor: AppColors.ink3,
      indicatorColor: AppColors.ink,
      indicatorSize: TabBarIndicatorSize.tab,
      dividerColor: AppColors.line,
      labelStyle: TextStyle(fontFamily: font, fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: -0.3),
      unselectedLabelStyle: TextStyle(fontFamily: font, fontSize: 16, fontWeight: FontWeight.w500, letterSpacing: -0.3),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.pri,
      linearTrackColor: AppColors.line,
      circularTrackColor: Colors.transparent,
      strokeWidth: 3,
      strokeCap: StrokeCap.round,
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: AppColors.pri,
      foregroundColor: Colors.white,
      elevation: 3,
      focusElevation: 3,
      hoverElevation: 4,
      highlightElevation: 3,
      shape: CircleBorder(),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: AppColors.paper,
      surfaceTintColor: Colors.transparent,
      elevation: 6,
      shadowColor: const Color(0x33191F28),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: const Color(0xFF333D4B),
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      contentTextStyle: const TextStyle(fontFamily: font, fontSize: 15, fontWeight: FontWeight.w600, letterSpacing: -0.3, color: Colors.white),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.paper,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: AppColors.line2,
      dragHandleSize: Size(40, 4),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.sheet))),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.paper,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.sheet)),
      titleTextStyle: const TextStyle(fontFamily: font, fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: -0.4, color: AppColors.ink),
      contentTextStyle: const TextStyle(fontFamily: font, fontSize: 15, height: 1.55, letterSpacing: -0.2, color: AppColors.ink2),
    ),
    datePickerTheme: const DatePickerThemeData(backgroundColor: AppColors.paper, surfaceTintColor: Colors.transparent, headerForegroundColor: AppColors.ink),
  );
}

OutlineInputBorder _outline(Color c) => OutlineInputBorder(
  borderRadius: BorderRadius.circular(AppRadius.input),
  borderSide: BorderSide(color: c, width: 1.5),
);

/// 머티리얼 기본 글자 간격은 한글에서 벌어져 보인다. 모든 단계의 간격을 조금 좁힌다.
TextTheme _tighten(TextTheme t) {
  TextStyle? s(TextStyle? style, double spacing) => style?.copyWith(letterSpacing: spacing);
  return t.copyWith(
    displayLarge: s(t.displayLarge, -0.8),
    displayMedium: s(t.displayMedium, -0.8),
    displaySmall: s(t.displaySmall, -0.6),
    headlineLarge: s(t.headlineLarge, -0.6),
    headlineMedium: s(t.headlineMedium, -0.5),
    headlineSmall: s(t.headlineSmall, -0.5),
    titleLarge: s(t.titleLarge, -0.4),
    titleMedium: s(t.titleMedium, -0.3),
    titleSmall: s(t.titleSmall, -0.2),
    bodyLarge: s(t.bodyLarge, -0.3),
    bodyMedium: s(t.bodyMedium, -0.2),
    bodySmall: s(t.bodySmall, -0.1),
    labelLarge: s(t.labelLarge, -0.2),
    labelMedium: s(t.labelMedium, -0.1),
    labelSmall: s(t.labelSmall, -0.1),
  );
}

/// 화면 제목 · 섹션 제목 · 본문 크기.
abstract final class AppText {
  static const h1 = TextStyle(fontSize: 26, fontWeight: FontWeight.w700, letterSpacing: -0.8, height: 1.3);
  static const h2 = TextStyle(fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: -0.5);
  static const title = TextStyle(fontSize: 17, fontWeight: FontWeight.w700, letterSpacing: -0.4);
  static const body = TextStyle(fontSize: 15, height: 1.55);
  static const lead = TextStyle(fontSize: 15, color: AppColors.ink2, height: 1.55);
  static const label = TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700);
  static const small = TextStyle(fontSize: 13, color: AppColors.ink3);
}

/// 마우스로도 끌어서 넘길 수 있게 하고(PC 브라우저의 가로 목록), 스크롤 막대는 숨긴다.
class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => const {
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.trackpad,
    PointerDeviceKind.stylus,
    PointerDeviceKind.invertedStylus,
  };

  @override
  Widget buildScrollbar(BuildContext context, Widget child, ScrollableDetails details) => child;
}
