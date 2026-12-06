import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../data/repositories/user_repository.dart';
import '../../../domain/models/user_profile.dart';
import '../../core/theme.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/interest_picker.dart';
import '../demo/demo_widgets.dart';
import '../home/view_models/academy_search_view_model.dart';
import '../session/session_view_model.dart';

/// MY. 피그마에 없는 화면이라 시안 A의 MY 를 따른다. 프로필 · 자녀 연결 코드 · 요금제 안내 · 학습 기록 · 제휴 혜택 · 학원 추천 · 로그아웃.
class MyScreen extends StatefulWidget {
  const MyScreen({super.key});

  @override
  State<MyScreen> createState() => _MyScreenState();
}

class _MyScreenState extends State<MyScreen> {
  /// 세션이 바뀔 때마다 다시 읽지 않도록 한 번만 읽어 둔다.
  Future<String?>? _linkCode;

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionViewModel>();
    // 로그아웃 순간 프로필이 먼저 비고 화면은 잠깐 남아 있다.
    final me = session.profile;
    if (me == null) return const SizedBox.shrink();
    if (me.role == UserRole.parent) _linkCode ??= context.read<UserRepository>().linkCodeOf(me.uid);
    final sub = switch (me.role) {
      UserRole.parent => [...me.kids.map((k) => k.label), areaName(me.area)].where((s) => s.isNotEmpty).join(' · '),
      UserRole.staff => me.position ?? '',
      UserRole.student => me.grade ?? '',
    };
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: bigTitleBar('MY'),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 28),
        children: [
          Container(
            color: AppColors.paper,
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 22),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: AppColors.priLight,
                  child: Text(
                    me.name.isEmpty ? '?' : me.name[0],
                    style: const TextStyle(color: AppColors.pri, fontSize: 24, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(me.name, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700, letterSpacing: -0.5)),
                      const SizedBox(height: 2),
                      Text('${me.role.label}${sub.isEmpty ? '' : ' · $sub'}', style: AppText.small.copyWith(fontSize: 14)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (me.role == UserRole.parent) ...[
            _Group([
              _MenuRow(
                icon: Icons.interests_outlined,
                color: AppColors.pri,
                tint: AppColors.priLight,
                title: '관심 과목·역량',
                sub: me.interests.isEmpty ? '홈에서 추천받을 분야를 골라 주세요' : me.interests.join(' · '),
                onTap: () => showModalBottomSheet<void>(
                  context: context,
                  useRootNavigator: true,
                  isScrollControlled: true,
                  useSafeArea: true,
                  builder: (_) => _InterestSheet(profile: me),
                ),
              ),
              _MenuRow(
                icon: Icons.link_rounded,
                color: AppColors.pri,
                tint: AppColors.priLight,
                title: '자녀 연결 코드',
                sub: '학생 계정 가입 때 이 코드를 넣으면 연결돼요',
                trailing: FutureBuilder(
                  future: _linkCode,
                  builder: (_, s) => Text(
                    s.hasError ? '다시 열어 주세요' : s.data ?? '…',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, letterSpacing: 1, color: AppColors.pri),
                  ),
                ),
              ),
            ]),
            const SizedBox(height: 12),
          ],
          _Group([
            _MenuRow(
              icon: Icons.workspace_premium_rounded,
              color: AppColors.amberText,
              tint: AppColors.amberLight,
              title: '알음알음 요금제',
              sub: '${me.role == UserRole.staff ? 'BIZ' : 'PLUS'} 안내 · 할인 코드',
              onTap: () => context.push('/plans'),
            ),
            if (me.role != UserRole.staff)
              _MenuRow(icon: Icons.edit_note_rounded, color: AppColors.green, tint: AppColors.greenLight, title: '학습 기록', sub: '메모 · 시험 · 상담 · 독서', onTap: () => context.push('/records')),
            _MenuRow(icon: Icons.local_offer_rounded, color: AppColors.purple, tint: AppColors.purpleLight, title: '제휴 혜택', sub: '교재 · 학습용품 · 문구 할인', onTap: () => context.push('/partners')),
            if (me.role != UserRole.staff)
              _MenuRow(icon: Icons.add_business_rounded, color: AppColors.pri, tint: AppColors.priLight, title: '학원 추천하고 혜택 받기', sub: '목록에 없는 동네 학원 알려 주기', onTap: () => context.push('/suggest')),
          ]),
          const SizedBox(height: 12),
          _Group([_MenuRow(icon: Icons.logout_rounded, color: AppColors.ink2, tint: AppColors.fill, title: '로그아웃', chevron: false, onTap: session.signOut)]),
        ],
      ),
    );
  }
}

class _InterestSheet extends StatefulWidget {
  const _InterestSheet({required this.profile});
  final UserProfile profile;

  @override
  State<_InterestSheet> createState() => _InterestSheetState();
}

class _InterestSheetState extends State<_InterestSheet> {
  late final _selected = widget.profile.interests.toSet();
  bool _saving = false;
  String? _error;

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await context.read<UserRepository>().updateInterests(widget.profile.uid, _selected);
      if (mounted) Navigator.pop(context);
    } on Exception {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = '저장하지 못했어요. 연결을 확인하고 다시 시도해 주세요.';
      });
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AbsorbPointer(
            absorbing: _saving,
            child: InterestPicker(selected: _selected, onToggle: (s) => setState(() => _selected.contains(s) ? _selected.remove(s) : _selected.add(s))),
          ),
          const SizedBox(height: 20),
          if (_error != null) Text(_error!, style: AppText.small),
          AppButton(_saving ? '저장 중…' : '관심 항목 저장', onPressed: _saving ? null : _save),
        ],
      ),
    ),
  );
}

/// 흰 카드로 묶은 메뉴 줄
class _Group extends StatelessWidget {
  const _Group(this.rows);

  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Material(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(AppRadius.card),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(children: rows),
        ),
      ),
    );
  }
}

/// 메뉴 한 줄: 색 아이콘 · 제목 · 설명 · 오른쪽 화살표(또는 [trailing])
class _MenuRow extends StatelessWidget {
  const _MenuRow({required this.icon, required this.color, required this.tint, required this.title, this.sub, this.trailing, this.chevron = true, this.onTap});

  final IconData icon;
  final Color color, tint;
  final String title;
  final String? sub;
  final Widget? trailing;
  final bool chevron;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 12, 14, 12),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(13)),
              child: Icon(icon, size: 22, color: color),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w600, letterSpacing: -0.3)),
                  if (sub != null) Text(sub!, style: AppText.small.copyWith(fontSize: 13.5)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (trailing != null) trailing! else if (chevron && onTap != null) const Icon(Icons.chevron_right_rounded, color: AppColors.ink4),
          ],
        ),
      ),
    );
  }
}
