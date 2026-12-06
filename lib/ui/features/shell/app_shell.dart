import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../domain/models/user_profile.dart';
import '../../core/theme.dart';
import '../demo/demo_store.dart';
import '../my/plan_data.dart';
import '../my/promo_dialog.dart';
import '../session/session_view_model.dart';

/// 라우터의 탭 순서. router.dart 의 StatefulShellBranch 순서와 같아야 한다.
enum AppTab {
  home('홈', Icons.home_rounded),
  lounge('라운지', Icons.grid_view_rounded),
  consult('상담', Icons.chat_bubble_rounded),
  notebook('알림장', Icons.menu_book_rounded),
  my('MY', Icons.person_rounded),
  manage('내 학원', Icons.apartment_rounded);

  const AppTab(this.label, this.icon);
  final String label;

  /// 채운 아이콘 하나를 쓰고, 고른 탭은 검정 · 나머지는 회색으로 구분한다.
  final IconData icon;
}

/// 역할마다 보이는 탭. 학원 관계자의 '상담' 탭 이름은 '상담함'.
List<AppTab> tabsOf(UserRole role) => switch (role) {
  UserRole.parent => [AppTab.home, AppTab.lounge, AppTab.consult, AppTab.notebook, AppTab.my],
  UserRole.student => [AppTab.home, AppTab.lounge, AppTab.notebook, AppTab.my],
  UserRole.staff => [AppTab.manage, AppTab.consult, AppTab.lounge, AppTab.my],
};

class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  /// 방금 가입한 회원에게 가입 혜택(할인 코드 · 할인율)을 한 번 안내한다.
  void _welcome() {
    if (!mounted) return;
    final session = context.read<SessionViewModel>();
    final me = session.profile;
    if (me == null || !session.takeWelcome()) return;
    final promo = welcomePromoFor(me.role);
    if (promo == null) return;
    final plus = promo.plan == 'plus';
    showPromoDialog(
      context,
      promo,
      welcome: true,
      action: plus ? '무료 체험 시작하기' : '요금제 보기',
      onAction: () {
        if (!mounted) return;
        if (!plus) {
          context.push('/plans');
          return;
        }
        context.read<DemoStore>().startPlusTrial();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('PLUS 1개월 무료 체험이 시작됐어요')));
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final shell = widget.shell;
    final session = context.watch<SessionViewModel>();
    if (session.welcomePending && session.profile != null) WidgetsBinding.instance.addPostFrameCallback((_) => _welcome());
    final role = session.profile?.role ?? UserRole.parent;
    final tabs = tabsOf(role);
    final current = AppTab.values[shell.currentIndex];
    return Scaffold(
      body: shell,
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.line)),
        ),
        child: NavigationBarTheme(
          data: NavigationBarThemeData(
            backgroundColor: AppColors.paper,
            indicatorColor: Colors.transparent,
            overlayColor: const WidgetStatePropertyAll(Colors.transparent),
            labelTextStyle: WidgetStateProperty.resolveWith(
              (s) => TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.2,
                color: s.contains(WidgetState.selected) ? AppColors.ink : AppColors.ink4,
              ),
            ),
            iconTheme: WidgetStateProperty.resolveWith(
              (s) => IconThemeData(size: 26, color: s.contains(WidgetState.selected) ? AppColors.ink : const Color(0xFFB0B8C1)),
            ),
          ),
          child: NavigationBar(
            height: 64,
            selectedIndex: tabs.contains(current) ? tabs.indexOf(current) : 0,
            onDestinationSelected: (i) {
              final idx = tabs[i].index;
              shell.goBranch(idx, initialLocation: idx == shell.currentIndex);
            },
            destinations: [
              for (final t in tabs) NavigationDestination(icon: Icon(t.icon), label: role == UserRole.staff && t == AppTab.consult ? '상담함' : t.label),
            ],
          ),
        ),
      ),
    );
  }
}

/// 아직 만들지 않은 화면. 진짜 화면이 생기면 router.dart 에서 바꿔 끼운다.
class ComingSoonScreen extends StatelessWidget {
  const ComingSoonScreen({super.key, required this.title, this.showBack = false});

  final String title;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(title: Text(title), automaticallyImplyLeading: showBack, titleSpacing: showBack ? 0 : 20),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.construction_rounded, size: 40, color: AppColors.ink4),
              const SizedBox(height: 12),
              Text(title, style: AppText.title),
              const SizedBox(height: 4),
              const Text('준비 중인 화면이에요', style: AppText.lead),
            ],
          ),
        ),
      ),
    );
  }
}
