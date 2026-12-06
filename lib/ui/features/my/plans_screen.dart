import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../domain/models/user_profile.dart';
import '../../core/theme.dart';
import '../../core/widgets/academy_tile.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/back_or_home.dart';
import '../../core/widgets/form_bits.dart';
import '../../core/widgets/tappable.dart';
import '../demo/demo_store.dart';
import '../demo/demo_widgets.dart';
import '../session/session_view_model.dart';
import 'plan_data.dart';
import 'promo_dialog.dart';

/// 알음알음 요금제 안내. 안내와 시연만 하고 결제는 없다. 가격 · 혜택 · 할인 코드는 plan_data.dart 에서 고친다.
/// 교수님 피드백(261130): 정가를 먼저 보이고 할인가를 제안한다. 학원은 무료 입점 → Standard → Premium,
/// 학부모 PLUS 는 1개월 무료 체험. 가입 때 받은 할인 코드를 여기서 적용한다.
/// 회원 유형에 맞는 요금제만 보인다: 학원 관계자는 BIZ, 학부모 · 학생은 PLUS.
class PlansScreen extends StatefulWidget {
  const PlansScreen({super.key});

  @override
  State<PlansScreen> createState() => _PlansScreenState();
}

class _PlansScreenState extends State<PlansScreen> {
  String _code = '';
  String? _codeError;
  PromoCode? _applied;

  void _startTrial() {
    context.read<DemoStore>().startPlusTrial();
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('PLUS 1개월 무료 체험이 시작됐어요')));
  }

  void _applyCode(UserRole? role) {
    hideKeyboard();
    final promo = promoOf(_code);
    setState(() {
      _applied = promo;
      _codeError = promo == null ? '올바르지 않은 코드예요. 다시 확인해 주세요' : null;
    });
    if (promo?.plan == 'plus' && role == UserRole.parent) context.read<DemoStore>().startPlusTrial();
  }

  @override
  Widget build(BuildContext context) {
    final role = context.watch<SessionViewModel>().profile?.role;
    final store = context.watch<DemoStore>();
    final parent = role == UserRole.parent;
    final plus = role != UserRole.staff;
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(leading: const BackOrHome(), title: const Text('알음알음 요금제')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          if (plus) ...[
            _PromoBanner(
              kPlusPromo,
              onTap: () => showPromoDialog(
                context,
                kPlusPromo,
                action: parent && !store.plusActive ? '무료 체험 시작하기' : '확인',
                onAction: parent && !store.plusActive ? _startTrial : null,
              ),
            ),
            const SizedBox(height: 14),
            _PlanCard(
              kPlusPlan,
              accent: AppColors.pri,
              tint: AppColors.priLight,
              footer: !parent
                  ? null
                  : store.plusActive
                  ? _StateBox(
                      '무료 체험 중 · ${store.plusDaysLeft}일 남음',
                      '체험이 끝나면 ${kPlusPlan.price.list == 0 ? '무료' : '월 ${wonComma(kPlusPlan.price.list)}'}이에요. 시연용이라 결제는 없어요.',
                    )
                  : AppButton('1개월 무료 체험 시작하기', height: 48, onPressed: _startTrial),
            ),
          ] else ...[
            _PromoBanner(kBizPromo, onTap: () => showPromoDialog(context, kBizPromo, action: '확인')),
            const SizedBox(height: 14),
            const InfoBox(onGray: true, '기본 입점은 무료예요. 학원 정보를 먼저 알리고, 더 넓게 홍보하고 싶을 때 요금제를 고르세요.'),
            for (final p in kBizPlans) ...[
              const SizedBox(height: 14),
              _PlanCard(
                p,
                accent: AppColors.green,
                tint: AppColors.greenLight,
                footer: p.price.free
                    ? (store.bizPlan == null ? const _StateBox('이용 중', '가입한 학원은 무료 입점으로 시작해요.') : null)
                    : store.bizPlan == p.id
                    ? const _StateBox('신청됨', '담당자가 안내드릴 예정이에요. 시연용이라 결제는 없어요.')
                    : AppButton(
                        '할인가로 신청하기',
                        tone: ButtonTone.green,
                        height: 48,
                        onPressed: () {
                          store.applyBiz(p.id);
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${p.name} 신청됐어요')));
                        },
                      ),
              ),
            ],
            const SizedBox(height: 14),
            const _BundleNote(),
          ],
          const SizedBox(height: 14),
          WhiteCard(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('할인 코드 · 초대 코드', style: AppText.title),
                const SizedBox(height: 2),
                const Text('가입 때 받은 할인 코드나 초대 코드를 입력하세요.', style: AppText.small),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: AppTextField(
                        fieldKey: const Key('promoCode'),
                        hint: '예) ${(plus ? kPlusPromo : kBizPromo).code}',
                        maxLength: 30,
                        error: _codeError,
                        onChanged: (v) => _code = v,
                      ),
                    ),
                    const SizedBox(width: 10),
                    AppButton('적용', tone: ButtonTone.soft, height: 52, expand: false, onPressed: () => _applyCode(role)),
                  ],
                ),
                if (_applied != null) ...[
                  const SizedBox(height: 12),
                  _StateBox(
                    '${_applied!.title} 적용',
                    '${_applied!.rate} · ${_applied!.detail}\n${switch ((_applied!.plan, role)) {
                      ('plus', UserRole.parent) => 'PLUS 1개월 무료 체험이 시작됐어요.',
                      ('plus', _) => 'PLUS는 학부모 회원 요금제예요.',
                      (_, UserRole.staff) => '위 요금제를 신청하면 할인가가 적용돼요.',
                      _ => 'BIZ는 학원 사업자 요금제예요.',
                    }}',
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (!plus)
            const Padding(
              padding: EdgeInsets.fromLTRB(4, 0, 4, 8),
              child: Text('출시 기념 할인은 가입 후 첫 $kLaunchMonths개월에 적용되고, ${kLaunchMonths + 1}개월 차부터 정가가 적용돼요.', style: AppText.small),
            ),
          const DemoNote(padding: EdgeInsets.symmetric(horizontal: 4), text: '시연용 안내 화면이에요. 결제는 연결되어 있지 않아요.'),
        ],
      ),
    );
  }
}

