import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../data/repositories/academy_repository.dart';
import '../../../../data/services/learning_request_service.dart';
import '../../../../domain/models/academy.dart';
import '../../../../domain/models/demo.dart';
import '../../../../domain/models/learning_request.dart';
import '../../../../domain/models/user_profile.dart';
import '../../../core/theme.dart';
import '../../../core/widgets/academy_tile.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/back_or_home.dart';
import '../../../core/widgets/choices.dart';
import '../../../core/widgets/form_bits.dart';
import '../../../core/widgets/tappable.dart';
import '../../demo/demo_store.dart';
import '../../demo/demo_widgets.dart';
import '../../home/view_models/academy_search_view_model.dart';
import '../../session/session_view_model.dart';
import '../view_models/level_recommender.dart';

/// 무료로 보여 주는 추천 수. 나머지는 PLUS(무료 체험 포함)에서 연다.
const _freePicks = 3;

/// 문장이나 직접 고른 조건으로 등록된 수업을 찾는다.
class RecommendScreen extends StatefulWidget {
  const RecommendScreen({super.key, this.initialSurvey});
  final Survey? initialSurvey;

  @override
  State<RecommendScreen> createState() => _RecommendScreenState();
}

class _RecommendScreenState extends State<RecommendScreen> {
  /// 답을 고치는 중인지. 저장한 답이 없으면 설문부터 보인다.
  bool _editing = false;
  bool _submitted = false;

  // 설문 초안. 설문을 열 때 저장한 답(없으면 기본값)으로 채운다.
  bool _draftReady = false;
  bool _byConditions = false;
  int _kid = 0;
  String? _subject, _prog, _style, _level;
  final Set<String> _worries = {}, _terms = {};
  bool _small = false, _shuttle = false;
  int? _budget;
  String? _error;
  String _request = '';
  bool _interpreting = false;
  bool _matchAll = false;

  /// 학원이 앱에서 직접 등록한 반. 후보 학원 것만 한 번씩 읽어 둔다.
  final Map<String, List<AcademyClass>> _classes = {};
  final Set<String> _asked = {}, _failed = {};

