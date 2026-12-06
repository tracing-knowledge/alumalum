import 'learning_request.dart';

// 시연용 화면(라운지 · 상담 · 알림 · 알림장 · 리뷰 · 학습 기록 · 학원 추천 · 제휴 혜택)의 데이터 모양.
// 서버에 저장하지 않고 DemoStore 가 앱 메모리에만 들고 있다(앱을 다시 켜면 예시 데이터로 돌아간다).

class LoungePost {
  LoungePost({
    required this.id,
    required this.cat,
    required this.title,
    required this.author,
    required this.at,
    this.body = '',
    this.region = '',
    this.ad = false,
    this.likes = 0,
    this.event,
    this.expert,
    this.badge,
    this.highlight,
    this.ownerUid,
    List<Comment>? comments,
  }) : comments = comments ?? [];

  final String id, cat, title, author, body, region;
  final DateTime at;
  final bool ad;

  /// 이 휴대폰에서 쓴 글의 작성자 uid. 예시 글은 null.
  final String? ownerUid;

  /// 설명회 · 레벨테스트 · 특강의 일정 정보
  final EventInfo? event;

  /// 익명 커뮤니티의 전문가 답변(PLUS 회원에게 공개)
  final String? expert;

  /// 카드 오른쪽 위 글자(예: '잔여 4자리'). 없으면 몇 분 전.
  final String? badge;

  /// 카드 아래 색 글자(예: '첫 달 10% 할인')
  final String? highlight;
  int likes;
  bool liked = false, saved = false;
  final List<Comment> comments;
}

class EventInfo {
  EventInfo({required this.day, required this.when, required this.where, required this.target, required this.cost, required this.cap, required this.applied, this.steps = const []});

  final DateTime day;
  final String when, where, target, cost;
  final int cap;
  int applied;
  bool joined = false;
  final List<String> steps;
}

class Comment {
  Comment(this.name, this.text, this.at, {this.who = ''});

  final String name, text, who;
  final DateTime at;
}

class Job {
  const Job({required this.side, required this.kind, required this.title, required this.meta, required this.pay, required this.due});

  /// 구인 · 구직
  final String side, kind, title, meta, pay, due;
}

class ConsultCard {
  const ConsultCard({required this.kid, required this.prog, required this.worries, required this.how, required this.memo});

  final String kid, prog, how, memo;
  final List<String> worries;
}

class Thread {
  Thread({required this.id, required this.academy, required this.parent, required this.card, required this.at, this.status = '새 상담', this.incoming = false, this.ownerUid, List<Msg>? msgs})
    : msgs = msgs ?? [];

  final String id, academy, parent;

  /// 다른 학부모가 보낸 상담(학원 관계자 상담함에만 보인다)
  final bool incoming;

  /// 상담 카드를 보낸 학부모 uid. 예시 상담은 null(누구에게나 보인다).
  final String? ownerUid;
  final ConsultCard card;
  DateTime at;
  String status;
  final List<Msg> msgs;
}

class Msg {
  Msg(this.fromStaff, this.text, this.at, {this.auto = false});

  final bool fromStaff;

  /// 시연용 자동 답장(실제 학원이 보낸 말이 아님)
  final bool auto;
  final String text;
  final DateTime at;
}

class Notice {
  Notice({required this.academy, required this.title, required this.body, required this.at, this.urgent = false});

  final String academy, title, body;
  final DateTime at;
  final bool urgent;
  bool acked = false;
}

/// 알림장의 숙제 · 선생님 코멘트
class Homework {
  Homework({required this.academy, required this.title, required this.at, this.due = '', this.comment = false, this.by = '', this.done = false});

  final String academy, title, due, by;
  final DateTime at;
  final bool comment;
  bool done;
}

class Qna {
  Qna({required this.academy, required this.q, required this.at, this.a, this.aBy = ''});

  final String academy, q, aBy;
  final DateTime at;
  String? a;
}

/// 주간 시간표 한 칸 묶음. days 는 1(월) ~ 7(일).
class Lesson {
  const Lesson({required this.academy, required this.label, required this.color, required this.days, required this.start, required this.end});

  final String academy, label, start, end;
  final int color;
  final List<int> days;
}

class AttendLog {
  const AttendLog({required this.time, required this.kind, required this.academy, required this.via, this.planned = false});

  final String time, kind, academy, via;
  final bool planned;
}

class Noti {
  Noti({required this.kind, required this.lead, required this.bold, required this.tail, required this.at});

  /// hw · chat · card · notice
  final String kind, lead, bold, tail;
  final DateTime at;
  bool read = false;
}

class Review {
  Review({required this.stars, required this.text, required this.nick, required this.at, this.subject, this.level, this.styles = const []});

