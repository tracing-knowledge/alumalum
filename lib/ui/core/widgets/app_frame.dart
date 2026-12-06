import 'package:flutter/material.dart';

import '../theme.dart';

/// 넓은 화면(PC 브라우저)에서는 휴대폰 너비로 가운데에 띄운다. 좁은 화면에서는 그대로 꽉 채운다.
class AppFrame extends StatelessWidget {
  const AppFrame({super.key, required this.child});

  final Widget child;

  static const width = 480.0;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    if (mq.size.width <= width + 40) return child;
    return ColoredBox(
      color: const Color(0xFFE9ECEF),
      child: Center(
        child: Container(
          width: width,
          clipBehavior: Clip.hardEdge,
          decoration: const BoxDecoration(
            color: AppColors.paper,
            boxShadow: [BoxShadow(color: Color(0x14191F28), blurRadius: 40)],
          ),
          // 안쪽 화면이 창 너비가 아니라 틀 너비를 기준으로 자리를 잡게 한다
          child: MediaQuery(
            data: mq.copyWith(size: Size(width, mq.size.height)),
            child: child,
          ),
        ),
      ),
    );
  }
}