/// 가입 혜택 배너. 누르면 할인 코드와 할인율을 다시 보여 준다.
class _PromoBanner extends StatelessWidget {
  const _PromoBanner(this.promo, {required this.onTap});

  final PromoCode promo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tappable(
      color: AppColors.amberLight,
      radius: AppRadius.card,
      scale: .98,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 12, 16),
        child: Row(
          children: [
            const Icon(Icons.card_giftcard_rounded, color: AppColors.amberText),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '가입 혜택 · ${promo.title}',
                    style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: AppColors.amberText),
                  ),
                  Text('${promo.rate} · 코드 ${promo.code}', style: const TextStyle(fontSize: 13.5, color: AppColors.amberText)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.amberText),
          ],
        ),
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard(this.plan, {required this.accent, required this.tint, this.footer});

  final Plan plan;
  final Color accent, tint;

  /// 카드 아래 버튼이나 상태 안내
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final price = plan.price;
    final big = TextStyle(fontSize: 28, fontWeight: FontWeight.w700, letterSpacing: -0.8, color: accent);
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
      decoration: BoxDecoration(color: AppColors.paper, borderRadius: BorderRadius.circular(AppRadius.card)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(plan.name, style: AppText.title.copyWith(fontSize: 18))),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(7)),
                child: Text(
                  plan.target,
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: accent),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (price.sale != null) ...[
            // 정가를 먼저 보이고(취소선) 바로 아래에 할인가를 크게 보인다.
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  '정가 월 ${wonComma(price.list)}',
                  style: const TextStyle(fontSize: 15, color: AppColors.ink3, decoration: TextDecoration.lineThrough, decorationColor: AppColors.ink3),
                ),
                Tag('${price.percentOff}% 할인', tone: TagTone.red),
              ],
            ),
            const SizedBox(height: 2),
            Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('월 ${wonComma(price.sale!)}', style: big),
                if (price.saleNote.isNotEmpty)
                  Text(
                    price.saleNote,
                    style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: AppColors.ink2),
                  ),
              ],
            ),
            if (price.after.isNotEmpty) Text(price.after, style: AppText.small),
          ] else
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(price.free ? '0원' : '월 ${wonComma(price.list)}', style: big),
                if (plan.trial.isNotEmpty) Tag(plan.trial, tone: TagTone.green),
                if (price.free)
                  const Text(
                    '기간 제한 없음',
                    style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: AppColors.ink2),
                  ),
              ],
            ),
          const SizedBox(height: 14),
          for (final it in plan.items)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(Icons.check_rounded, size: 19, color: accent),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(it, style: const TextStyle(fontSize: 15, height: 1.45))),
                ],
              ),
            ),
          if (footer != null) ...[const SizedBox(height: 6), footer!],
        ],
      ),
    );
  }
}

/// 초록 상태 상자(체험 중 · 신청됨 · 코드 적용)
class _StateBox extends StatelessWidget {
  const _StateBox(this.title, this.body);

  final String title, body;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: AppColors.greenLight, borderRadius: BorderRadius.circular(14)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(Icons.check_circle_rounded, size: 18, color: AppColors.green),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: AppColors.green),
                ),
                Text(body, style: AppText.small.copyWith(color: AppColors.ink2, height: 1.45)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 제휴 업체 서비스를 함께 쓰는 학원의 추가 할인 안내
class _BundleNote extends StatelessWidget {
  const _BundleNote();

  @override
  Widget build(BuildContext context) {
    return WhiteCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(color: AppColors.greenLight, borderRadius: BorderRadius.circular(13)),
            child: const Icon(Icons.handshake_rounded, color: AppColors.green, size: 22),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('제휴 업체와 함께 쓰면 $kPartnerBundlePercent% 추가 할인', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
                SizedBox(height: 2),
                Text('교재 · 셔틀 · 문구 제휴 업체 서비스를 함께 이용하는 학원은 BIZ 요금을 $kPartnerBundlePercent% 더 할인해요.', style: AppText.small),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