  @override
  void initState() {
    super.initState();
    final vm = context.read<AcademySearchViewModel>();
    // 주소로 바로 들어오면(웹 새로고침) 홈을 거치지 않아 목록이 비어 있다.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (vm.all.isEmpty) vm.load();
    });
  }

  Future<void> _readClasses(Iterable<String> ids) async {
    final need = ids.where(_asked.add).toList();
    final repo = context.read<AcademyRepository>();
    for (var start = 0; start < need.length && mounted; start += 12) {
      await Future.wait(
        need.skip(start).take(12).map((id) async {
          try {
            _classes[id] = await repo.classesOf(id).first.timeout(const Duration(seconds: 10));
          } on Exception {
            _failed.add(id);
          }
        }),
      );
      if (mounted) setState(() {});
    }
  }

  void _fillDraft(Survey? saved, {bool byConditions = false}) {
    _draftReady = true;
    _byConditions = byConditions;
    _kid = saved?.kid ?? 0;
    _subject = saved?.subject;
    _terms
      ..clear()
      ..addAll(saved?.terms ?? const []);
    _request = saved?.request ?? '';
    _matchAll = saved?.matchAll ?? false;
    _prog = (saved?.prog.isEmpty ?? true) ? null : saved!.prog;
    _worries
      ..clear()
      ..addAll((saved?.worries ?? const <String>[]).where(surveyChoices(_subject).contains));
    _style = saved?.style;
    _level = saved?.level;
    _small = saved?.smallClass ?? false;
    _shuttle = saved?.shuttle ?? false;
    _budget = saved?.budget;
    _error = null;
  }

  void _selectSubject(String? subject) => setState(() {
    if (_subject != subject) _terms.clear();
    _subject = subject;
    _worries.retainAll(surveyChoices(subject));
    _error = null;
  });

  Future<void> _submit(String? uid) async {
    if (_interpreting) return;
    hideKeyboard();
    final Survey survey;
    if (_byConditions) {
      if (_prog == null && _level == null && _subject == null && _worries.isEmpty && _terms.isEmpty && _style == null && _budget == null && !_small && !_shuttle) {
        setState(() => _error = '찾고 싶은 조건을 하나 이상 골라 주세요.');
        return;
      }
      survey = Survey(
        kid: _kid,
        subject: _subject,
        prog: _prog ?? '',
        terms: _terms.toList(),
        matchAll: _matchAll,
        worries: surveyChoices(_subject).where(_worries.contains).toList(),
        style: _style,
        level: _level,
        smallClass: _small,
        shuttle: _shuttle,
        budget: _budget,
      );
    } else {
      final request = _request.trim();
      if (request.isEmpty) {
        setState(() => _error = '찾고 싶은 수업을 한 문장으로 적어 주세요.');
        return;
      }
      setState(() {
        _interpreting = true;
        _error = null;
      });
      try {
        final names = context.read<AcademySearchViewModel>().all.expand((a) => a.courses.map((c) => c.name));
        final intent = await context.read<LearningRequestService>().interpret(request, null, courseNames: names);
        if (!mounted || uid != context.read<SessionViewModel>().profile?.uid) return;
        if (!intent.hasCriteria) {
          setState(() => _error = '찾고 싶은 과목과 연습할 내용을 조금 더 적어 주세요.');
          return;
        }
        survey = Survey(kid: _kid, request: request, intent: intent, matchAll: true);
      } finally {
        if (mounted) setState(() => _interpreting = false);
      }
    }
    context.read<DemoStore>().saveSurvey(uid, survey);
    setState(() {
      _submitted = true;
      _editing = false;
      _draftReady = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final me = context.watch<SessionViewModel>().profile;
    final vm = context.watch<AcademySearchViewModel>();
    final store = context.watch<DemoStore>();
    final kids = me?.role == UserRole.parent ? me!.kids : const <Kid>[];
    final saved = (!_submitted ? widget.initialSurvey : null) ?? store.surveyOf(me?.uid);
    final form = saved == null || _editing;
    if (form && !_draftReady) _fillDraft(saved);
    final ready = !vm.loading && vm.error == null;

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(leading: const BackOrHome(), title: const Text('과목별 맞춤 추천')),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: vm.loading
            ? const Center(child: CircularProgressIndicator())
            : vm.error != null
            ? EmptyView(icon: Icons.wifi_off, title: vm.error!, message: '인터넷 연결을 확인하고 다시 시도해 주세요')
            : form
            ? AbsorbPointer(absorbing: _interpreting, child: _form(kids))
            : _results(saved, me, kids, vm, store),
      ),
      bottomNavigationBar: ready && form
          ? BottomAction(
              note: _error,
              child: AppButton(_interpreting ? '문장을 해석하고 있어요…' : '추천 보기', onPressed: _interpreting ? null : () => _submit(me?.uid)),
            )
          : null,
    );
  }

  /// 간단한 설문. 답 하나가 조건 하나가 된다.
  Widget _form(List<Kid> kids) {
    Widget gap() => const SizedBox(height: 18);
    Widget chips(List<Widget> children) => Wrap(spacing: 8, runSpacing: 8, children: children);
    return ListView(
      key: ValueKey(_byConditions),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        WhiteCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _Head(title: '어떤 수업을 찾고 있나요?'),
              gap(),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('문장으로 찾기')),
                    ButtonSegment(value: true, label: Text('조건으로 찾기')),
                  ],
                  selected: {_byConditions},
                  showSelectedIcon: false,
                  onSelectionChanged: (selection) {
                    hideKeyboard();
                    setState(() {
                      _byConditions = selection.single;
                      _error = null;
                    });
                  },
                ),
              ),
              if (kids.length > 1) ...[
                gap(),
                const FieldLabel('자녀'),
                chips([for (final (i, k) in kids.indexed) OptionBox(k.label, pill: true, selected: _kid == i, onTap: () => setState(() => _kid = i))]),
              ],
              gap(),
              if (!_byConditions)
                AppTextField(
                  fieldKey: const Key('learning-request'),
                  initial: _request,
                  hint: '예: 영어 지문은 읽는데 말하기가 어려워요',
                  maxLength: 300,
                  maxLines: 3,
                  onChanged: (v) {
                    _request = v;
                    if (_error != null) setState(() => _error = null);
                  },
                )
              else ...[
                const FieldLabel('과목'),
                chips([
                  OptionBox('전체 과목', pill: true, selected: _subject == null, onTap: () => _selectSubject(null)),
                  for (final s in kSubjects) OptionBox(s, pill: true, selected: _subject == s, onTap: () => _selectSubject(s)),
                ]),
                gap(),
                const FieldLabel('키우고 싶은 역량', hint: '· 여러 개 고르면 모두 포함한 수업'),
                chips([
                  for (final skill in skillActivities.keys)
                    PillChip(skill, selected: _worries.contains(skill), onTap: () => setState(() => _worries.contains(skill) ? _worries.remove(skill) : _worries.add(skill))),
                ]),
                gap(),
                const FieldLabel('지금 진도는?'),
                chips([
                  for (final p in DemoStore.progs)
                    OptionBox(
                      p,
                      pill: true,
                      selected: _prog == p,
                      onTap: () => setState(() {
                        _prog = _prog == p ? null : p;
                        _error = null;
                      }),
                    ),
                ]),
                gap(),
                if (_terms.isNotEmpty) ...[
                  const FieldLabel('과정 검색어', hint: '· 눌러서 제외'),
                  chips([for (final t in _terms) PillChip(t, selected: true, onTap: () => setState(() => _terms.remove(t)))]),
                  gap(),
                ],
                const FieldLabel('고민', hint: '· 여러 개'),
                chips([for (final w in surveyWorries(_subject)) PillChip(w, selected: _worries.contains(w), onTap: () => setState(() => _worries.contains(w) ? _worries.remove(w) : _worries.add(w)))]),
              ],
            ],
          ),
        ),
        if (_byConditions) ...[
          const SizedBox(height: 12),
          WhiteCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('더 맞추고 싶다면', style: AppText.title),
                const SizedBox(height: 2),
                const Text('고르지 않은 조건은 보지 않아요.', style: AppText.small),
                gap(),
                const FieldLabel('원하는 수업 방식', hint: '(선택)'),
                chips([for (final s in DemoStore.styles) OptionBox(s, pill: true, selected: _style == s, onTap: () => setState(() => _style = _style == s ? null : s))]),
                gap(),
                const FieldLabel('원하는 조건', hint: '(선택) · 소수 정예는 정원 $kSmallClassCap명 이하'),
                chips([PillChip('소수 정예', selected: _small, onTap: () => setState(() => _small = !_small)), PillChip('셔틀 운행', selected: _shuttle, onTap: () => setState(() => _shuttle = !_shuttle))]),
                gap(),
                const FieldLabel('월 예산', hint: '(선택)'),
                chips([
                  for (final b in ({...DemoStore.budgets, ?_budget}.toList()..sort()))
                    OptionBox('${won(b)} 이하', pill: true, selected: _budget == b, onTap: () => setState(() => _budget = _budget == b ? null : b)),
                ]),
                gap(),
                const FieldLabel('수업 수준', hint: '(선택) · 비우면 설문 답으로 정해요'),
                chips([for (final l in StudyLevel.values) OptionBox(l.label, pill: true, selected: _level == l.short, onTap: () => setState(() => _level = _level == l.short ? null : l.short))]),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _RuleCard(subject: _subject),
        ],
      ],
    );
  }

  /// 설문 답으로 고른 추천
  Widget _results(Survey survey, UserProfile? me, List<Kid> kids, AcademySearchViewModel vm, DemoStore store) {
    final grade = me?.role == UserRole.student ? me!.grade : (kids.isEmpty ? null : kids[survey.kid.clamp(0, kids.length - 1)].grade);
    final area = me?.area ?? '';
    final subject = survey.matchedSubject;
    final intent = survey.intent;
    final inferred = StudyLevel.values.where((l) => l.short == intent?.level).firstOrNull;
    final useSurveyLevel = survey.level != null || (inferred == null && (survey.prog.isNotEmpty || survey.worries.contains(kAdvancedWorry)));
    final bySurvey = levelFromSurvey(survey);
    final level = useSurveyLevel ? bySurvey.level : inferred;
    final why = useSurveyLevel ? bySurvey.why : '입력한 문장에서 찾았어요';
    final style = survey.style ?? intent?.style;
    final budget = survey.budget ?? intent?.budget;
    final smallClass = survey.smallClass || (intent?.smallClass ?? false);
    final shuttle = survey.shuttle || (intent?.shuttle ?? false);
    final topics = survey.topics;
    final focus = [...topics, ...survey.courseTerms];
    final preferred = StudyLevel.values.where((l) => l.short == intent?.preferredLevel).firstOrNull;
    final writtenGoals = intent?.topics ?? const <String>[];
    final keepTopics = topics.where((t) => skillActivities.containsKey(t) || writtenGoals.contains(t)).toList();
    final keepSupports = survey.supports.where(writtenGoals.contains).toList();
    final keepLevel = survey.level != null ? level : inferred;
    final relaxed = [
      if (level != keepLevel) level!.label,
      ...topics.where((t) => !keepTopics.contains(t)),
      ...survey.supports.where((s) => !keepSupports.contains(s)),
      if (style != null && intent?.style == null) style,
    ];
    LevelResult search({bool related = false}) => recommendByLevel(
      all: vm.all,
      area: area,
      grade: grade,
      subject: subject,
      topics: related ? keepTopics : topics,
      courseTerms: survey.courseTerms,
      supports: related ? keepSupports : survey.supports,
      requireAllChecks: related || survey.matchAll || survey.request.isNotEmpty,
      requireCourse: related,
      level: related ? keepLevel : level,
      preferredLevel: preferred,
      style: related && intent?.style == null ? null : style,
      smallClass: smallClass,
      budget: budget,
      shuttle: shuttle,
      classes: _classes,
      reviews: store.reviews,
      max: related ? _freePicks : vm.all.length,
      maxUnknown: 5,
    );
    final all = search();
    final related = all.backed.isEmpty && relaxed.isNotEmpty && (subject != null || keepTopics.isNotEmpty || survey.courseTerms.isNotEmpty) ? search(related: true).backed : const <LevelPick>[];
    final candidates = vm.all.where((a) => eligibleForRequest(a, grade, subject)).map((a) => a.id).toList();
    final loadingClasses = candidates.any((id) => !_classes.containsKey(id) && !_failed.contains(id));
    final failed = candidates.where(_failed.contains).toList();
    if (loadingClasses) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _readClasses(candidates);
      });
    }
    final locked = me?.role == UserRole.parent && !store.plusActive && all.backed.length > _freePicks;
    final shown = locked ? all.backed.take(_freePicks).toList() : all.backed;
    final withLevel = vm.all.where((a) => hasLevelInfo(a) || store.reviewsOf(a.id).any((r) => r.subject != null && r.level != null)).length;
    final answers = [
      ?subject,
      if (survey.prog.isNotEmpty) survey.prog,
      ...{...survey.worries.where(surveyWorries(subject).contains), ...focus, ...survey.supports},
      ?style,
      if (smallClass) '소수 정예',
      if (budget != null) '예산 ${won(budget)} 이하',
      if (shuttle) '셔틀',
    ];

    return ListView(
      key: const ValueKey('results'),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      children: [
        if (intent != null) DemoNote(padding: const EdgeInsets.fromLTRB(4, 0, 4, 12), text: intent.local ? 'AI 연결이 어려워 문장의 검색어로 찾았어요. 아래 적용한 조건을 확인해 주세요.' : 'AI가 문장에서 찾은 조건을 등록된 수업과 대조했어요.'),
        WhiteCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Head(title: '${[?grade, subject ?? '전체 과목'].join(' · ')} 맞춤 추천'),
              const SizedBox(height: 14),
              if (survey.request.isNotEmpty) ...[Text('“${survey.request}”', style: AppText.lead), const SizedBox(height: 8)],
              const Text(
                '적용한 조건',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.ink3),
              ),
              const SizedBox(height: 6),
              Wrap(spacing: 6, runSpacing: 6, children: [for (final a in answers) Tag(a, tone: TagTone.gray)]),
              if (preferred != null && level == null) ...[const SizedBox(height: 6), Text('등록명에 ${preferred.words.take(2).join('·')}가 있는 수업을 우선해요.', style: AppText.small)],
              const SizedBox(height: 12),
              if (level != null)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(color: AppColors.priLight, borderRadius: BorderRadius.circular(14)),
                  child: Text.rich(
                    TextSpan(
                      children: [
                        const TextSpan(
                          text: '수업 수준  ',
                          style: TextStyle(color: AppColors.ink2),
                        ),
                        TextSpan(
                          text: level.label,
                          style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.pri),
                        ),
                        TextSpan(
                          text: '\n$why',
                          style: const TextStyle(fontSize: 13, color: AppColors.ink2),
                        ),
                      ],
                    ),
                    style: const TextStyle(fontSize: 15, height: 1.5),
                  ),
                ),
              const SizedBox(height: 12),
              AppButton(
                intent == null ? '선택한 조건 수정' : '해석된 조건 직접 수정',
                tone: ButtonTone.outline,
                height: 44,
                onPressed: () => setState(() {
                  _fillDraft(survey, byConditions: true);
                  _editing = true;
                  _subject = subject;
                  _worries.addAll([...topics, ...survey.supports]);
                  _terms.addAll(survey.courseTerms);
                  _level ??= intent?.level;
                  _style = style;
                  _small = smallClass;
                  _budget = budget;
                  _shuttle = shuttle;
                }),
              ),
              const SizedBox(height: 8),
              AppButton(
                '새로 추천받기',
                icon: Icons.refresh,
                tone: ButtonTone.outline,
                height: 44,
                onPressed: () => setState(() {
                  _editing = true;
                  _fillDraft(null);
                  _kid = survey.kid;
                }),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 24, 4, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(related.isNotEmpty ? '함께 볼 ${subject ?? '관련'} 수업' : '근거가 확인된 학원 ${all.backed.length}곳', style: AppText.h2),
              const SizedBox(height: 2),
              Text(related.isNotEmpty ? '모든 조건이 확인된 학원 0곳 · 관련 수업 ${related.length}곳' : [?grade, subject ?? '전체 과목', ...focus, ?level?.label].join(' · '), style: AppText.small),
            ],
          ),
        ),
        if (loadingClasses) const Text('학원이 등록한 반을 확인하고 있어요.', style: AppText.small),
        if (failed.isNotEmpty)
          TextButton(
            onPressed: () => setState(() {
              _failed.removeAll(failed);
              _asked.removeAll(failed);
            }),
            child: Text('반 정보를 읽지 못한 학원 ${failed.length}곳 다시 확인'),
          ),
        if (!loadingClasses && all.backed.isEmpty && related.isEmpty) const InfoBox(onGray: true, '이 조건에 맞는 수업을 등록 정보에서 확인하지 못했어요. 과목이나 학습 목표를 바꿔 다시 찾아볼 수 있어요.'),
        if (related.isNotEmpty)
          WhiteCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${relaxed.join(' · ')} 조건을 풀고 찾은 등록 수업이에요.', style: AppText.small),
                for (final p in related)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(p.academy.name),
                    subtitle: Text('${p.reasons.first.text}\n${[p.reasons.first.source.label, p.academy.dong].where((s) => s.isNotEmpty).join(' · ')}'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push('/academy/${p.academy.id}'),
                  ),
              ],
            ),
          ),
        for (final (i, p) in shown.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _PickCard(rank: i + 1, pick: p, subject: subject),
          ),
        if (locked) _Upsell(more: all.backed.length - _freePicks),
        if (related.isEmpty && !survey.matchAll && !topics.any(skillActivities.containsKey) && survey.request.isEmpty && all.unknown.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 16, 4, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [Text(focus.isEmpty && level != null ? '수준 정보가 아직 없는 학원' : '요청한 수업을 확인할 수 없는 학원', style: AppText.title)],
            ),
          ),
          WhiteCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [for (final (i, p) in all.unknown.take(5).indexed) _UnknownRow(p, first: i == 0, subject: subject)],
            ),
          ),
        ],
        const SizedBox(height: 16),
        _TrustCard(total: vm.all.length, withFee: vm.all.where((a) => a.fee?.min != null).length, withLevel: withLevel),
        const SizedBox(height: 12),
        _RuleCard(subject: subject),
        const SizedBox(height: 12),
        _Feedback(vote: store.recHelpful, onVote: store.voteRecommend),
      ],
    );
  }
}

