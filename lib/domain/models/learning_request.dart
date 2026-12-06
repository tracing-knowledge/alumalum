import 'academy.dart';

const lessonStyles = ['토론·발표', '모둠·프로젝트', '사고력·창의', '개별 지도'];

/// 설문과 자연어 입력이 함께 사용하는 학습 목표와 등록 과정의 표기.
const subjectTopics = <String, Map<String, List<String>>>{
  '국어': {
    '독해': ['독해', '비문학', '읽기', '문해'],
    '문학': ['문학', '현대시', '고전시가'],
    '글쓰기': ['글쓰기', '작문', '쓰기'],
  },
  '영어': {
    '말하기': ['말하기', '회화', '스피킹', 'speaking', 'conversation', '발표'],
    '듣기': ['듣기', '리스닝', 'listening'],
    '독해': ['독해', '리딩', 'reading', '읽기'],
    '문법': ['문법', '어법', 'grammar'],
    '영작': ['영작', '라이팅', 'writing'],
  },
  '수학': {
    '연산 실수': ['연산', '계산'],
    '문제 풀이': ['문제풀이', '문제해결', '유형', '응용'],
    '서술형이 약해요': ['서술형', '풀이과정'],
  },
  '과학': {
    '실험': ['실험', '탐구실습'],
    '과학 개념': ['개념', '원리'],
  },
  '미술': {
    '소묘': ['소묘', '드로잉', '데생'],
    '채색': ['채색', '수채화', '색채'],
    '디자인': ['디자인', '조형'],
  },
  '논술': {
    '글쓰기': ['글쓰기', '작문', '첨삭', '논증'],
  },
  '코딩': {
    '프로그래밍': ['프로그래밍', '파이썬', 'python', '스크래치', '코딩'],
    '알고리즘': ['알고리즘', '자료구조', '정보올림피아드'],
  },
  '외국어': {
    '회화': ['회화', '말하기', '스피킹'],
    '자격시험': ['자격', 'jlpt', 'hsk', 'delf'],
  },
  '입시': {
    '면접': ['면접', '구술'],
    '수능 대비': ['수능', '모의고사'],
  },
};

/// 특정 교과에 속하지 않는 활동. 과정명이나 반 이름에 적힌 활동만 추천 근거로 쓴다.
const skillActivities = <String, List<String>>{
  '토론': ['토론', '토의', '디베이트', 'debate', '하브루타'],
  '발표·스피치': ['발표', '스피치', '프레젠테이션', '프리젠테이션', 'public speaking'],
  '사고력·문제 해결': ['사고력', '문제 해결', '창의 사고', '창의적 사고'],
  '협업': ['협업', '협동', '모둠', '팀 프로젝트', '팀 활동', '팀워크'],
  'AI 활용': ['인공지능', 'AI', '머신러닝', '딥러닝', '생성형 AI', '챗GPT'],
  '코딩·로봇': ['코딩', '로봇', '로보틱스', '프로그래밍', '스크래치', '파이썬', 'python', 'robotics'],
};

const maxProfileInterests = 10; // users.interests의 Firestore 한도
final _aiToken = RegExp(r'(^|[^a-z])ai([^a-z]|$)', caseSensitive: false);

bool matchesSkill(String text, String skill) {
  final compact = _compact(text);
  return skillActivities[skill]?.any((word) => word == 'AI' ? _aiToken.hasMatch(text) : compact.contains(_compact(word))) ?? false;
}

const supportWords = {
  '숙제 습관': ['숙제', '과제관리', '학습관리', '학습코칭'],
  '학원 적응': ['적응', '신입상담', '입문상담'],
};

bool mentionsSubject(String text, String subject) {
  if (subject == '국어') return text.replaceAll(RegExp('외국어|중국어|한국어'), '').contains('국어');
  if (subject == '외국어') return RegExp('외국어|중국어|일본어|불어|프랑스어|독일어|스페인어').hasMatch(text);
  return text.contains(subject);
}

List<String> surveyWorries(String? subject) => [...?subjectTopics[subject]?.keys, '숙제 습관', '심화 도전', '학원 적응'];

List<String> surveyChoices(String? subject) => [...surveyWorries(subject), ...skillActivities.keys];

String _compact(String text) => text.toLowerCase().replaceAll(RegExp(r'\s+'), '');

