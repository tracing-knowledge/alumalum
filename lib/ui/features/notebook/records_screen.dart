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
import '../session/session_view_model.dart';

TagTone _toneOf(String kind) => switch (kind) {
  '시험' => TagTone.red,
  '상담' => TagTone.blue,
  '독서' => TagTone.green,
  _ => TagTone.gray,
};

/// 학습 기록(교수님 피드백 261130: 지속성). 학원을 정한 뒤에도 계속 쓰도록, 메모 · 시험 · 상담 · 독서를
/// 직접 적어 모아 둔다. 알림장의 숙제 · 코멘트 · 출결을 한 줄 요약으로 함께 보인다. 시연용이라 앱 메모리에만 남는다.
class RecordsScreen extends StatefulWidget {
  const RecordsScreen({super.key});

  @override
  State<RecordsScreen> createState() => _RecordsScreenState();
}

class _RecordsScreenState extends State<RecordsScreen> {
  String _kind = '전체';

  Future<void> _edit([StudyRecord? r]) async {
    final store = context.read<DemoStore>();
    final uid = context.read<SessionViewModel>().profile?.uid;
    hideKeyboard();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      builder: (_) => _RecordSheet(
        initial: r,
        onSave: (kind, title, body) =>
            r == null ? store.addRecord(kind: kind, title: title, body: body, ownerUid: uid) : store.editRecord(r, kind: kind, title: title, body: body),
        onDelete: r == null ? null : () => store.deleteRecord(r),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<DemoStore>();
    final uid = context.watch<SessionViewModel>().profile?.uid;
    final mine = store.recordsOf(uid);
    final list = mine.where((r) => _kind == '전체' || r.kind == _kind).toList();
    final hw = store.homework.where((h) => !h.comment).toList();
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(leading: const BackOrHome(), title: const Text('학습 기록')),
      floatingActionButton: FloatingActionButton(tooltip: '기록 쓰기', onPressed: _edit, child: const Icon(Icons.add_rounded, size: 30)),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 96),
        children: [
          Container(
            color: AppColors.paper,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final k in ['전체', ...DemoStore.recordKinds]) PillChip(k, selected: _kind == k, onTap: () => setState(() => _kind = k)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const DemoNote(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: WhiteCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('이번 주 한눈에', style: AppText.title),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _Stat('숙제', '${hw.where((h) => h.done).length}/${hw.length}'),
                      _Stat('코멘트', '${store.homework.where((h) => h.comment).length}'),
                      _Stat('출결', '${store.attendance.where((a) => !a.planned).length}'),
                      _Stat('기록', '${mine.length}'),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (list.isEmpty)
            const EmptyView(icon: Icons.edit_note_rounded, title: '아직 기록이 없어요', message: '오른쪽 아래 + 버튼으로 첫 기록을 남겨 보세요.')
          else
            for (final r in list)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: WhiteCard(
                  onTap: () => _edit(r),
                  padding: const EdgeInsets.fromLTRB(18, 14, 8, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Tag(r.kind, tone: _toneOf(r.kind)),
                          if (r.ownerUid == null) ...[const SizedBox(width: 6), const Tag('예시', tone: TagTone.gray)],
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(mdw(r.at), maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.end, style: AppText.small),
                          ),
                          IconButton(
                            tooltip: r.pinned ? '고정 풀기' : '위에 고정',
                            visualDensity: VisualDensity.compact,
                            onPressed: () => store.togglePin(r),
                            icon: Icon(r.pinned ? Icons.push_pin_rounded : Icons.push_pin_outlined, size: 19, color: r.pinned ? AppColors.pri : AppColors.ink4),
                          ),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(r.title, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700, height: 1.35)),
                            if (r.body.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                r.body,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 14.5, color: AppColors.ink2, height: 1.55),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

/// 요약 숫자 한 칸
class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value);

  final String label, value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: -0.5, color: AppColors.pri),
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(label, style: AppText.small),
          ),
        ],
      ),
    );
  }
}

/// 기록 쓰기 · 고치기 시트
class _RecordSheet extends StatefulWidget {
  const _RecordSheet({required this.initial, required this.onSave, required this.onDelete});

  final StudyRecord? initial;
  final void Function(String kind, String title, String body) onSave;
  final VoidCallback? onDelete;

  @override
  State<_RecordSheet> createState() => _RecordSheetState();
}

class _RecordSheetState extends State<_RecordSheet> {
  late String _kind = widget.initial?.kind ?? DemoStore.recordKinds.first;
  late String _title = widget.initial?.title ?? '';
  late String _body = widget.initial?.body ?? '';
  String? _error;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.viewInsetsOf(context).bottom + 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.initial == null ? '기록 쓰기' : '기록 고치기', style: AppText.h2),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [for (final k in DemoStore.recordKinds) OptionBox(k, pill: true, selected: _kind == k, onTap: () => setState(() => _kind = k))],
          ),
          const SizedBox(height: 14),
          AppTextField(fieldKey: const Key('recordTitle'), hint: '예) 수학 단원평가 85점', initial: _title, maxLength: 40, error: _error, onChanged: (v) => _title = v),
          const SizedBox(height: 10),
          AppTextField(fieldKey: const Key('recordBody'), hint: '기억해 둘 내용을 적어 주세요', initial: _body, maxLength: 500, maxLines: 4, onChanged: (v) => _body = v),
          const SizedBox(height: 16),
          Row(
            children: [
              if (widget.onDelete != null) ...[
                SizedBox(
                  width: 104,
                  child: AppButton(
                    '지우기',
                    tone: ButtonTone.outline,
                    onPressed: () {
                      widget.onDelete!();
                      Navigator.pop(context);
                    },
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: AppButton(
                  '저장',
                  onPressed: () {
                    if (_title.trim().isEmpty) {
                      setState(() => _error = '제목을 적어 주세요');
                      return;
                    }
                    widget.onSave(_kind, _title.trim(), _body.trim());
                    Navigator.pop(context);
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
