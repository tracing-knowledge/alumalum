import '../../../../domain/models/academy.dart';
import '../../../../domain/models/demo.dart';
import '../../../../domain/models/learning_request.dart';
import '../../home/view_models/academy_search_view_model.dart' show ageOfGrade, kSubjects;

// 설문 기반 맞춤 추천(교수님 피드백 261130: 추천의 신뢰성).
// 입력에서 얻은 조건을 등록 정보와 대조한다. 학원명과 추천 근거는 로컬 데이터에서만 가져온다.
// 조건마다 맞는지 · 정보가 없는지 · 안 맞는지를 근거와 출처와 함께 돌려줘서, 화면이 "왜 이 학원인지"를 보여 줄 수 있게 한다.
// 광고 여부는 점수에 넣지 않는다.

/// 아이에게 맞는 수업 수준. [words] 는 학원 등록 정보에서 찾는 낱말.
enum StudyLevel {
  basic('기초', '기초 다지기', '개념 · 보충', ['기초', '기본', '입문', '초급', '개념', '보충']),
  school('내신', '내신 · 교과', '학교 진도 · 시험 대비', ['내신', '교과', '정규', '종합', '중급', '수능']),
  advanced('심화', '심화 · 선행', '경시 · 특목 · 사고력', ['심화', '선행', '경시', '영재', '특목', '최상위', '고급', '사고력', '올림피아드']);

  const StudyLevel(this.short, this.label, this.sub, this.words);

  /// 리뷰와 설문에서 쓰는 짧은 이름(기초 · 내신 · 심화)
  final String short;
  final String label, sub;
  final List<String> words;
}

// 수준을 정하는 설문 답. 글자는 DemoStore.progs · worries 의 선택지와 같아야 한다(테스트가 확인한다).
const kAdvancedProg = '1년 이상 선행';
const kAdvancedWorry = '심화 도전';
const kSchoolOnlyProg = '학교 진도만';
const kBasicWorries = ['연산 실수', '숙제 습관'];

/// 설문 답 → 수업 수준 규칙. 화면의 '수준은 이렇게 정해요'에 그대로 보인다.
/// [levelFromSurvey] 와 같은 순서 · 같은 내용이어야 한다. 규칙을 바꿀 때는 둘을 같이 고친다.
List<(String, StudyLevel)> levelRulesFor(String? subject) {
  final basic = kBasicWorries.where(surveyWorries(subject).contains).map((w) => "'$w'").join(' 또는 ');
  return [("진도가 '$kAdvancedProg'이거나 고민에 '$kAdvancedWorry'", StudyLevel.advanced), ("진도가 '$kSchoolOnlyProg'이고 고민에 $basic", StudyLevel.basic), ('그 밖의 진도 응답', StudyLevel.school)];
}

/// 설문 답으로 정한 수업 수준과 그렇게 정한 까닭. 까닭은 화면에 그대로 보이는 한 문장이다.
({StudyLevel level, String why}) levelFromSurvey(Survey s) {
  final picked = StudyLevel.values.where((l) => l.short == s.level).firstOrNull;
  if (picked != null) return (level: picked, why: '직접 고른 수준이에요');
  String by(String answers) => '$answers 답으로 정했어요';
  if (s.prog == kAdvancedProg) return (level: StudyLevel.advanced, why: by("진도 '${s.prog}'"));
  if (s.worries.contains(kAdvancedWorry)) return (level: StudyLevel.advanced, why: by("고민 '$kAdvancedWorry'"));
  final worry = s.worries.where((w) => kBasicWorries.contains(w) && surveyWorries(s.matchedSubject).contains(w)).firstOrNull;
  if (s.prog == kSchoolOnlyProg && worry != null) return (level: StudyLevel.basic, why: by("진도 '${s.prog}' · 고민 '$worry'"));
  return (level: StudyLevel.school, why: by("진도 '${s.prog}'"));
}

/// '소수 정예'로 보는 반 정원(명)
const kSmallClassCap = 8;

/// 수업 방식을 뜻하는 낱말. 이용자 평가가 없을 때 반 이름 · 과정명 · 특징 · 학원 이름에서 찾는다.
/// 열쇠는 DemoStore.styles 의 선택지와 같아야 한다(테스트가 확인한다).
const kStyleWords = {
  '토론·발표': ['토론', '발표', '하브루타'],
  '모둠·프로젝트': ['모둠', '프로젝트', '협동'],
  '사고력·창의': ['사고력', '창의', '융합', '로봇'],
  '개별 지도': ['개별', '1:1', '일대일'],
};

