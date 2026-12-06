import 'package:alumalum/ui/core/theme.dart';
import 'package:alumalum/ui/core/widgets/app_button.dart';
import 'package:alumalum/ui/core/widgets/app_frame.dart';
import 'package:alumalum/ui/core/widgets/choices.dart';
import 'package:alumalum/ui/core/widgets/tappable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// v0.5 디자인 다듬기에서 정한 공통 부품의 동작: 고를 때 크기가 변하지 않는다, 누르면 작아진다, PC 에서는 휴대폰 너비로 띄운다.

Future<void> _pump(WidgetTester t, Widget child) => t.pumpWidget(
  MaterialApp(
    theme: buildAppTheme(),
    home: Scaffold(body: Center(child: child)),
  ),
);

void main() {
  testWidgets('칩 · 선택 상자는 고르기 전과 후의 크기가 같다(옆 칩이 밀리지 않는다)', (t) async {
    Future<List<Size>> sizes(bool selected) async {
      await _pump(
        t,
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            PillChip('서술형이 약해요', selected: selected, onTap: () {}),
            OptionBox('한 학기 선행', pill: true, selected: selected, onTap: () {}),
            OptionBox('채팅', selected: selected, onTap: () {}),
          ],
        ),
      );
      await t.pumpAndSettle();
      return [t.getSize(find.byType(PillChip)), for (final w in t.widgetList(find.byType(OptionBox))) t.getSize(find.byWidget(w))];
    }

    expect(await sizes(true), await sizes(false));
  });

  testWidgets('누를 수 있는 면과 버튼은 누르는 동안 작아졌다가 손을 떼면 돌아온다', (t) async {
    var taps = 0;
    await _pump(
      t,
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Tappable(color: AppColors.fill, radius: 16, onTap: () => taps++, child: const SizedBox(width: 200, height: 80)),
          AppButton('확인', expand: false, onPressed: () => taps++),
        ],
      ),
    );
    double scaleOf(Finder f) => t.widget<AnimatedScale>(find.ancestor(of: f, matching: find.byType(AnimatedScale)).first).scale;

    for (final target in [find.byType(InkWell).first, find.text('확인')]) {
      expect(scaleOf(target), 1);
      final g = await t.startGesture(t.getCenter(target));
      await t.pump(const Duration(milliseconds: 200));
      expect(scaleOf(target), lessThan(1), reason: '누르는 동안 작아진다');
      await g.up();
      await t.pumpAndSettle();
      expect(scaleOf(target), 1);
    }
    expect(taps, 2);
  });

  testWidgets('넓은 화면에서는 휴대폰 너비로 가운데에 띄우고, 좁은 화면에서는 그대로 채운다', (t) async {
    addTearDown(t.view.reset);
    t.view.devicePixelRatio = 1;
    Future<Size> inner(Size screen) async {
      t.view.physicalSize = screen;
      late Size seen;
      await t.pumpWidget(
        MaterialApp(
          builder: (context, child) => AppFrame(child: child!),
          home: Builder(
            builder: (context) {
              seen = MediaQuery.sizeOf(context);
              return const SizedBox.expand();
            },
          ),
        ),
      );
      return seen;
    }

    expect(await inner(const Size(1280, 800)), const Size(AppFrame.width, 800), reason: 'PC 브라우저');
    expect(await inner(const Size(390, 844)), const Size(390, 844), reason: '휴대폰');
  });
}