/// 카드 머리줄: 반짝이 아이콘 · 제목 · PLUS 꼬리표
class _Head extends StatelessWidget {
  const _Head({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: AppColors.priLight, borderRadius: BorderRadius.circular(11)),
          child: const Icon(Icons.auto_awesome, color: AppColors.pri, size: 18),
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(title, style: AppText.title)),
        const SizedBox(width: 8),
        const Tag('PLUS', tone: TagTone.amber),
      ],
    );
  }
}

/// 추천 학원 한 곳. 설문 조건마다 학원의 어떤 정보와 맞는지 출처와 함께 보인다.
class _PickCard extends StatelessWidget {
  const _PickCard({required this.rank, required this.pick, required this.subject});

  final String? subject;

  final int rank;
  final LevelPick pick;

  @override
  Widget build(BuildContext context) {
    final a = pick.academy;
    return Tappable(
      color: AppColors.paper,
      radius: AppRadius.card,
      scale: .98,
      onTap: () => context.push('/academy/${a.id}'),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    AcademyTile(a, size: 52, subject: subject),
                    Positioned(
                      left: -6,
                      top: -6,
                      child: Container(
                        width: 22,
                        height: 22,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(color: AppColors.ink, shape: BoxShape.circle),
                        child: Text(
                          '$rank',
                          textScaler: TextScaler.noScaling,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(a.name, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700, height: 1.3)),
                      const SizedBox(height: 2),
                      Text([a.dong, if (subject != null) subject! else ...a.subjects].join(' · '), style: AppText.small),
                      const SizedBox(height: 6),
                      Tag(pick.confidence.label, tone: pick.confidence == Confidence.high ? TagTone.green : TagTone.blue),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              '내 답과 맞춰 본 결과',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.ink3),
            ),
            const SizedBox(height: 4),
            for (final c in pick.checks) _CheckRow(c),
            if (pick.basics.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(spacing: 6, runSpacing: 6, children: [for (final e in pick.basics) Tag(e.text, tone: TagTone.gray)]),
            ],
          ],
        ),
      ),
    );
  }
}

