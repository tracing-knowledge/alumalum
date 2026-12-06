import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme.dart';
import '../../core/widgets/academy_tile.dart';
import '../../core/widgets/app_button.dart';
import 'plan_data.dart';

/// 할인 코드 안내 팝업(교수님 피드백 261130: 첫 이용자 프로모션).
/// 가입을 마친 첫 화면에서 한 번 뜨고([welcome]), 요금제 화면의 혜택 배너를 눌러도 같은 안내가 열린다.
/// [action] 을 누르면 [onAction] 을 부르고 닫는다.
Future<void> showPromoDialog(BuildContext context, PromoCode promo, {bool welcome = false, required String action, VoidCallback? onAction}) {
  return showDialog<void>(
    context: context,
    useRootNavigator: true,
    builder: (dialog) => Dialog(
      backgroundColor: AppColors.paper,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.sheet)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 26, 22, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: const BoxDecoration(color: AppColors.priLight, shape: BoxShape.circle),
                child: const Icon(Icons.card_giftcard_rounded, color: AppColors.pri, size: 30),
              ),
              const SizedBox(height: 14),
              Text(welcome ? '가입을 환영해요' : '혜택 안내', style: AppText.h2, textAlign: TextAlign.center),
              const SizedBox(height: 4),
              Text(promo.title, style: AppText.lead, textAlign: TextAlign.center),
              const SizedBox(height: 18),
              _Coupon(promo),
              const SizedBox(height: 18),
              AppButton(
                action,
                height: 52,
                onPressed: () {
                  Navigator.of(dialog).pop();
                  onAction?.call();
                },
              ),
              TextButton(
                onPressed: () => Navigator.of(dialog).pop(),
                child: const Text('나중에', style: TextStyle(color: AppColors.ink3, fontSize: 15)),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// 할인 코드와 정가 → 할인가를 적은 쿠폰 상자
class _Coupon extends StatefulWidget {
  const _Coupon(this.promo);

  final PromoCode promo;

  @override
  State<_Coupon> createState() => _CouponState();
}

class _CouponState extends State<_Coupon> {
  bool _copied = false;

  @override
  Widget build(BuildContext context) {
    final promo = widget.promo;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 14),
      decoration: BoxDecoration(color: AppColors.fill, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('할인 코드', style: AppText.small),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(promo.code, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, letterSpacing: 1)),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: _copied ? '복사했어요' : '코드 복사',
                icon: Icon(_copied ? Icons.check_rounded : Icons.copy_rounded, size: 20, color: _copied ? AppColors.green : AppColors.ink2),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: promo.code));
                  setState(() => _copied = true);
                },
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.only(right: 8),
            child: Divider(height: 18, color: AppColors.line),
          ),
          // 정가에 취소선을 긋고 바로 아래에 할인가를 크게 보인다(요금제 카드와 같은 순서).
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                '정가 월 ${wonComma(promo.price.list)}',
                style: const TextStyle(fontSize: 17, color: AppColors.ink3, decoration: TextDecoration.lineThrough, decorationColor: AppColors.ink3),
              ),
              Tag('${promo.price.percentOff}% 할인', tone: TagTone.red),
            ],
          ),
          const SizedBox(height: 2),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '${promo.price.saleNote} ',
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                    ),
                    TextSpan(
                      text: promo.saleText,
                      style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w800, letterSpacing: -1, color: AppColors.pri),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (promo.base.isNotEmpty) Text('${promo.base} 요금제 기준', style: AppText.small),
        ],
      ),
    );
  }
}
