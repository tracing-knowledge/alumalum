import 'package:alumalum/data/repositories/academy_repository.dart';
import 'package:alumalum/data/repositories/user_repository.dart';
import 'package:alumalum/data/services/auth_service.dart';
import 'package:alumalum/data/services/learning_request_service.dart';
import 'package:alumalum/domain/models/learning_request.dart';
import 'package:alumalum/domain/models/academy.dart' show won;
import 'package:alumalum/domain/models/demo.dart';
import 'package:alumalum/domain/models/user_profile.dart';
import 'package:alumalum/routing/router.dart';
import 'package:alumalum/ui/core/theme.dart';
import 'package:alumalum/ui/core/widgets/choices.dart';
import 'package:alumalum/ui/features/demo/demo_store.dart';
import 'package:alumalum/ui/features/home/view_models/academy_search_view_model.dart';
import 'package:alumalum/ui/features/my/plan_data.dart';
import 'package:alumalum/ui/features/session/session_view_model.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

// 교수님 피드백(261130)으로 더한 화면: 요금제(정가 앵커링 · 무료 체험 · 할인 코드), 가입 환영 팝업,
// 설문 기반 맞춤 추천, 학습 기록, 제휴 혜택, 학원 추천.

GoRouter? _router;
late SessionViewModel _session;

Map<String, dynamic> _academy(String name, {String subject = '수학', List<Map<String, dynamic>> courses = const []}) => {
  'name': name,
  'size': '소형',
  'subjects': [subject],
  'levels': ['초3-4'],
  'dong': '평촌동',
  'area': '평촌 학원가',
  'addr': '',
  'phone': '',
  'tags': <String>[],
  'courses': courses,
};

Map<String, dynamic> _course(String name) => {'name': name, 'level': '초등', 'subject': '수학', 'cap': 12, 'minutes': 1200, 'monthly': 200000};