  final int stars;
  final String text, nick;
  final String? subject;
  final DateTime at;

  /// 다녀 본 사람이 고른 수업 수준(기초 · 내신 · 심화). 난이도별 추천의 근거로 쌓인다. 고르지 않았으면 null.
  final String? level;

  /// 다녀 본 사람이 고른 수업 방식(DemoStore.styles). 학원 목록에는 수업 방식 정보가 없어 리뷰로 모은다.
  final List<String> styles;
}

/// 맞춤 추천 설문의 답. 자녀 한 명 · 과목 하나에 대해 답한다. 선택지는 DemoStore 에 있다.
class Survey {
  const Survey({
    this.prog = '',
    this.request = '',
    this.intent,
    this.terms = const [],
    this.matchAll = false,
    this.kid = 0,
    this.subject,
    this.worries = const [],
    this.level,
    this.style,
    this.smallClass = false,
    this.shuttle = false,
    this.budget,
  });

  final bool matchAll;
  final String request;
  final LearningIntent? intent;
  final List<String> terms;
  List<String> get courseTerms => {...terms, ...?intent?.courseTerms}.toList();
  String? get matchedSubject => subject ?? intent?.subject;
  List<String> get supports => {...worries, ...?intent?.topics}.where(supportWords.containsKey).toList();
  List<String> get topics => {...worries, ...?intent?.topics}.where((w) => skillActivities.containsKey(w) || (subjectTopics[matchedSubject]?.containsKey(w) ?? false)).toList();

  /// 몇째 자녀인지(학부모). 학생 계정은 0.
  final int kid;

  /// 과목. null 이면 전체.
  final String? subject;

  /// 지금 진도(DemoStore.progs)
  final String prog;

  /// 선택한 과목의 고민과 공통 고민
  final List<String> worries;

  /// 직접 고른 수업 수준(기초 · 내신 · 심화). null 이면 진도와 고민으로 정한다.
  final String? level;

  /// 원하는 수업 방식(DemoStore.styles). 고르지 않았으면 null.
  final String? style;

  /// 소수 정예(정원이 적은 반)를 원하는지
  final bool smallClass;

  /// 셔틀이 필요한지
  final bool shuttle;

  /// 월 예산(원). 상관없으면 null.
  final int? budget;
}

/// 학원 관계자 화면의 원생(출결 입력 대상)
class Pupil {
  Pupil(this.name, this.grade);

  final String name, grade;
  String? inAt, outAt;
}

/// 학습 기록 한 건. 메모 · 시험 · 상담 · 독서를 직접 적어 모아 둔다(학원을 정한 뒤에도 계속 쓰는 기능).
class StudyRecord {
  StudyRecord({required this.id, required this.kind, required this.title, required this.at, this.body = '', this.pinned = false, this.ownerUid});

  final String id;

  /// 메모 · 시험 · 상담 · 독서
  String kind, title, body;
  DateTime at;
  bool pinned;

  /// 이 휴대폰에서 쓴 기록의 작성자 uid. 예시 기록은 null(누구에게나 보인다).
  final String? ownerUid;
}

/// 이용자가 추천한 동네 학원. 학원이 등록되면 추천한 사람에게 혜택을 준다.
class Suggestion {
  Suggestion({required this.name, required this.dong, required this.at, this.subjects = const [], this.memo = '', this.ownerUid, this.status = '검토 중'});

  final String name, dong, memo;
  final List<String> subjects;
  final DateTime at;
  final String? ownerUid;

  /// 검토 중 · 등록 완료
  String status;
}

/// 제휴처(교재 · 학습용품 · 문구). 실제 업체와 겹치지 않는 가상 이름이다.
class Partner {
  const Partner({required this.id, required this.cat, required this.name, required this.desc, required this.code});

  final String id, cat, name, desc;

  /// 제휴처 결제 화면에 넣는 할인 코드
  final String code;
}

/// 수업에서 쓰는 교재(알림장 · 제휴 혜택의 '이번 학기 교재')
class Textbook {
  const Textbook({required this.academy, required this.title, required this.price});

  final String academy, title;
  final int price;
}

/// '12분 전' · '3시간 전' · '어제' · '10/14'
String ago(DateTime t, [DateTime? now]) {
  final d = (now ?? DateTime.now()).difference(t);
  if (d.inMinutes < 1) return '방금';
  if (d.inMinutes < 60) return '${d.inMinutes}분 전';
  if (d.inHours < 24) return '${d.inHours}시간 전';
  if (d.inDays < 2) return '어제';
  return '${t.month}/${t.day}';
}

/// '10/24(토)'
String mdw(DateTime t) => '${t.month}/${t.day}(${'월화수목금토일'[t.weekday - 1]})';

String hm(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
