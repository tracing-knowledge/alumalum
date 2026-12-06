import 'package:flutter/material.dart';

import '../theme.dart';

/// 버튼 색. primary 는 화면의 주 동작, soft 는 입력칸 옆 보조 동작(연한 파랑), outline 은 회색 면 버튼.
enum ButtonTone { primary, soft, dark, outline, strongOutline, amber, green, red }

/// 앱 공통 버튼. 큰 버튼(56)은 화면 아래 확인 버튼, md(48)·sm(40)은 카드 안 버튼.
/// 누르는 동안 살짝 작아진다.
class AppButton extends StatefulWidget {
  const AppButton(this.label, {super.key, required this.onPressed, this.tone = ButtonTone.primary, this.icon, this.height = 56, this.expand = true});

  final String label;
  final VoidCallback? onPressed;
  final ButtonTone tone;
  final IconData? icon;
  final double height;
  final bool expand;

  @override
  State<AppButton> createState() => _AppButtonState();
}

class _AppButtonState extends State<AppButton> {
  late final _states = WidgetStatesController()..addListener(_onStates);
  bool _down = false;

  void _onStates() {
    final down = _states.value.contains(WidgetState.pressed);
    if (down != _down) setState(() => _down = down);
  }

  @override
  void dispose() {
    _states.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tone = widget.tone;
    final (bg, fg, border) = switch (tone) {
      ButtonTone.primary => (AppColors.pri, Colors.white, null),
      ButtonTone.soft => (AppColors.priLight, AppColors.pri, null),
      ButtonTone.dark => (AppColors.ink, Colors.white, null),
      ButtonTone.outline => (AppColors.fill, AppColors.ink, null),
      ButtonTone.strongOutline => (AppColors.paper, AppColors.ink, AppColors.ink),
      ButtonTone.amber => (AppColors.amber, AppColors.amberText, null),
      ButtonTone.green => (AppColors.green, Colors.white, null),
      ButtonTone.red => (AppColors.red, Colors.white, null),
    };
    final small = widget.height < 50;
    final child = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.icon != null) ...[Icon(widget.icon, size: small ? 18 : 20), const SizedBox(width: 6)],
        Flexible(child: Text(widget.label, maxLines: 1, overflow: TextOverflow.ellipsis)),
      ],
    );
    return AnimatedScale(
      scale: _down ? .97 : 1,
      duration: Duration(milliseconds: _down ? 90 : 220),
      curve: Curves.easeOutCubic,
      child: SizedBox(
        height: widget.height,
        width: widget.expand ? double.infinity : null,
        child: FilledButton(
          onPressed: widget.onPressed,
          statesController: _states,
          style: FilledButton.styleFrom(
            backgroundColor: bg,
            foregroundColor: fg,
            // 꺼진 버튼은 같은 색을 옅게: 흰 바탕에 섞은 색이라 뒤가 비치지 않는다
            disabledBackgroundColor: Color.alphaBlend(bg.withValues(alpha: .38), AppColors.paper),
            disabledForegroundColor: fg.withValues(alpha: .85),
            minimumSize: Size(0, widget.height),
            padding: EdgeInsets.symmetric(horizontal: small ? 14 : 20),
            textStyle: TextStyle(fontFamily: 'Pretendard', fontSize: small ? 15 : 17, fontWeight: FontWeight.w700, letterSpacing: -0.3),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(small ? 12 : AppRadius.button),
              side: border == null ? BorderSide.none : BorderSide(color: border, width: 1.5),
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// 화면 맨 아래 고정 버튼 영역. 키보드가 올라오면 함께 올라간다.
/// [line] 이면 위쪽 내용과 경계를 둔다: 흰 화면에서는 내용이 버튼 아래로 옅게 사라지고, 회색 화면에서는 얇은 선을 긋는다.
class BottomAction extends StatelessWidget {
  const BottomAction({super.key, required this.child, this.note, this.line = true});

  final Widget child;
  final String? note;
  final bool line;

  @override
  Widget build(BuildContext context) {
    final onGray = Scaffold.maybeOf(context)?.widget.backgroundColor == AppColors.bg;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        if (line && !onGray)
          const Positioned(
            left: 0,
            right: 0,
            top: -20,
            height: 20,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x00FFFFFF), Colors.white]),
                ),
              ),
            ),
          ),
        Container(
          decoration: BoxDecoration(
            color: AppColors.paper,
            border: line && onGray ? const Border(top: BorderSide(color: AppColors.line)) : null,
          ),
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (note != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(note!, textAlign: TextAlign.center, style: AppText.small),
                  ),
                child,
              ],
            ),
          ),
        ),
      ],
    );
  }
}