/// 조건 한 줄: 맞음(✓) · 정보 없음(?) · 안 맞음(✗) + 조건 이름 + 학원 정보 + 출처
class _CheckRow extends StatelessWidget {
  const _CheckRow(this.c);

  final Check c;

  @override
  Widget build(BuildContext context) {
    final (icon, color, say) = switch (c.state) {
      CheckState.ok => (Icons.check_circle_rounded, AppColors.green, '맞음'),
      CheckState.unknown => (Icons.help_outline_rounded, AppColors.ink4, '정보 없음'),
      CheckState.miss => (Icons.cancel_rounded, AppColors.red, '안 맞음'),
    };
    final sourceColor = switch (c.source) {
      EvidenceSource.academy => AppColors.green,
      EvidenceSource.office => AppColors.pri,
      EvidenceSource.users => AppColors.purple,
      _ => AppColors.ink3,
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, size: 17, color: color, semanticLabel: say),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '${c.label}  ',
                    style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.ink),
                  ),
                  TextSpan(text: c.text),
                  if (c.source != null)
                    TextSpan(
                      text: '  ${c.source!.label}',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: sourceColor),
                    ),
                ],
              ),
              style: TextStyle(fontSize: 14, height: 1.45, color: c.state == CheckState.unknown ? AppColors.ink3 : AppColors.ink2),
            ),
          ),
        ],
      ),
    );
  }
}

