import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../domain/models/demo.dart';
import '../../core/theme.dart';
import '../../core/widgets/academy_tile.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/back_or_home.dart';
import '../../core/widgets/choices.dart';
import '../../core/widgets/form_bits.dart';
import '../demo/demo_store.dart';
import '../demo/demo_widgets.dart';
import '../home/view_models/academy_search_view_model.dart';
import '../session/session_view_model.dart';

/// 추천한 학원이 등록됐을 때 추천한 사람이 받는 혜택
const kSuggestReward = 'PLUS 1개월 무료';

/// 동네 학원 추천(교수님 피드백 261130: 이용자 참여로 초기 DB 확보).
/// 아직 목록에 없는 학원을 알려 주면, 학원이 등록됐을 때 추천한 사람에게 혜택을 준다.
/// 시연용이라 앱 메모리에만 남고 실제 검토 · 지급은 없다.
class SuggestScreen extends StatefulWidget {
  const SuggestScreen({super.key});

  @override
  State<SuggestScreen> createState() => _SuggestScreenState();
}

class _SuggestScreenState extends State<SuggestScreen> {
  String _name = '', _memo = '';
  String? _area;
  final Set<String> _subjects = {};
  Map<String, String> _errors = {};

  /// 보내고 나면 번호를 올려 입력칸을 비운다.
  int _form = 0;

  void _submit() {
    final name = _name.trim();
    final listed = context.read<AcademySearchViewModel>().all.any((a) => a.name == name);
    final e = {if (name.length < 2) 'name': '학원 이름을 적어 주세요' else if (listed) 'name': '이미 목록에 있는 학원이에요. 검색에서 찾아 보세요', if (_area == null) 'area': '동네를 골라 주세요'};
    setState(() => _errors = e);
    if (e.isNotEmpty) return;
    context.read<DemoStore>().suggestAcademy(
      name: name,
      dong: areaName(_area!),
      subjects: _subjects.toList(),
      memo: _memo.trim(),
      ownerUid: context.read<SessionViewModel>().profile?.uid,
    );
    hideKeyboard();
    setState(() {
      _name = _memo = '';
      _area = null;
      _subjects.clear();
      _form++;
    });
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('추천을 보냈어요. 등록되면 혜택을 드려요')));
  }

  @override
  Widget build(BuildContext context) {
    final mine = context.watch<DemoStore>().suggestionsOf(context.watch<SessionViewModel>().profile?.uid);
    return Scaffold(
      appBar: AppBar(leading: const BackOrHome(), title: const Text('학원 추천하기')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: AppColors.priLight, borderRadius: BorderRadius.circular(AppRadius.card)),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.card_giftcard_rounded, color: AppColors.pri),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '추천한 학원이 등록되면 $kSuggestReward',
                        style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: AppColors.pri),
                      ),
                      SizedBox(height: 2),
                      Text('아직 목록에 없는 동네 학원을 알려 주세요. 학원에 입점을 안내하고, 등록되면 혜택을 드려요.', style: TextStyle(fontSize: 13.5, height: 1.5, color: AppColors.ink2)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const DemoNote(padding: EdgeInsets.fromLTRB(2, 10, 2, 0)),
          if (mine.isNotEmpty) ...[const SizedBox(height: 20), FieldLabel('내가 추천한 학원', hint: '${mine.length}곳'), for (final s in mine) _SuggestionRow(s)],
          const SizedBox(height: 22),
          const FieldLabel('학원 이름'),
          AppTextField(
            key: ValueKey('name-$_form'),
            fieldKey: const Key('suggestName'),
            hint: '예) ○○수학학원',
            maxLength: 30,
            error: _errors['name'],
            onChanged: (v) => _name = v,
          ),
          const SizedBox(height: 22),
          const FieldLabel('동네', hint: '· 안양시 동안구'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [for (final a in kAreas) OptionBox(areaName(a), pill: true, selected: _area == a, onTap: () => setState(() => _area = a))],
          ),
          ErrorText(_errors['area']),
          const SizedBox(height: 22),
          const FieldLabel('과목', hint: '(선택) · 여러 개'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in kSubjects)
                PillChip(s, selected: _subjects.contains(s), onTap: () => setState(() => _subjects.contains(s) ? _subjects.remove(s) : _subjects.add(s))),
            ],
          ),
          const SizedBox(height: 22),
          const FieldLabel('한마디', hint: '(선택)'),
          AppTextField(
            key: ValueKey('memo-$_form'),
            fieldKey: const Key('suggestMemo'),
            hint: '예) 초등 저학년 수학을 꼼꼼히 봐 주세요',
            maxLength: 200,
            maxLines: 3,
            onChanged: (v) => _memo = v,
          ),
        ],
      ),
      bottomNavigationBar: Padding(
        // 셸 밖 화면이라 키보드 높이만큼 직접 올린다
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: BottomAction(
          note: '등록되면 알림으로 알려 드려요.',
          child: AppButton('추천 보내기', onPressed: _submit),
        ),
      ),
    );
  }
}

class _SuggestionRow extends StatelessWidget {
  const _SuggestionRow(this.s);

  final Suggestion s;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: AppColors.fill, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.name, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
                Text([s.dong, if (s.subjects.isNotEmpty) s.subjects.join('·'), ago(s.at)].join(' · '), style: AppText.small),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Tag(s.status, tone: s.status == '등록 완료' ? TagTone.green : TagTone.amber),
        ],
      ),
    );
  }
}