/// 근거가 어디서 왔는지. 화면에 출처 꼬리표로 보인다.
enum EvidenceSource {
  /// 학원 관계자가 앱에서 직접 등록한 반
  academy('학원 등록'),

  /// 경기도교육청 등록 교습과정 · 교습비
  office('교육청 등록'),

  /// 다녀 본 이용자가 리뷰에 남긴 수업 수준 · 수업 방식
  users('이용자 평가'),

  /// 학원 목록의 대상 나이 · 동네 · 특징 · 이름
  info('학원 정보'),

  /// 수준 근거가 없을 때의 약한 짐작
  guess('추정');

  const EvidenceSource(this.label);
  final String label;
}

class Evidence {
  const Evidence(this.source, this.text);

  final EvidenceSource source;
  final String text;
}

/// 설문 조건이 학원 정보와 맞는지. 정보가 없으면 '안 맞음'이 아니라 '모름'으로 둔다.
enum CheckState { ok, unknown, miss }

/// 설문 조건 하나를 학원 정보와 맞춰 본 결과
class Check {
  const Check(this.label, this.state, this.text, [this.source]);

  /// 조건 이름. 예: 수준 · 수업 방식 · 반 크기 · 예산 · 셔틀
  final String label;
  final CheckState state;

  /// 맞춰 본 학원 정보. 예: "교습과정 '영어중등심화'" · '월 25만원부터' · '정원 정보 없음'
  final String text;

  /// 그 정보의 출처. 정보가 없으면 null.
  final EvidenceSource? source;
}

/// 수준 근거가 얼마나 확실한지
enum Confidence {
  high('근거 충분'),
  mid('근거 보통'),
  low('정보 부족');

  const Confidence(this.label);
  final String label;
}

class LevelPick {
  const LevelPick({required this.academy, required this.score, required this.confidence, required this.reasons, required this.checks, required this.basics});

  final Academy academy;
  final int score;
  final Confidence confidence;

  /// 수준 근거 → 기본 정보 → 추정 순서. 확실한 근거가 앞에 온다.
  final List<Evidence> reasons;

  /// 설문 조건별 결과. 수준이 맨 앞이고, 답한 조건만 들어 있다.
  final List<Check> checks;

  /// 조건과 따로 보여 주는 기본 정보(대상 나이 · 동네 · 교습비 공개)
  final List<Evidence> basics;
}

class LevelResult {
  const LevelResult({required this.backed, required this.unknown});

  /// 수준 근거가 확인된 학원(점수 높은 순)
  final List<LevelPick> backed;

  /// 학년 · 과목은 맞지만 수준 정보가 아직 없는 학원. 이용자 평가가 쌓이면 위로 올라간다.
  final List<LevelPick> unknown;
}

/// 미술 입시 과목 이름(기초디자인 · 기초조형 · 기초소묘)의 '기초'는 수준이 아니다.
final _notALevel = RegExp('기초(디자인|조형|소묘)');

/// 학원 이름에서는 수준으로 보지 않는 낱말. '○○종합학원'은 학원 종류이지 수업 수준이 아니다.
const _notInName = ['종합', '정규'];

/// [text] 에 들어 있는 수준 낱말. 없으면 null.
String? _wordIn(String text, StudyLevel? level) {
  if (level == null) return null;
  final t = text.replaceAll(_notALevel, '');
  return level.words.where(t.contains).firstOrNull;
}

bool _scopedInfo(String text, Academy academy, String? subject) {
  if (subject == null) return true;
  if (kSubjects.any((s) => s != subject && namesSubject(text, s))) return false;
  return academy.subjects.singleOrNull == subject || namesSubject(text, subject);
}

/// 등록 정보만으로 이 학원에 수준 근거가 하나라도 있는지(데이터 채움 정도를 셀 때 쓴다).
bool hasLevelInfo(Academy a) => StudyLevel.values.any((l) {
  final inName = _wordIn(a.name, l);
  return (inName != null && !_notInName.contains(inName)) || a.tags.any((t) => _wordIn(t, l) != null) || a.courses.any((c) => _wordIn(c.name, l) != null);
});