bool matchesTopic(String text, String? subject, String topic) {
  if (skillActivities.containsKey(topic)) return matchesSkill(text, topic);
  final words = subjectTopics[subject]?[topic] ?? supportWords[topic] ?? const <String>[];
  final value = _compact(text);
  return words.any((word) => value.contains(_compact(word)));
}

// 국·영·수처럼 명시된 교과 묶음만 약자로 해석한다.
const _shortSubjects = {'국어': '국', '영어': '영', '수학': '수', '과학': '과'};
final _subjectGroup = RegExp(r'[(（]([국영수과](?:[·,/ㆍ\s]*[국영수과])+)[)）]');
bool namesSubject(String text, String subject) {
  if (mentionsSubject(text, subject)) return true;
  final code = _shortSubjects[subject];
  return code != null && _subjectGroup.allMatches(text).any((m) => m[1]!.contains(code));
}

/// 학년(초3 · 중1 · 성인)의 학교급. 교육청 교습과정의 '대상 학교급'과 견준다.
String? _schoolOf(String? grade) => switch (grade == null || grade.isEmpty ? '' : grade[0]) {
  '초' => '초등',
  '중' => '중등',
  '고' => '고등',
  '성' => '성인',
  _ => null,
};

bool courseFor(Course c, String? grade, String? subject) {
  final school = _schoolOf(grade);
  // 재수 과정은 재학생에게 권하지 않는다.
  if (school != null && school != '성인' && c.name.contains('재수')) return false;
  final schoolOk = school == null || c.level.isEmpty || c.level.contains(school) || c.level.contains('미구분');
  final generic = c.subject.isEmpty || c.subject == '종합' || c.subject.contains('미구분');
  final subjectOk = subject == null || (generic ? namesSubject(c.name, subject) : namesSubject(c.subject, subject));
  return schoolOk && subjectOk && namesGrade(c.name, grade) != false;
}

// '고1-3', '고2,3', '고등수학2학년'은 대상 학년이다. '고등수학Ⅱ' 같은 과목 번호는 학년으로 읽지 않는다.
final _schoolYears = RegExp(r'([초중고])(?:등(?:학교)?)?\s*\(?\s*([1-6](?:\s*[-~–,·ㆍ/]\s*[1-6])*)(?!\d)');
final _yearSuffix = RegExp(r'([1-6](?:\s*[-~–,·ㆍ/]\s*[1-6])*)\s*학년');
final _gradeCode = RegExp(r'^[초중고][1-6]$');
final _repeatedSchool = RegExp(r'([초중고])([1-6])\s*([-~–])\s*\1([1-6])');
final _yearSeparators = RegExp(r'\s*[-~–,·ㆍ/]\s*');
bool? namesGrade(String name, String? grade) {
  if (grade == null || !_gradeCode.hasMatch(grade)) return null;
  final year = int.parse(grade[1]);
  bool includes(String group) {
    final values = group.split(_yearSeparators).map(int.parse).toList();
    return values.contains(year) || (RegExp('[-~–]').hasMatch(group) && year >= values.first && year <= values.last);
  }

  final text = name.replaceAll('기초', '기본').replaceAll(RegExp(r'1\s*[:대]\s*1'), '개별').replaceAllMapped(_repeatedSchool, (m) => '${m[1]}${m[2]}${m[3]}${m[4]}');
  final groups = _schoolYears.allMatches(text).toList();
  if (groups.isNotEmpty) return groups.any((m) => m[1] == grade[0] && includes(m[2]!));
  final years = _yearSuffix.allMatches(name).toList();
  return years.isEmpty ? null : years.any((m) => includes(m[1]!));
}

class LearningIntent {
  const LearningIntent({
    this.subject,
    this.topics = const [],
    this.courseTerms = const [],
    this.level,
    this.preferredLevel,
    this.budget,
    this.shuttle = false,
    this.smallClass = false,
    this.style,
    this.local = false,
  });

  final String? subject, level, style;
  final String? preferredLevel;
  final List<String> topics, courseTerms;
  final int? budget;
  final bool shuttle, smallClass, local;

  bool get hasCriteria => subject != null || topics.isNotEmpty || courseTerms.isNotEmpty || level != null || budget != null || shuttle || smallClass || style != null;
}