/// 실제 라우터로 앱 전체를 띄운다. [role] 계정으로 로그인한 상태이고, 학부모의 자녀는 초3 · 관심 과목은 수학.
/// [signedUp] 이면 방금 가입을 마친 상태(환영 팝업이 뜬다). [width] · [textScale] 로 작은 휴대폰 · 큰 글씨를 흉내 낸다.
Future<DemoStore> _app(
  WidgetTester t,
  UserRole role, {
  Map<String, Map<String, dynamic>> academies = const {},
  List<String> interests = const ['수학'],
  String kidGrade = '초3',
  LearningRequestService interpreter = const LearningRequestService(),
  bool signedUp = false,
  double width = 390,
  double textScale = 1,
}) async {
  t.view.physicalSize = Size(width * 3, 844 * 3);
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  final db = FakeFirebaseFirestore();
  for (final e in {'H001': _academy('가온수학'), ...academies}.entries) {
    await db.collection('academies').doc(e.key).set(e.value);
  }
  await db.collection('users').doc('u1').set({
    'role': role.name,
    'loginId': 'tester01',
    'name': role == UserRole.staff ? '김원장' : '평촌 초3맘',
    'area': role == UserRole.parent ? '평촌 학원가' : '',
    'plus': false,
    if (role == UserRole.parent) ...{
      'kids': [
        {'order': '첫째', 'grade': kidGrade, 'birthYear': 2017, 'sex': '여'},
      ],
      'interests': interests,
    },
    if (role == UserRole.staff) ...{'academyId': 'H001', 'position': '원장', 'verified': false},
    if (role == UserRole.student) ...{'grade': '초3', 'parentUid': null, 'academyIds': <String>[]},
  });
  final auth = AuthService(
    MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(uid: 'u1', email: 'tester01@alumalum.app'),
    ),
  );
  final users = UserRepository(db);
  final repo = AcademyRepository(db);
  final session = _session = SessionViewModel(auth: auth, users: users);
  if (signedUp) session.markSignedUp();
  final store = DemoStore(replyDelay: const Duration(milliseconds: 100));
  final router = _router = buildRouter(session);
  await t.pumpWidget(
    MultiProvider(
      providers: [
        Provider.value(value: auth),
        Provider.value(value: users),
        Provider.value(value: repo),
        Provider.value(value: interpreter),
        ChangeNotifierProvider.value(value: session),
        ChangeNotifierProvider(create: (_) => AcademySearchViewModel(repo)),
        ChangeNotifierProvider.value(value: store),
      ],
      child: MaterialApp.router(
        theme: buildAppTheme(),
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
  return store;
}

/// 지금 화면의 세로 목록. 입력칸 안에도 Scrollable 이 있어서 맨 앞 것을 쓴다.
Finder get _page => find.byType(Scrollable).first;

Future<void> _open(WidgetTester t, String route) async {
  _router!.push(route);
  await t.pumpAndSettle();
}

Future<void> _tapVisible(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

/// 맞춤 추천 설문에서 [answers] 를 차례로 고르고 '추천 보기'를 누른다.
Future<void> _answer(WidgetTester t, List<String> answers) async {
  for (final a in answers) {
    await _tapVisible(t, find.text(a));
  }
  await t.tap(find.text('추천 보기'));
  await t.pumpAndSettle();
}

class _TestInterpreter extends LearningRequestService {
  int calls = 0;
  @override
  Future<LearningIntent> interpret(String request, String? selectedSubject, {Iterable<String> courseNames = const []}) async {
    calls++;
    return decodeIntent({
      'subject': '영어',
      'topics': ['말하기'],
    }, selectedSubject);
  }
}

void main() {
  testWidgets('요금제: 정가를 먼저 보이고 할인가를 제안한다. 학원은 무료 입점부터, 관계자는 할인가로 신청', (t) async {
    final store = await _app(t, UserRole.staff);
    await _open(t, '/plans');
    expect(find.text('BIZ 무료 입점'), findsOneWidget, reason: '학원 관계자에게는 BIZ 요금제를 보인다');
    expect(find.text('알음알음 PLUS'), findsNothing, reason: '학부모 요금제는 보이지 않는다');
    expect(find.text('0원'), findsOneWidget);
    expect(find.text('이용 중'), findsOneWidget);

    await t.scrollUntilVisible(find.text('월 49,500원'), 200, scrollable: _page);
    final listPrice = t.widget<Text>(find.text('정가 월 99,000원'));
    expect(listPrice.style!.decoration, TextDecoration.lineThrough, reason: '정가는 취소선');
    expect(find.text('50% 할인'), findsWidgets);
    expect(find.text('4개월 차부터 월 99,000원'), findsOneWidget);

    await _tapVisible(t, find.text('할인가로 신청하기').first);
    expect(store.bizPlan, 'biz-standard');
    expect(find.text('신청됨'), findsOneWidget);
    expect(find.text('이용 중'), findsNothing, reason: '요금제를 신청하면 무료 입점 표시는 사라진다');

    await t.scrollUntilVisible(find.textContaining('제휴 업체와 함께 쓰면'), 200, scrollable: _page);
    expect(find.textContaining('$kPartnerBundlePercent% 추가 할인'), findsOneWidget);
  });

  testWidgets('요금제: 학부모는 PLUS 1개월 무료 체험을 시작하고, 할인 코드는 틀리면 오류 · 맞으면 적용', (t) async {
    final store = await _app(t, UserRole.parent);
    await _open(t, '/plans');
    expect(find.text('월 4,900원'), findsOneWidget);
    expect(find.text('첫 1개월 무료'), findsOneWidget);
    expect(find.textContaining('BIZ'), findsNothing, reason: '학부모에게는 학원 요금제를 보이지 않는다');

    await t.enterText(find.byKey(const Key('promoCode')), 'WRONG');
    await _tapVisible(t, find.text('적용'));
    expect(find.text('올바르지 않은 코드예요. 다시 확인해 주세요'), findsOneWidget);
    expect(store.plusActive, isFalse);

    await t.enterText(find.byKey(const Key('promoCode')), 'alum-plus-a123');
    await _tapVisible(t, find.text('적용'));
    expect(find.text('PLUS 1개월 무료 체험 적용'), findsOneWidget);
    expect(store.plusActive, isTrue);
    expect(find.text('무료 체험 중 · 30일 남음'), findsOneWidget);
    expect(find.text('1개월 무료 체험 시작하기'), findsNothing);

    // 화면 끝까지 내려도 학원 요금제는 없다
    await t.drag(_page, const Offset(0, -3000));
    await t.pumpAndSettle();
    expect(find.textContaining('BIZ'), findsNothing);
    expect(find.text('할인가로 신청하기'), findsNothing);
  });

  testWidgets('가입 환영 팝업: 가입 직후 한 번, 할인 코드와 정가(취소선) → 할인가(큰 글씨)를 안내한다', (t) async {
    final store = await _app(t, UserRole.parent, signedUp: true);
    expect(find.text('가입을 환영해요'), findsOneWidget);
    expect(find.text(kPlusPromo.code), findsOneWidget);
    final listPrice = t.widget<Text>(find.text('정가 월 4,900원'));
    expect(listPrice.style!.decoration, TextDecoration.lineThrough, reason: '정가는 취소선');
    expect(find.text('100% 할인'), findsOneWidget);
    final sale = t.widget<Text>(find.text('첫 달 0원')).textSpan! as TextSpan;
    expect(sale.children!.last.style!.fontSize, greaterThanOrEqualTo(listPrice.style!.fontSize! * 2), reason: '할인가는 정가보다 훨씬 크게');
    await t.tap(find.text('무료 체험 시작하기'));
    await t.pumpAndSettle();
    expect(store.plusActive, isTrue);
    expect(find.text('가입을 환영해요'), findsNothing);

    // 탭을 옮겨 다녀도 다시 뜨지 않는다
    await t.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('MY')));
    await t.pumpAndSettle();
    expect(find.text('가입을 환영해요'), findsNothing);
    expect(_session.welcomePending, isFalse);
  });

  testWidgets('가입 환영 팝업: 학원 관계자는 BIZ 할인 코드, 학생과 로그인만 한 회원에게는 뜨지 않는다', (t) async {
    await _app(t, UserRole.staff, signedUp: true);
    expect(find.text(kBizPromo.code), findsOneWidget);
    expect(t.widget<Text>(find.text('정가 월 99,000원')).style!.decoration, TextDecoration.lineThrough);
    expect(find.text('50% 할인'), findsOneWidget);
    expect(find.text('첫 3개월 월 49,500원'), findsOneWidget);
    expect(find.text('Standard 요금제 기준'), findsOneWidget);
    await t.tap(find.text('요금제 보기'));
    await t.pumpAndSettle();
    expect(find.text('알음알음 요금제'), findsOneWidget);

    await _app(t, UserRole.student, signedUp: true);
    expect(find.text('가입을 환영해요'), findsNothing);
    await _app(t, UserRole.parent);
    expect(find.text('가입을 환영해요'), findsNothing);
  });

  testWidgets('MY에서 토론을 고르면 홈과 추천 결과에 등록 과정이 보이고 과목을 추가해 좁힐 수 있다', (t) async {
    final store = await _app(
      t,
      UserRole.parent,
      academies: {
        'DEB': _academy(
          '독서교실',
          subject: '논술',
          courses: [
            {..._course('독서 토론반'), 'subject': '논술'},
          ],
        ),
        'ENG': _academy(
          '영어교실',
          subject: '영어',
          courses: [
            {..._course('English Debate'), 'subject': '영어'},
          ],
        ),
      },
    );
    const previous = Survey(subject: '수학');
    store.saveSurvey('u1', previous);
    await _tapVisible(t, find.descendant(of: find.byType(NavigationBar), matching: find.text('MY')));
    await _tapVisible(t, find.text('관심 과목·역량'));
    await _tapVisible(t, find.widgetWithText(PillChip, '수학'));
    await _tapVisible(t, find.widgetWithText(PillChip, '토론'));
    await _tapVisible(t, find.text('관심 항목 저장'));
    expect(_session.profile!.interests, ['토론']);
    _router!.go('/home');
    await t.pumpAndSettle();
    expect(find.text('등록 과정 · 독서 토론반'), findsOneWidget);
    await _tapVisible(t, find.widgetWithText(PillChip, '토론'));
    expect(find.text('근거가 확인된 학원 2곳'), findsOneWidget);
    expect(store.surveyOf('u1'), same(previous));
    await _tapVisible(t, find.text('선택한 조건 수정'));
    await _answer(t, ['영어']);
    expect(store.surveyOf('u1')!.topics, ['토론']);
    expect(find.text('근거가 확인된 학원 1곳'), findsOneWidget);
    expect(find.textContaining("교습과정 'English Debate'", findRichText: true), findsWidgets);
  });

  testWidgets('홈에 관심 과목이 여러 개면 고른 과목에서만 토론을 찾는다', (t) async {
    await _app(
      t,
      UserRole.parent,
      interests: ['수학', '영어', '토론'],
      academies: {
        'A': _academy(
          '영어교실',
          subject: '영어',
          courses: [
            {..._course('Debate'), 'subject': '영어'},
          ],
        ),
      },
    );
    await _tapVisible(t, find.text('토론 더 보기'));
    await _tapVisible(t, find.widgetWithText(SimpleDialogOption, '수학'));
    expect(find.text('초3 · 수학 맞춤 추천'), findsOneWidget);
    expect(find.text('근거가 확인된 학원 0곳'), findsOneWidget);
  });

  testWidgets('맞춤 추천: 설문에 답하면 수준을 정하고, 조건마다 근거와 출처를 보인다', (t) async {
    final store = await _app(
      t,
      UserRole.parent,
      academies: {
        'H002': _academy('나래수학', courses: [_course('초등수학 서술형 심화')]),
        'H003': _academy('다온수학', courses: [_course('초등수학 기초')]),
      },
    );
    expect(find.text('과목별 맞춤 추천'), findsOneWidget, reason: '홈 배너');
    await t.tap(find.text('과목별 맞춤 추천'));
    await t.pumpAndSettle();
    expect(find.text('어떤 수업을 찾고 있나요?'), findsOneWidget, reason: '답한 적이 없으면 설문부터');

    await t.tap(find.text('추천 보기'));
    await t.pumpAndSettle();
    expect(find.text('찾고 싶은 수업을 한 문장으로 적어 주세요.'), findsOneWidget);
    expect(store.surveyOf('u1'), isNull);

    await _tapVisible(t, find.text('조건으로 찾기'));
    await _answer(t, ['수학', '한 학기 선행']);
    expect(store.surveyOf('u1')!.prog, '한 학기 선행');
    expect(find.text('초3 · 수학 맞춤 추천'), findsOneWidget);
    expect(find.textContaining("진도 '한 학기 선행' 답으로 정했어요", findRichText: true), findsOneWidget);
    expect(find.textContaining('모든 조건이 확인된 학원 0곳'), findsOneWidget, reason: '내신 근거가 있는 학원이 없다');

    // 답을 고치면 수준과 추천이 바뀐다
    await _tapVisible(t, find.text('선택한 조건 수정'));
    await _answer(t, ['1년 이상 선행', '서술형이 약해요', '${won(300000)} 이하']);
    expect(find.textContaining("진도 '1년 이상 선행' 답으로 정했어요", findRichText: true), findsOneWidget);
    expect(find.text('근거가 확인된 학원 1곳'), findsOneWidget);
    await t.scrollUntilVisible(find.text('나래수학'), 200, scrollable: _page);
    expect(find.text('근거 충분'), findsOneWidget);
    expect(find.textContaining("교습과정 '초등수학 서술형 심화'", findRichText: true), findsWidgets);
    expect(find.textContaining('교육청 등록', findRichText: true), findsWidgets);
    expect(find.textContaining('월 20만원부터', findRichText: true), findsWidgets, reason: '예산 조건도 학원 정보와 맞춰 본다');
    await t.scrollUntilVisible(find.text('요청한 수업을 확인할 수 없는 학원'), 200, scrollable: _page);
    await t.pumpAndSettle();
    await t.scrollUntilVisible(find.text('가온수학'), 200, scrollable: _page);

    await t.scrollUntilVisible(find.text('추천은 이렇게 만들어요'), 300, scrollable: _page);
    await t.scrollUntilVisible(find.text('2 / 3곳'), 200, scrollable: _page);
    await t.scrollUntilVisible(find.text('수준은 이렇게 정해요'), 200, scrollable: _page);
    await t.scrollUntilVisible(find.text('도움돼요'), 200, scrollable: _page);
    await _tapVisible(t, find.text('도움돼요'));
    expect(find.textContaining('의견 고마워요'), findsOneWidget);
  });

  testWidgets('처음에는 문장 입력만 열리고 조건 검색은 선택한 항목만 사용한다', (t) async {
    final interpreter = _TestInterpreter();
    final store = await _app(t, UserRole.parent, interpreter: interpreter);
    await _open(t, '/recommend');
    final field = find.byKey(const Key('learning-request'));
    expect(field, findsOneWidget);
    expect(find.text('과목'), findsNothing);
    expect(find.text('토론'), findsNothing);
    await t.enterText(field, '영어로 발표하고 싶어요');
    await _tapVisible(t, find.text('조건으로 찾기'));
    expect(field, findsNothing);
    expect(find.text('토론'), findsOneWidget);
    await _answer(t, []);
    expect(find.text('찾고 싶은 조건을 하나 이상 골라 주세요.'), findsOneWidget);
    await _tapVisible(t, find.text('토론'));
    await _tapVisible(t, find.text('문장으로 찾기'));
    expect(t.widget<EditableText>(find.descendant(of: field, matching: find.byType(EditableText))).controller.text, '영어로 발표하고 싶어요');
    await _tapVisible(t, find.text('조건으로 찾기'));
    await _answer(t, []);
    final saved = store.surveyOf('u1')!;
    expect(saved.topics, ['토론']);
    expect(saved.request, isEmpty);
    expect(saved.intent, isNull);
    expect(interpreter.calls, 0);
  });

  testWidgets('자유 입력만으로 영어 회화를 찾고 해석된 조건을 직접 바꿀 수 있다', (t) async {
    final interpreter = _TestInterpreter();
    final store = await _app(
      t,
      UserRole.parent,
      interpreter: interpreter,
      academies: {
        'E1': _academy(
          '회화교실',
          subject: '영어',
          courses: [
            {..._course('초등 스피킹반'), 'subject': '영어'},
          ],
        ),
        'E2': _academy(
          '독해교실',
          subject: '영어',
          courses: [
            {..._course('영어 독해'), 'subject': '영어'},
          ],
        ),
      },
    );
    await _open(t, '/recommend');
    await t.enterText(find.byKey(const Key('learning-request')), '영어 지문은 읽는데 말하기가 어려워요');
    await _answer(t, []);
    expect(store.surveyOf('u1')!.matchedSubject, '영어');
    expect(store.surveyOf('u1')!.topics, ['말하기']);
    expect(find.text('근거가 확인된 학원 1곳'), findsOneWidget);
    await t.scrollUntilVisible(find.text('회화교실'), 150, scrollable: _page);
    expect(find.textContaining('초등 스피킹반', findRichText: true), findsOneWidget);
    expect(find.text('독해교실'), findsNothing);
    await _tapVisible(t, find.text('해석된 조건 직접 수정'));
    expect(find.byKey(const Key('learning-request')), findsNothing);
    await _tapVisible(t, find.widgetWithText(OptionBox, '수학'));
    expect(find.widgetWithText(PillChip, '말하기'), findsNothing);
    await _tapVisible(t, find.widgetWithText(PillChip, '연산 실수'));
    await _tapVisible(t, find.widgetWithText(OptionBox, '영어'));
    expect(find.widgetWithText(PillChip, '연산 실수'), findsNothing);
    await _answer(t, ['독해']);
    expect(interpreter.calls, 1, reason: '직접 수정한 조건은 Gemini를 다시 호출하지 않는다');
    expect(store.surveyOf('u1')!.topics, ['독해']);
    expect(store.surveyOf('u1')!.worries, isNot(contains('연산 실수')));
    await t.scrollUntilVisible(find.text('독해교실'), 150, scrollable: _page);
  });

  testWidgets('고2 수학 어려워는 전체 일치가 없어도 같은 과목의 등록 수업을 보여주고 새 요청은 초기화한다', (t) async {
    Map<String, dynamic> high(String name, String subject, String course, {int fee = 180000}) => {
      ..._academy(
        name,
        subject: subject,
        courses: [
          {..._course(course), 'subject': subject, 'level': '고등', 'monthly': fee},
        ],
      ),
      'levels': ['고등'],
    };
    final store = await _app(
      t,
      UserRole.parent,
      kidGrade: '고2',
      academies: {'M2': high('봄수학학원', '수학', '고2 수학 기본'), 'M1': high('고일학원', '수학', '고1 수학 개념'), 'EXP': high('예산초과학원', '수학', '고2 수학', fee: 450000), 'ENG': high('영어교실', '영어', '고2 영어 기본')},
    );
    // 이전 버전에서 저장한 문장과 설문 조건을 함께 불러온다.
    store.saveSurvey('u1', Survey(subject: '수학', request: '수학 어려워', intent: localIntent('수학 어려워', null), prog: '한 학기 선행', worries: const ['서술형이 약해요'], style: '개별 지도', budget: 300000, matchAll: true));
    await _open(t, '/recommend');
    expect(store.surveyOf('u1')!.intent!.local, isTrue);
    expect(find.textContaining('모든 조건이 확인된 학원 0곳'), findsOneWidget);
    await t.scrollUntilVisible(find.text('함께 볼 수학 수업'), 180, scrollable: _page);
    expect(find.textContaining('서술형이 약해요 · 개별 지도 조건을 풀고'), findsOneWidget);
    await t.scrollUntilVisible(find.text('봄수학학원'), 120, scrollable: _page);
    expect(find.textContaining("교습과정 '고2 수학 기본'"), findsOneWidget);
    for (final name in ['고일학원', '예산초과학원', '영어교실']) {
      expect(find.text(name), findsNothing);
    }
    await _tapVisible(t, find.text('새로 추천받기'));
    await t.enterText(find.byKey(const Key('learning-request')), '수학 어려워');
    await _answer(t, []);
    final fresh = store.surveyOf('u1')!;
    expect(fresh.worries, isEmpty);
    expect(fresh.prog, isEmpty);
    expect(fresh.style, isNull);
    expect(fresh.budget, isNull);
    expect(fresh.intent?.preferredLevel, '기초');
    expect(find.text('고2 · 수학 맞춤 추천'), findsOneWidget);
    expect(find.text('근거가 확인된 학원 2곳'), findsOneWidget);
  });

  testWidgets('AI 연결 실패 시 검색어로 찾고 다른 과목의 회화 수업은 제외한다', (t) async {
    final store = await _app(
      t,
      UserRole.parent,
      academies: {
        'C1': _academy(
          '중국어교실',
          subject: '외국어',
          courses: [
            {..._course('중국어 회화'), 'subject': '외국어'},
          ],
        ),
      },
    );
    await _open(t, '/recommend');
    await _tapVisible(t, find.text('조건으로 찾기'));
    await _tapVisible(t, find.widgetWithText(OptionBox, '수학'));
    await _tapVisible(t, find.text('문장으로 찾기'));
    await t.enterText(find.byKey(const Key('learning-request')), '영어 지문은 읽는데 말하기가 어려워요');
    await _answer(t, []);
    expect(store.surveyOf('u1')!.subject, isNull);
    expect(store.surveyOf('u1')!.matchedSubject, '영어');
    expect(store.surveyOf('u1')!.intent!.local, isTrue);
    expect(find.textContaining('AI 연결이 어려워'), findsOneWidget);
    expect(find.text('근거가 확인된 학원 0곳'), findsOneWidget);
    expect(find.text('중국어교실'), findsNothing);
  });

  testWidgets('맞춤 추천: 이용자가 리뷰에서 수업 수준 · 수업 방식을 평가하면 추천 근거가 된다', (t) async {
    final store = await _app(t, UserRole.parent);
    await _open(t, '/academy/H001');
    await t.tap(find.textContaining('리뷰 '));
    await t.pumpAndSettle();
    await t.tap(find.text('리뷰 쓰기'));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('별 5개'));
    await t.enterText(find.byKey(const Key('review')), '개념부터 차근차근 봐 주세요.');
    await t.tap(find.widgetWithText(OptionBox, '기초'));
    await _tapVisible(t, find.widgetWithText(PillChip, '개별 지도'));
    await _tapVisible(t, find.text('올리기'));
    final review = store.reviewsOf('H001').single;
    expect(review.level, '기초');
    expect(review.subject, '수학');
    expect(review.styles, ['개별 지도']);
    expect(find.text('수업 수준 · 기초'), findsOneWidget);
    expect(find.text('개별 지도'), findsOneWidget);
    await t.tap(find.byType(BackButton));
    await t.pumpAndSettle();

    await _open(t, '/recommend');
    await _tapVisible(t, find.text('조건으로 찾기'));
    await _answer(t, ['수학', '학교 진도만', '숙제 습관', '개별 지도']);
    expect(find.textContaining("진도 '학교 진도만' · 고민 '숙제 습관' 답으로 정했어요", findRichText: true), findsOneWidget);
    expect(find.text('근거가 확인된 학원 1곳'), findsOneWidget);
    await t.scrollUntilVisible(find.text('가온수학'), 200, scrollable: _page);
    expect(find.text('근거 보통'), findsOneWidget);
    expect(find.textContaining('수준 평가 1건', findRichText: true), findsOneWidget);
    expect(find.textContaining('개별 지도 평가 1건', findRichText: true), findsOneWidget);
    expect(find.textContaining('이용자 평가', findRichText: true), findsWidgets);
  });

  testWidgets('맞춤 추천: 학부모는 3곳까지 무료, 나머지는 PLUS 무료 체험으로 연다. 답은 화면을 나갔다 와도 남는다', (t) async {
    final store = await _app(
      t,
      UserRole.parent,
      academies: {
        for (final (i, n) in ['나래', '다온', '라온', '마루', '바른'].indexed) 'H00${i + 2}': _academy('$n수학', courses: [_course('초등수학 심화')]),
      },
    );
    await _open(t, '/recommend');
    await _tapVisible(t, find.text('조건으로 찾기'));
    await _answer(t, ['1년 이상 선행']);
    expect(find.text('근거가 확인된 학원 5곳'), findsOneWidget);
    await t.scrollUntilVisible(find.text('추천 2곳 더 보기'), 300, scrollable: _page);
    expect(find.text('마루수학'), findsNothing, reason: '4번째부터는 잠긴다');

    await _tapVisible(t, find.text('1개월 무료 체험 시작하기'));
    expect(store.plusActive, isTrue);
    expect(find.text('추천 2곳 더 보기'), findsNothing);
    await t.scrollUntilVisible(find.text('마루수학'), 200, scrollable: _page);

    _router!.pop();
    await t.pumpAndSettle();
    await _open(t, '/recommend');
    expect(find.text('근거가 확인된 학원 5곳'), findsOneWidget, reason: '설문을 다시 묻지 않는다');
    expect(store.surveyOf('other'), isNull, reason: '다른 계정에는 내 답이 보이지 않는다');
  });

  testWidgets('학습 기록: 쓰고, 고정하고, 지운다. 알림장에서 들어간다', (t) async {
    final store = await _app(t, UserRole.parent);
    await t.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('알림장')));
    await t.pumpAndSettle();
    await t.scrollUntilVisible(find.text('기록 3개'), 300, scrollable: _page);
    expect(find.text('수업 교재'), findsOneWidget, reason: '알림장 아래 바로가기: 학습 기록(예시 3개) · 수업 교재');
    await t.tap(find.byTooltip('학습 기록'));
    await t.pumpAndSettle();
    expect(find.text('수학 단원평가 85점'), findsOneWidget);

    await t.tap(find.byTooltip('기록 쓰기'));
    await t.pumpAndSettle();
    await t.tap(find.text('저장'));
    await t.pump();
    expect(find.text('제목을 적어 주세요'), findsOneWidget);
    await t.tap(find.widgetWithText(OptionBox, '독서'));
    await t.enterText(find.byKey(const Key('recordTitle')), '수학 동화 읽기');
    await t.enterText(find.byKey(const Key('recordBody')), '분수 이야기');
    await t.tap(find.text('저장'));
    await t.pumpAndSettle();
    final mine = store.recordsOf('u1').firstWhere((r) => r.title == '수학 동화 읽기');
    expect(mine.kind, '독서');
    expect(mine.ownerUid, 'u1');
    expect(find.text('수학 동화 읽기'), findsOneWidget);

    await t.tap(find.widgetWithText(PillChip, '시험'));
    await t.pumpAndSettle();
    expect(find.text('수학 동화 읽기'), findsNothing, reason: '종류로 걸러진다');
    await t.tap(find.widgetWithText(PillChip, '전체'));
    await t.pumpAndSettle();

    store.togglePin(mine);
    expect(store.recordsOf('u1').first, mine, reason: '고정한 기록이 맨 위');
    expect(store.recordsOf('other').contains(mine), isFalse, reason: '다른 계정에는 내 기록이 보이지 않는다');

    await t.tap(find.text('수학 동화 읽기'));
    await t.pumpAndSettle();
    await t.tap(find.text('지우기'));
    await t.pumpAndSettle();
    expect(find.text('수학 동화 읽기'), findsNothing);
  });

  testWidgets('제휴 혜택: 회원 5%, PLUS 회원 10%. 할인 코드를 받는다', (t) async {
    final store = await _app(t, UserRole.parent);
    await _open(t, '/partners');
    expect(find.text('회원 할인 5%'), findsOneWidget);
    expect(find.text('14,250원'), findsOneWidget, reason: '15,000원 교재의 5% 할인');
    await t.scrollUntilVisible(find.text('5% 할인 코드 받기').first, 200, scrollable: _page);
    await _tapVisible(t, find.text('5% 할인 코드 받기').first);
    expect(store.coupons, {'book'});
    expect(find.text('ALUM-BOOK-5'), findsOneWidget);

    store.startPlusTrial();
    await t.pumpAndSettle();
    expect(find.text('ALUM-BOOK-10'), findsOneWidget, reason: 'PLUS 는 10%');
    await t.scrollUntilVisible(find.text('회원 할인 10%'), -200, scrollable: _page);
    expect(find.text('13,500원'), findsOneWidget);
  });

  testWidgets('학원 추천: 이름 · 동네가 없거나 이미 목록에 있으면 오류, 보내면 내가 추천한 학원에 보인다', (t) async {
    final store = await _app(t, UserRole.parent);
    await t.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('MY')));
    await t.pumpAndSettle();
    await t.tap(find.text('학원 추천하고 혜택 받기'));
    await t.pumpAndSettle();
    expect(find.textContaining('추천한 학원이 등록되면'), findsOneWidget);

    await t.tap(find.text('추천 보내기'));
    await t.pump();
    expect(find.text('학원 이름을 적어 주세요'), findsOneWidget);
    expect(find.text('동네를 골라 주세요'), findsOneWidget);

    await t.enterText(find.byKey(const Key('suggestName')), '가온수학');
    await t.tap(find.widgetWithText(OptionBox, '호계동'));
    await t.tap(find.text('추천 보내기'));
    await t.pump();
    expect(find.textContaining('이미 목록에 있는 학원'), findsOneWidget);

    await t.enterText(find.byKey(const Key('suggestName')), '새봄수학교습소');
    await t.tap(find.widgetWithText(PillChip, '수학'));
    await t.tap(find.text('추천 보내기'));
    await t.pumpAndSettle();
    final s = store.suggestionsOf('u1').single;
    expect((s.name, s.dong, s.status), ('새봄수학교습소', '호계동', '검토 중'));
    expect(s.subjects, ['수학']);
    expect(find.textContaining('내가 추천한 학원', findRichText: true), findsOneWidget);
    expect(find.text('새봄수학교습소'), findsOneWidget);
    expect(find.text('검토 중'), findsOneWidget);
    expect(store.suggestionsOf('other'), isEmpty);
  });

  testWidgets('전문가 답변: PLUS 무료 체험을 시작하면 가리지 않고 보인다', (t) async {
    final store = await _app(t, UserRole.parent);
    await _open(t, '/post/p3');
    expect(find.text('PLUS 회원에게 공개돼요 · 요금제 보기'), findsOneWidget);
    store.startPlusTrial();
    await t.pumpAndSettle();
    expect(find.text('PLUS 회원에게 공개돼요 · 요금제 보기'), findsNothing);
    expect(find.text('PLUS 무료 체험으로 보고 있어요'), findsOneWidget);
  });

  // 작은 휴대폰 · 큰 글씨에서 새 화면의 글자가 넘치지 않는지 본다(넘치면 테스트가 오류로 끝난다).
  for (final (width, scale) in [(320.0, 1.3), (360.0, 1.6)]) {
    testWidgets('새 화면 순회 (${width.toInt()}dp · 글자 $scale배): 팝업 · 추천 · 요금제 · 기록 · 제휴 · 학원 추천', (t) async {
      const long = '교습과정 이름이 아주 긴 초등수학 사고력 심화 정규반(주3회)';
      final store = await _app(
        t,
        UserRole.parent,
        signedUp: true,
        width: width,
        textScale: scale,
        academies: {
          for (final (i, n) in ['씨엠에스학원(신세기타운·초등수학 중심)', '에듀플렉스에듀코치개별지도비산학원', '다온', '라온', '마루'].indexed)
            'H00${i + 2}': {
              ..._academy('$n수학', courses: [_course(long), _course('초등수학 심화B')]),
              'tags': ['초등 사고력·경시 중심', '소수 정예'],
              'subjects': ['수학', '과학', '논술'],
            },
        },
      );
      expect(find.text('가입을 환영해요'), findsOneWidget);
      expect(t.takeException(), isNull, reason: '환영 팝업');
      await t.tap(find.text('나중에'));
      await t.pumpAndSettle();

      Future<void> sweep(String route, {List<String> taps = const []}) async {
        await _open(t, route);
        for (final label in taps) {
          await _tapVisible(t, find.text(label).first);
        }
        // 화면 끝까지 내려 보며 모든 줄을 그린다
        for (var i = 0; i < 12; i++) {
          await t.drag(_page, const Offset(0, -500));
          await t.pumpAndSettle();
          expect(t.takeException(), isNull, reason: '$route ${taps.join(' › ')}');
        }
        _router!.pop();
        await t.pumpAndSettle();
      }

      await sweep('/recommend');
      await sweep('/plans');
      await sweep('/records');
      await sweep('/partners');
      await sweep('/suggest');

      store
        ..startPlusTrial()
        ..claimCoupon(DemoStore.partners.first)
        ..suggestAcademy(name: '이름이 꽤 긴 새봄창의사고력수학교습소', dong: '호계동', subjects: ['수학', '과학', '논술'], memo: '', ownerUid: 'u1')
        ..addRecord(kind: '시험', title: '제목이 길어서 두 줄로 넘어가는 학습 기록 제목입니다', body: '내용', ownerUid: 'u1')
        // 조건을 모두 고른 설문: 결과 카드에 조건 줄이 가장 많이 나온다
        ..saveSurvey('u1', const Survey(prog: '1년 이상 선행', subject: '수학', worries: ['서술형이 약해요', '숙제 습관', '학원 적응'], style: '사고력·창의', smallClass: true, shuttle: true, budget: 200000));
      await sweep('/recommend');
      await sweep('/recommend', taps: ['선택한 조건 수정']);
      await sweep('/plans');
      await sweep('/partners');
      await sweep('/suggest');
      await sweep('/records');

      await _open(t, '/records');
      await t.tap(find.byTooltip('기록 쓰기'));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull, reason: '기록 쓰기 시트');
      await t.tapAt(const Offset(10, 10));
      await t.pumpAndSettle();
      _router!.pop();
      await t.pumpAndSettle();

      await _open(t, '/academy/H001');
      await t.tap(find.textContaining('리뷰 '));
      await t.pumpAndSettle();
      await _tapVisible(t, find.text('리뷰 쓰기'));
      expect(find.widgetWithText(OptionBox, '심화'), findsOneWidget);
      expect(t.takeException(), isNull, reason: '리뷰 쓰기 시트(수업 수준)');

      // 학원 관계자: BIZ 환영 팝업(큰 할인가)과 BIZ 요금제
      await _app(t, UserRole.staff, signedUp: true, width: width, textScale: scale);
      expect(find.text('가입을 환영해요'), findsOneWidget);
      expect(t.takeException(), isNull, reason: 'BIZ 환영 팝업');
      await t.tap(find.text('나중에'));
      await t.pumpAndSettle();
      await sweep('/plans');
    });
  }

  testWidgets('학원 관계자: 내 학원에 요금제 안내가 보이고, 학습 기록 · 학원 추천 메뉴는 없다', (t) async {
    await _app(t, UserRole.staff);
    await t.scrollUntilVisible(find.text('무료 입점 이용 중'), 200, scrollable: _page);
    expect(find.textContaining('난이도별 추천의 근거로 쓰여요'), findsOneWidget);
    await t.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('MY')));
    await t.pumpAndSettle();
    expect(find.text('제휴 혜택'), findsOneWidget);
    expect(find.text('학습 기록'), findsNothing);
    expect(find.text('학원 추천하고 혜택 받기'), findsNothing);
  });
}