/// 수준 정보가 없는 학원 한 줄. 다른 조건이 맞으면 그 조건을 적는다.
class _UnknownRow extends StatelessWidget {
  const _UnknownRow(this.pick, {required this.first, required this.subject});

  final String? subject;

  final LevelPick pick;
  final bool first;

  @override
  Widget build(BuildContext context) {
    final a = pick.academy;
    final guess = pick.reasons.where((e) => e.source == EvidenceSource.guess).firstOrNull;
    final sub = [a.dong, for (final c in pick.checks.where((c) => c.state == CheckState.ok)) '${c.label} 맞음', if (guess != null) '추정: ${guess.text}'].join(' · ');
    return InkWell(
      onTap: () => context.push('/academy/${a.id}'),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 13, 12, 13),
        decoration: first
            ? null
            : const BoxDecoration(
                border: Border(top: BorderSide(color: AppColors.line)),
              ),
        child: Row(
          children: [
            AcademyTile(a, size: 40, subject: subject),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    a.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.small),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Tag('정보 부족', tone: TagTone.gray),
            const Icon(Icons.chevron_right_rounded, size: 20, color: AppColors.ink4),
          ],
        ),
      ),
    );
  }
}

/// 나머지 추천은 PLUS 에서 연다. 학부모는 무료 체험을 바로 시작할 수 있다.
class _Upsell extends StatelessWidget {
  const _Upsell({required this.more});

