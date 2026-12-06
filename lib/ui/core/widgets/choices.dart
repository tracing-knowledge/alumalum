import 'package:flutter/material.dart';

import '../theme.dart';

const _fade = Duration(milliseconds: 160);

/// 알약 모양 칩. 회색 면이고, 고르면 검정 바탕 흰 글자(관심 과목 · 필터 칩). ghost 는 "+ 자녀 추가" 같은 보조 칩.
/// 고를 때 옆 칩이 밀리지 않도록 글자 굵기는 바꾸지 않고 색만 바꾼다.
class PillChip extends StatelessWidget {
  const PillChip(this.label, {super.key, required this.selected, required this.onTap, this.icon, this.ghost = false});

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final bool ghost;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Colors.white : (ghost ? AppColors.ink3 : AppColors.ink2);
    return AnimatedContainer(
      duration: _fade,
      height: 38,
      decoration: ShapeDecoration(
        color: selected ? AppColors.ink : (ghost ? AppColors.paper : AppColors.fill),
        shape: StadiumBorder(side: ghost && !selected ? const BorderSide(color: AppColors.line2, width: 1.2) : BorderSide.none),
      ),
      child: Material(
        type: MaterialType.transparency,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: label.isEmpty ? 11 : 15),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) Icon(icon, size: 18, color: selected ? Colors.white : AppColors.ink),
                if (icon != null && label.isNotEmpty) const SizedBox(width: 5),
                if (label.isNotEmpty)
                  Text(
                    label,
                    style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: fg),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 선택 상자. 회색 면이고, 고르면 연한 파랑 바탕 + 파랑 테두리(직책 · 대상 나이 · 학원 규모).
class OptionBox extends StatelessWidget {
  const OptionBox(this.label, {super.key, required this.selected, required this.onTap, this.sub, this.pill = false, this.height = 48});

  final String label;
  final String? sub;
  final bool selected;
  final bool pill;
  final double height;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(pill ? 999 : 14);
    return AnimatedContainer(
      duration: _fade,
      decoration: BoxDecoration(
        color: selected ? AppColors.priLight : AppColors.fill,
        borderRadius: radius,
        // 고르지 않았을 때도 같은 두께의 투명 테두리를 둬서 고를 때 크기가 변하지 않는다
        border: Border.all(color: selected ? AppColors.pri : Colors.transparent, width: 1.5),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          // Container(alignment:) 는 줄바꿈 배치(Wrap) 안에서 가로를 꽉 채운다. 최소 높이만 주고 너비는 글자에 맞춘다.
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: (pill ? 38 : height) - 3),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 13, vertical: sub == null ? 0 : 7),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: selected ? AppColors.pri : AppColors.ink2),
                  ),
                  if (sub != null) Text(sub!, style: TextStyle(fontSize: 12.5, color: selected ? AppColors.pri : AppColors.ink3)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 회색 바탕 안에서 흰 알약이 움직이는 세그먼트(학년 초등/중등/고등 · 월/주/일).
class Segmented extends StatelessWidget {
  const Segmented({super.key, required this.items, required this.selected, required this.onChanged});

  final List<String> items;
  final String selected;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: AppColors.fill, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          for (final it in items)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(it),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: it == selected ? AppColors.paper : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: it == selected ? const [BoxShadow(color: Color(0x1A191F28), blurRadius: 4, offset: Offset(0, 1))] : null,
                  ),
                  child: Text(
                    it,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: it == selected ? FontWeight.w700 : FontWeight.w500,
                      color: it == selected ? AppColors.ink : AppColors.ink3,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