bool eligibleForRequest(Academy a, String? grade, String? subject) {
  final band = grade == null ? null : ageOfGrade(grade);
  final ageOk = band == null || (band == '성인' ? a.adult : a.levels.isEmpty || a.levels.contains(band));
  return ageOk && (subject == null || a.subjects.contains(subject));
}

/// [grade] 학년 아이에게 [level] 수준으로 맞는 학원을 고르고, 설문의 다른 조건도 하나씩 맞춰 본다.
/// [classes] 는 학원이 앱에서 직접 등록한 반, [reviews] 는 이용자가 남긴 리뷰(수준 · 수업 방식 평가 포함). 둘 다 학원 ID 로 찾는다.
/// [style] · [smallClass] · [budget] · [shuttle] 은 설문에서 답한 조건이다. 답하지 않은 조건은 보지 않는다.
LevelResult recommendByLevel({
  required List<Academy> all,
  required String area,
  required StudyLevel? level,
  StudyLevel? preferredLevel,
  bool requireCourse = false,
  List<String> topics = const [],
  List<String> courseTerms = const [],
  List<String> supports = const [],
  bool requireAllChecks = false,
  String? grade,
  String? subject,
  String? style,
  bool smallClass = false,
  int? budget,
  bool shuttle = false,
  Map<String, List<AcademyClass>> classes = const {},
  Map<String, List<Review>> reviews = const {},
  int max = 10,
  int maxUnknown = 5,
}) {
  final band = grade == null ? null : ageOfGrade(grade);
  final focus = [...topics, ...courseTerms];
  final picks = <LevelPick>[];
  for (final a in all) {
    if (!eligibleForRequest(a, grade, subject)) continue;

    var score = 0;
    final strong = <Evidence>[], some = <Evidence>[], base = <Evidence>[], guess = <Evidence>[];
    // 이 아이에게 해당하는 반(학원 등록)과 교습과정(교육청 등록)
    bool fitsCourse(String name, int? fee, int? cap) {
      if (!topics.every((t) => matchesTopic(name, subject, t)) || !courseTerms.every((t) => name.toLowerCase().contains(t.toLowerCase()))) return false;
      if (!requireAllChecks) return true;
      if (budget != null && (fee == null || fee <= 0 || fee > budget)) return false;
      if (smallClass && (cap == null || cap <= 0 || cap > kSmallClassCap)) return false;
      return level == null || (!requireCourse && budget == null && !smallClass && focus.isEmpty) || _wordIn(name, level) != null;
    }

    final mine = (classes[a.id] ?? const <AcademyClass>[]).where((c) => (subject == null || c.subject == subject) && (grade == null || c.grade == grade) && fitsCourse(c.name, c.fee, c.cap)).toList();
    final courses = a.courses.where((c) => courseFor(c, grade, subject) && fitsCourse(c.name, c.monthly, c.cap)).toList();
    final written = (reviews[a.id] ?? const <Review>[]).where((r) => r.subject != null && (subject == null || r.subject == subject));

    // 1) 학원이 직접 등록한 반. 선택한 학년의 반만 여기까지 온다.
    final leveled = mine.where((c) => _wordIn(c.name, level) != null).toList();
    if (leveled.isNotEmpty) {
      final c = leveled.first;
      score += c.grade == grade ? 8 : 7;
      strong.add(Evidence(EvidenceSource.academy, "반 '${c.grade} ${c.name}'"));
    }

    // 2) 교육청에 등록한 교습과정 이름
    final named = courses.where((c) => _wordIn(c.name, level) != null).toList();
    if (named.isNotEmpty) {
      score += named.length > 1 ? 8 : 6;
      strong.add(Evidence(EvidenceSource.office, "교습과정 '${named.first.name}'${named.length > 1 ? ' 외 ${named.length - 1}' : ''}"));
    }

    // 3) 다녀 본 이용자가 고른 수업 수준
    final votes = level == null || focus.isNotEmpty ? 0 : written.where((r) => r.level == level.short).length;
    if (votes > 0) {
      score += 3 * votes.clamp(0, 3);
      (votes >= 2 ? strong : some).add(Evidence(EvidenceSource.users, '수준 평가 $votes건'));
    }

    // 4) 특징 · 학원 이름
    final infoTags = a.tags.where((t) => _scopedInfo(t, a, subject));
    final tag = focus.isNotEmpty ? null : infoTags.where((t) => _wordIn(t, level) != null).firstOrNull;
    if (tag != null) {
      score += 4;
      some.add(Evidence(EvidenceSource.info, "특징 '$tag'"));
    }
    final inName = _wordIn(a.name, level);
    if (focus.isEmpty && inName != null && !_notInName.contains(inName) && _scopedInfo(a.name, a, subject)) {
      score += 3;
      some.add(Evidence(EvidenceSource.info, "이름에 '$inName'"));
    }

    // 5) 기본 정보: 대상 나이 · 동네 · 교습비 공개
    if (band != null && band != '성인' && a.levels.contains(band)) {
      score += 4;
      base.add(Evidence(EvidenceSource.info, '$band 대상'));
    }
    if (area.isNotEmpty && a.area == area) {
      score += 3;
      base.add(Evidence(EvidenceSource.info, '우리 동네 ${a.dong}'));
    }
    if (courses.any((c) => (c.monthly ?? 0) > 0)) {
      score += 1;
      base.add(const Evidence(EvidenceSource.office, '교습비 공개'));
    }
    if (a.addr.isNotEmpty) score += 1;

    // 6) 수준 근거가 없을 때만 쓰는 약한 추정. 화면에 '추정'으로 보인다.
    final levelBacked = strong.isNotEmpty || some.isNotEmpty;
    final needsCourse = requireCourse || focus.isNotEmpty || level == null || (requireAllChecks && (budget != null || smallClass));
    Evidence? requestEvidence;
    if (needsCourse) {
      var best = -1;
      void consider(String name, int gradeScore, Evidence evidence) {
        // '경시 기초'는 경시 입문반이다. 일반 과목에서 어려움을 겪는 학생에게 우선하지 않는다.
        final advancedTrack = preferredLevel == StudyLevel.basic && _wordIn(name, StudyLevel.advanced) != null;
        final rank = gradeScore + (!advancedTrack && _wordIn(name, preferredLevel) != null ? 8 : 0);
        if (rank > best) {
          best = rank;
          requestEvidence = evidence;
        }
      }

      for (final c in mine) {
        consider(c.name, grade != null && c.grade == grade ? 3 : 0, Evidence(EvidenceSource.academy, "반 '${c.grade} ${c.name}'"));
      }
      for (final c in courses) {
        final gradeScore = namesGrade(c.name, grade) == true
            ? 3
            : grade != null && c.level.isNotEmpty && !c.level.contains('미구분')
            ? 1
            : 0;
        consider(c.name, gradeScore, Evidence(EvidenceSource.office, "교습과정 '${c.name}'"));
      }
      if (requestEvidence != null) score += 6 + best;
    }
    final courseEvidence = requestEvidence;
    final backed = (level == null || levelBacked) && (!needsCourse || courseEvidence != null);
    if (!backed) {
      final caps = courses.map((c) => c.cap).whereType<int>().toList()..sort();
      if (level == StudyLevel.basic && caps.isNotEmpty && caps.first <= kSmallClassCap) {
        score += 2;
        guess.add(Evidence(EvidenceSource.guess, '정원 ${caps.first}명 소수반'));
      }
      if (level == StudyLevel.school && subject != null && courses.any((c) => c.subject.contains(subject))) {
        score += 2;
        guess.add(Evidence(EvidenceSource.guess, "교과 과정 '${courses.firstWhere((c) => c.subject.contains(subject)).name}'"));
      }
    }

    // 7) 설문의 조건을 하나씩 맞춰 본다. 맞으면 더하고, 안 맞으면 빼고, 정보가 없으면 그대로 둔다.
    final checks = <Check>[
      if (level != null)
        if (levelBacked)
          for (final e in [...strong, ...some]) Check('수준', CheckState.ok, e.text, e.source)
        else
          const Check('수준', CheckState.unknown, '수준 정보 없음'),
      if (needsCourse) Check(focus.isEmpty ? '수업' : focus.join(' · '), courseEvidence == null ? CheckState.unknown : CheckState.ok, courseEvidence?.text ?? '해당 수업 정보 없음', courseEvidence?.source),
    ];
    for (final support in supports) {
      final sources = [
        for (final c in mine) Evidence(EvidenceSource.academy, c.name),
        for (final c in courses) Evidence(EvidenceSource.office, c.name),
        for (final t in infoTags) Evidence(EvidenceSource.info, t),
      ];
      final evidence = sources.where((e) => matchesTopic(e.text, subject, support)).firstOrNull;
      if (evidence != null) score += 3;
      checks.add(Check(support, evidence == null ? CheckState.unknown : CheckState.ok, evidence?.text ?? '지도 정보 없음', evidence?.source));
    }
    if (style != null) {
      final words = kStyleWords[style] ?? const <String>[];
      bool has(String t) => words.any(t.contains);
      final styleVotes = written.where((r) => r.styles.contains(style)).length;
      final inClass = mine.map((c) => c.name).where(has).firstOrNull;
      final inCourse = courses.map((c) => c.name).where(has).firstOrNull;
      final inTag = infoTags.where(has).firstOrNull;
      final found = styleVotes > 0
          ? Check('수업 방식', CheckState.ok, '$style 평가 $styleVotes건', EvidenceSource.users)
          : inClass != null
          ? Check('수업 방식', CheckState.ok, "반 '$inClass'", EvidenceSource.academy)
          : inCourse != null
          ? Check('수업 방식', CheckState.ok, "교습과정 '$inCourse'", EvidenceSource.office)
          : inTag != null
          ? Check('수업 방식', CheckState.ok, "특징 '$inTag'", EvidenceSource.info)
          : _scopedInfo(a.name, a, subject) && has(a.name)
          ? const Check('수업 방식', CheckState.ok, '학원 이름', EvidenceSource.info)
          : const Check('수업 방식', CheckState.unknown, '수업 방식 정보 없음');
      if (found.state == CheckState.ok) score += 4;
      checks.add(found);
    }
    if (smallClass) {
      final own = mine.map((c) => c.cap).where((c) => c > 0).toList();
      final caps = [...own, ...courses.map((c) => c.cap).whereType<int>().where((c) => c > 0)]..sort();
      if (caps.isEmpty) {
        checks.add(const Check('반 크기', CheckState.unknown, '정원 정보 없음'));
      } else {
        final ok = caps.first <= kSmallClassCap;
        score += ok ? 4 : -4;
        checks.add(
          Check('반 크기', ok ? CheckState.ok : CheckState.miss, ok ? '정원 ${caps.first}명 반' : '가장 작은 반이 정원 ${caps.first}명', own.contains(caps.first) ? EvidenceSource.academy : EvidenceSource.office),
        );
      }
    }
    if (budget != null) {
      final own = mine.map((c) => c.fee).where((f) => f > 0).toList();
      var fees = [...own, ...courses.map((c) => c.monthly).whereType<int>().where((f) => f > 0)]..sort();
      // 아무 범위도 지정하지 않은 검색에만 학원 전체 최저가를 쓸 수 있다.
      if (fees.isEmpty && grade == null && subject == null && focus.isEmpty && !requireAllChecks && a.fee?.min != null) fees = [a.fee!.min!];
      if (fees.isEmpty) {
        checks.add(const Check('예산', CheckState.unknown, '교습비 정보 없음'));
      } else {
        final ok = fees.first <= budget;
        score += ok ? 4 : -6;
        checks.add(Check('예산', ok ? CheckState.ok : CheckState.miss, '월 ${won(fees.first)}부터', own.contains(fees.first) ? EvidenceSource.academy : EvidenceSource.office));
      }
    }
    if (shuttle) {
      if (a.shuttle == true) score += 3;
      checks.add(a.shuttle == true ? const Check('셔틀', CheckState.ok, '운행', EvidenceSource.info) : const Check('셔틀', CheckState.unknown, '운행 여부 미정'));
    }

    final confirmed = backed && (!requireAllChecks || checks.every((c) => c.state == CheckState.ok));
    final confidence = !confirmed
        ? Confidence.low
        : strong.isNotEmpty || needsCourse
        ? Confidence.high
        : Confidence.mid;
    picks.add(LevelPick(academy: a, score: score, confidence: confidence, reasons: [?courseEvidence, ...strong, ...some, ...base, ...guess], checks: checks, basics: base));
  }
  int order(LevelPick x, LevelPick y) => y.score != x.score ? y.score - x.score : x.academy.name.compareTo(y.academy.name);
  return LevelResult(
    backed: (picks.where((p) => p.confidence != Confidence.low).toList()..sort(order)).take(max).toList(),
    unknown: (picks.where((p) => p.confidence == Confidence.low).toList()..sort(order)).take(maxUnknown).toList(),
  );
}