  final int more;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: AppColors.ink, borderRadius: BorderRadius.circular(AppRadius.card)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.workspace_premium, color: AppColors.amber, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '추천 $more곳 더 보기',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text('PLUS 회원은 추천 전체와 근거를 볼 수 있어요. 첫 1개월은 무료예요.', style: TextStyle(fontSize: 14.5, height: 1.5, color: Color(0xCCFFFFFF))),
          const SizedBox(height: 14),
          AppButton(
            '1개월 무료 체험 시작하기',
            tone: ButtonTone.amber,
            height: 48,
            onPressed: () {
              context.read<DemoStore>().startPlusTrial();
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('PLUS 1개월 무료 체험이 시작됐어요')));
            },
          ),
        ],
      ),
    );
  }
}

/// 설문 답으로 수업 수준을 정하는 규칙과 조건을 맞춰 보는 방식. 숨기지 않고 그대로 보인다.
class _RuleCard extends StatelessWidget {
  const _RuleCard({required this.subject});
  final String? subject;

  @override
  Widget build(BuildContext context) {
    return WhiteCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('수준은 이렇게 정해요', style: AppText.title),
          const SizedBox(height: 10),
          for (final (rule, level) in levelRulesFor(subject))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(rule, style: const TextStyle(fontSize: 14, height: 1.45, color: AppColors.ink2)),
                  ),
                  const SizedBox(width: 10),
                  Tag(level.short, tone: TagTone.blue),
                ],
              ),
            ),
          const Divider(height: 12, color: AppColors.line),
          const SizedBox(height: 6),
          Text('직접 고른 수준을 우선해요. 진도와 수준을 비워 두면 문장에서 언급한 수준이나 원하는 수업 내용으로 찾아요.', style: AppText.small.copyWith(height: 1.45)),
        ],
      ),
    );
  }
}

