import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../domain/models/demo.dart';
import '../../../domain/models/user_profile.dart';
import '../../core/theme.dart';
import '../../core/widgets/academy_tile.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/back_or_home.dart';
import '../../core/widgets/choices.dart';
import '../../core/widgets/form_bits.dart';
import '../demo/demo_store.dart';
import '../demo/demo_widgets.dart';
import '../session/session_view_model.dart';
import 'plan_data.dart';

/// 제휴처 할인율(%). 회원이면 기본 할인, PLUS 회원이면 더 크게.
const kMemberPercent = 5;
const kPlusPercent = 10;

const _catIcons = {'교재': Icons.menu_book_rounded, '학습용품': Icons.timer_outlined, '문구': Icons.edit_rounded};

/// 제휴 혜택(교수님 피드백 261130: 확장성). 교재 · 학습용품 · 문구 제휴처에서 회원은 할인을 받고,
/// 알음알음은 제휴 수수료를 받는 모델을 보여 준다. 시연용이라 제휴처는 가상 이름이고 실제로 주문되지 않는다.
class PartnersScreen extends StatefulWidget {
  const PartnersScreen({super.key});

  @override
  State<PartnersScreen> createState() => _PartnersScreenState();
}

class _PartnersScreenState extends State<PartnersScreen> {
  String _cat = '전체';

  @override
  Widget build(BuildContext context) {
    final store = context.watch<DemoStore>();
    final staff = context.watch<SessionViewModel>().profile?.role == UserRole.staff;
    final rate = store.plusActive ? kPlusPercent : kMemberPercent;
    final partners = DemoStore.partners.where((p) => _cat == '전체' || p.cat == _cat).toList();
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(leading: const BackOrHome(), title: const Text('제휴 혜택')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 28),
        children: [
          Container(
            color: AppColors.paper,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in ['전체', ..._catIcons.keys]) PillChip(c, selected: _cat == c, onTap: () => setState(() => _cat = c)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const DemoNote(text: '시연용 예시예요. 제휴처는 가상이고 주문되지 않아요.'),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: WhiteCard(
              padding: const EdgeInsets.fromLTRB(16, 16, 8, 16),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(color: AppColors.priLight, borderRadius: BorderRadius.circular(14)),
                    child: const Icon(Icons.local_offer_rounded, color: AppColors.pri),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('회원 할인 $rate%', style: AppText.title),
                        Text(store.plusActive ? 'PLUS 회원 할인이 적용되고 있어요.' : 'PLUS 회원은 $kPlusPercent%까지 할인받아요.', style: AppText.small),
                      ],
                    ),
                  ),
                  if (!store.plusActive)
                    TextButton(
                      onPressed: () => context.push('/plans'),
                      child: const Text('PLUS 보기', style: TextStyle(fontWeight: FontWeight.w700)),
                    )
                  else
                    const SizedBox(width: 8),
                ],
              ),
            ),
          ),
          if (staff)
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: InfoBox(onGray: true, '학원은 제휴 업체 서비스를 함께 이용하면 BIZ 요금을 $kPartnerBundlePercent% 더 할인받아요.'),
            ),
          if (_cat == '전체' || _cat == '교재')
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: WhiteCard(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('이번 학기 교재', style: AppText.title),
                    const Text('다니는 학원의 수업 교재를 제휴가로 살 수 있어요.', style: AppText.small),
                    const SizedBox(height: 6),
                    for (final (i, b) in DemoStore.textbooks.indexed) _BookRow(b, rate: rate, first: i == 0),
                  ],
                ),
              ),
            ),
          for (final p in partners)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: _PartnerCard(p, rate: rate, claimed: store.coupons.contains(p.id), onClaim: () => store.claimCoupon(p)),
            ),
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 4, 20, 0),
            child: Text('제휴처에서 받는 수수료의 일부를 회원 할인으로 돌려드려요.', style: AppText.small),
          ),
        ],
      ),
    );
  }
}

/// 수업 교재 한 줄: 정가(취소선)와 제휴가
class _BookRow extends StatelessWidget {
  const _BookRow(this.book, {required this.rate, required this.first});

  final Textbook book;
  final int rate;
  final bool first;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: first
          ? null
          : const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.line)),
            ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(book.title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                Text(book.academy, style: AppText.small),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                wonComma(book.price),
                style: const TextStyle(fontSize: 12.5, color: AppColors.ink3, decoration: TextDecoration.lineThrough, decorationColor: AppColors.ink3),
              ),
              Text(
                wonComma(book.price * (100 - rate) ~/ 100),
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, fontFeatures: [FontFeature.tabularFigures()]),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PartnerCard extends StatelessWidget {
  const _PartnerCard(this.partner, {required this.rate, required this.claimed, required this.onClaim});

  final Partner partner;
  final int rate;
  final bool claimed;
  final VoidCallback onClaim;

  @override
  Widget build(BuildContext context) {
    final code = '${partner.code}-$rate';
    return WhiteCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: AppColors.fill, borderRadius: BorderRadius.circular(14)),
                child: Icon(_catIcons[partner.cat] ?? Icons.storefront_rounded, color: AppColors.ink2),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(partner.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                        Tag(partner.cat, tone: TagTone.gray),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(partner.desc, style: AppText.small.copyWith(height: 1.45)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (!claimed)
            AppButton('$rate% 할인 코드 받기', tone: ButtonTone.soft, height: 46, onPressed: onClaim)
          else
            Container(
              padding: const EdgeInsets.fromLTRB(14, 8, 4, 8),
              decoration: BoxDecoration(color: AppColors.greenLight, borderRadius: BorderRadius.circular(14)),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '할인 코드 · $rate%',
                          style: AppText.small.copyWith(color: AppColors.green, fontWeight: FontWeight.w700),
                        ),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(code, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, letterSpacing: 1)),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: '코드 복사',
                    icon: const Icon(Icons.copy_outlined, size: 20, color: AppColors.green),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: code));
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('코드를 복사했어요. 제휴처 결제 화면에 넣어 주세요')));
                    },
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
