import 'package:flutter/material.dart';

import '../theme.dart';

/// 누를 수 있는 면(카드 · 줄 · 칩). 누르는 동안 살짝 작아졌다가 손을 떼면 돌아온다.
/// 목록을 밀 때는 눌림이 취소되어 원래 크기로 돌아온다.
class Tappable extends StatefulWidget {
  const Tappable({super.key, required this.child, required this.onTap, this.color = Colors.transparent, this.radius = 0, this.shape, this.scale = .97});

  final Widget child;
  final VoidCallback? onTap;
  final Color color;
  final double radius;

  /// 테두리가 있는 모양. 주면 [radius] 대신 쓴다.
  final ShapeBorder? shape;

  /// 눌렀을 때 크기. 넓은 카드는 .98 정도로 덜 줄인다.
  final double scale;

  @override
  State<Tappable> createState() => _TappableState();
}

class _TappableState extends State<Tappable> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final shape = widget.shape ?? RoundedRectangleBorder(borderRadius: BorderRadius.circular(widget.radius));
    return AnimatedScale(
      scale: _down ? widget.scale : 1,
      duration: Duration(milliseconds: _down ? 90 : 220),
      curve: Curves.easeOutCubic,
      child: Material(
        color: widget.color,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          customBorder: shape,
          onTap: widget.onTap,
          onHighlightChanged: widget.onTap == null ? null : (v) => setState(() => _down = v),
          child: widget.child,
        ),
      ),
    );
  }
}

/// 불러오는 동안 자리를 잡아 두는 회색 면. 천천히 깜빡인다.
class Skeleton extends StatefulWidget {
  const Skeleton({super.key, this.width, this.height = 16, this.radius = 8});

  final double? width;
  final double height;
  final double radius;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween(begin: .55, end: 1.0).animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut)),
      child: Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(color: AppColors.line, borderRadius: BorderRadius.circular(widget.radius)),
      ),
    );
  }
}