/// 추천을 무엇으로 만드는지와 데이터가 얼마나 채워졌는지. 추천을 믿을 수 있게 숨기지 않고 보인다.
class _TrustCard extends StatelessWidget {
  const _TrustCard({required this.total, required this.withFee, required this.withLevel});

  final int total, withFee, withLevel;

  @override
  Widget build(BuildContext context) {
    Widget source(IconData icon, String title, String body) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(color: AppColors.priLight, borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, size: 19, color: AppColors.pri),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                Text(body, style: AppText.small.copyWith(height: 1.45)),
              ],
            ),
          ),
        ],
      ),
    );
    return WhiteCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('추천은 이렇게 만들어요', style: AppText.title),
          const SizedBox(height: 12),
          source(Icons.account_balance_outlined, '교육청 등록 정보', '대상 · 교습과정 · 정원 · 교습비. 동안구 $total곳 중 $withFee곳이 교습비를 공개했어요.'),
          source(Icons.apartment_outlined, '학원이 직접 등록한 반', '반 이름 · 대상 학년 · 정원 · 수강료. 학원이 채울수록 정확해져요.'),
          source(Icons.rate_review_outlined, '다녀 본 이용자의 평가', '리뷰에 남긴 수업 수준과 수업 방식이 근거로 쌓여요.'),
          const Divider(height: 12, color: AppColors.line),
          const SizedBox(height: 8),
          Row(
            children: [
              const Expanded(
                child: Text('수준 근거가 확인된 학원', style: TextStyle(fontSize: 14.5, color: AppColors.ink2)),
              ),
              Text('$withLevel / $total곳', style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(9),
            child: LinearProgressIndicator(value: total == 0 ? 0 : withLevel / total, minHeight: 8, color: AppColors.pri, backgroundColor: AppColors.fill),
          ),
          const SizedBox(height: 8),
          Text('안양 동안구 한 지역부터 채우고 있어요. 학원 등록과 이용자 평가가 쌓일수록 추천이 정확해져요.', style: AppText.small.copyWith(height: 1.45)),
          const SizedBox(height: 10),
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.only(top: 1),
                child: Icon(Icons.verified_outlined, size: 16, color: AppColors.green),
              ),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  '광고(AD) 여부는 추천 순서에 반영하지 않아요.',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.green),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 추천이 도움이 됐는지 묻는다(시연: 의견만 기억한다).
class _Feedback extends StatelessWidget {
  const _Feedback({required this.vote, required this.onVote});

  final bool? vote;
  final ValueChanged<bool> onVote;

  @override
  Widget build(BuildContext context) {
    return WhiteCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('이 추천이 도움이 됐나요?', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OptionBox('도움돼요', pill: true, selected: vote == true, onTap: () => onVote(true)),
              OptionBox('아니에요', pill: true, selected: vote == false, onTap: () => onVote(false)),
            ],
          ),
          if (vote != null) ...[const SizedBox(height: 8), const Text('의견 고마워요. 추천을 다듬는 데 쓸게요.', style: AppText.small)],
        ],
      ),
    );
  }
}
