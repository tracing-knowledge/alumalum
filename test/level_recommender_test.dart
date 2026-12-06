import 'package:alumalum/domain/models/academy.dart';
import 'package:alumalum/data/services/learning_request_service.dart';
import 'package:alumalum/domain/models/demo.dart';
import 'package:alumalum/domain/models/learning_request.dart';
import 'package:alumalum/domain/models/user_profile.dart';
import 'package:alumalum/ui/features/demo/demo_store.dart';
import 'package:alumalum/ui/features/my/plan_data.dart';
import 'package:alumalum/ui/features/recommend/view_models/level_recommender.dart';
import 'package:flutter_test/flutter_test.dart';

Academy _academy(String id, Map<String, dynamic> d) => Academy.fromJson(id, {
  'name': id,
  'area': '평촌 학원가',
  'dong': '평촌동',
  'subjects': ['수학'],
  'levels': ['초3-4'],
  'tags': <String>[],
  'addr': '',
  ...d,
});

Map<String, dynamic> _course(String name, {String level = '초등', String subject = '수학', int cap = 12}) => {
  'name': name,
  'level': level,
  'subject': subject,
  'cap': cap,
  'minutes': 1200,
  'monthly': 200000,
};

AcademyClass _class(String grade, String name, {String subject = '수학'}) => AcademyClass(id: 'c', grade: grade, name: name, subject: subject, perWeek: 2, minutes: 90, fee: 200000, cap: 8);

Review _review(String? level, {List<String> styles = const [], String? subject = '수학'}) =>
    Review(subject: subject, stars: 5, text: '좋아요', nick: '평촌맘', at: DateTime(2026, 11, 30), level: level, styles: styles);

/// 학원 한 곳의 조건별 결과(수준 제외)를 '조건 이름 → (결과, 글)' 로 본다.
Map<String, (CheckState, String)> _checks(LevelResult r, String id) {
  final pick = [...r.backed, ...r.unknown].firstWhere((p) => p.academy.id == id);
  return {for (final c in pick.checks.where((c) => c.label != '수준')) c.label: (c.state, c.text)};
}

LevelResult _run(
  List<Academy> all,
  StudyLevel level, {
  String grade = '초3',
  String? subject = '수학',
  Map<String, List<AcademyClass>> classes = const {},
  Map<String, List<Review>> reviews = const {},
}) => recommendByLevel(all: all, area: '평촌 학원가', grade: grade, subject: subject, level: level, classes: classes, reviews: reviews);

List<String> _ids(List<LevelPick> picks) => [for (final p in picks) p.academy.id];

void main() {
  group('난이도별 추천', () {
    test('교육청 교습과정 이름으로 수준을 찾고, 근거가 없는 학원은 추천에 넣지 않는다', () {
      final all = [
        _academy('심화', {
          'courses': [_course('초등수학 심화')],
        }),
        _academy('기초', {
          'courses': [_course('초등수학 기초')],
        }),
        _academy('모름', {
          'courses': [_course('초등수학')],
        }),
      ];
      final adv = _run(all, StudyLevel.advanced);
      expect(_ids(adv.backed), ['심화']);
      expect(adv.backed.single.confidence, Confidence.high);
      expect(adv.backed.single.reasons.first.source, EvidenceSource.office);
      expect(adv.backed.single.reasons.first.text, contains('초등수학 심화'));
      expect(_ids(adv.unknown), containsAll(['기초', '모름']), reason: '학년 · 과목은 맞지만 심화 근거가 없는 학원은 따로 묶는다');

      expect(_ids(_run(all, StudyLevel.basic).backed), ['기초']);
    });

    test("미술 과목 이름 '기초디자인'과 학원 이름의 '종합'은 수준으로 보지 않는다", () {
      final all = [
        _academy('미술', {
          'subjects': ['미술'],
          'courses': [_course('기초디자인 주3회반', subject: '미술')],
        }),
        _academy('한빛종합학원', {
          'courses': [_course('초등수학')],
        }),
      ];
      expect(_run(all, StudyLevel.basic, subject: '미술').backed, isEmpty);
      expect(_run(all, StudyLevel.school).backed, isEmpty);
      expect(hasLevelInfo(all[0]), isFalse);
      expect(hasLevelInfo(all[1]), isFalse);
    });

    test('학원이 직접 등록한 반이 있으면 근거가 확실해지고 앞에 온다', () {
      final all = [
        _academy('교육청만', {
          'courses': [_course('초등수학 기초')],
        }),
        _academy('반등록', {
          'courses': [_course('초등수학 기초')],
        }),
        _academy('정보없음', const {}),
      ];
      final r = _run(
        all,
        StudyLevel.basic,
        classes: {
          '반등록': [_class('초3', '기초반')],
          '정보없음': [_class('초3', '개념반')],
        },
      );
      // 학원이 직접 등록한 반(가장 새로운 정보)을 교육청 등록 과정 한 건보다 무겁게 본다.
      expect(_ids(r.backed), ['반등록', '정보없음', '교육청만']);
      expect(r.backed.first.reasons.first.source, EvidenceSource.academy);
      expect(r.backed.first.reasons.first.text, "반 '초3 기초반'");
      expect(r.backed[1].confidence, Confidence.high, reason: '교육청 정보가 없어도 학원이 반을 등록하면 추천에 오른다');
    });

    test('다른 학교급 · 다른 과목 반은 근거로 쓰지 않는다', () {
      final all = [_academy('A', const {})];
      expect(
        _run(
          all,
          StudyLevel.advanced,
          classes: {
            'A': [_class('중2', '심화반'), _class('초3', '심화반', subject: '영어')],
          },
        ).backed,
        isEmpty,
      );
    });

    test('이용자 수준 평가: 1건이면 보통, 2건부터 충분', () {
      final all = [_academy('A', const {}), _academy('B', const {})];
      final one = _run(
        all,
        StudyLevel.advanced,
        reviews: {
          'A': [_review('심화')],
          'B': [_review('기초')],
        },
      );
      expect(_ids(one.backed), ['A']);
      expect(one.backed.single.confidence, Confidence.mid);
      expect(one.backed.single.reasons.first.source, EvidenceSource.users);
      expect(one.backed.single.reasons.first.text, '수준 평가 1건');

      final two = _run(
        all,
        StudyLevel.advanced,
        reviews: {
          'A': [_review('심화'), _review('심화')],
        },
      );
      expect(two.backed.single.confidence, Confidence.high);
    });

    test('학년 · 과목이 맞지 않는 학원과 재수 과정은 뺀다', () {
      final all = [
        _academy('고등전문', {
          'levels': ['고등'],
          'courses': [_course('고등수학 심화', level: '고등')],
        }),
        _academy('영어', {
          'subjects': ['영어'],
          'courses': [_course('초등영어 심화', subject: '영어')],
        }),
        _academy('재수', {
          'levels': ['고등'],
          'adult': true,
          'courses': [_course('재수 정규반', level: '재수·성인')],
        }),
      ];
      final child = _run(all, StudyLevel.advanced);
      expect(child.backed, isEmpty);
      expect(child.unknown, isEmpty);

      expect(_run(all, StudyLevel.school, grade: '고2').backed, isEmpty, reason: '재학생에게 재수 과정을 권하지 않는다');
      expect(_ids(_run(all, StudyLevel.school, grade: '성인').backed), ['재수']);
    });

    test('특징과 이름이 다른 과목 이야기면 근거로 쓰지 않는다', () {
      final all = [
        _academy('영수학원', {
          'subjects': ['영어', '수학'],
          'tags': ['월 KTC 전국수학경시 응시'],
        }),
        _academy('한빛심화수학', {
          'subjects': ['영어', '수학'],
        }),
        _academy('두루', {
          'subjects': ['영어', '수학'],
          'tags': ['초등 사고력·경시 중심'],
        }),
      ];
      expect(_ids(_run(all, StudyLevel.advanced, subject: '영어').backed), isEmpty, reason: '수학 경시 · 심화수학은 영어 근거가 아니다');
      expect(_ids(_run(all, StudyLevel.advanced, subject: '수학').backed), unorderedEquals(['영수학원', '한빛심화수학']));
      expect(_ids(_run(all, StudyLevel.advanced, subject: null).backed), hasLength(3), reason: '과목을 고르지 않으면 가리지 않는다');
    });

    test("미구분 과정은 이름에 과목이 확인될 때만 근거로 쓴다", () {
      final all = [
        _academy('A', {
          'courses': [_course('특목반', subject: '기타/미구분')],
        }),
      ];
      expect(_run(all, StudyLevel.advanced).backed, isEmpty);
      expect(_ids(_run(all, StudyLevel.advanced, subject: null).backed), ['A']);
    });

    test('같은 근거면 우리 동네 학원이 먼저', () {
      final all = [
        _academy('가', {
          'area': '호계',
          'dong': '호계동',
          'courses': [_course('초등수학 심화')],
        }),
        _academy('나', {
          'courses': [_course('초등수학 심화')],
        }),
      ];
      final r = _run(all, StudyLevel.advanced);
      expect(_ids(r.backed), ['나', '가']);
      expect(r.backed.first.reasons.map((e) => e.text), contains('우리 동네 평촌동'));
    });

    test('근거가 없을 때의 추정은 추천에 넣지 않고 출처를 추정으로 적는다', () {
      final all = [
        _academy('소수', {
          'courses': [_course('초등수학', cap: 4)],
        }),
      ];
      final r = _run(all, StudyLevel.basic);
      expect(r.backed, isEmpty);
      expect(r.unknown.single.confidence, Confidence.low);
      expect(r.unknown.single.reasons.last.source, EvidenceSource.guess);
      expect(r.unknown.single.reasons.last.text, '정원 4명 소수반');
    });
  });

  group('설문 → 수준', () {
    Survey survey(String prog, [List<String> worries = const [], String? level]) => Survey(prog: prog, worries: worries, level: level);

    test('진도와 고민으로 수준을 정하고, 정한 까닭을 한 문장으로 돌려준다', () {
      expect(levelFromSurvey(survey('1년 이상 선행')), (level: StudyLevel.advanced, why: "진도 '1년 이상 선행' 답으로 정했어요"));
      expect(levelFromSurvey(survey('한 학기 선행', ['심화 도전'])), (level: StudyLevel.advanced, why: "고민 '심화 도전' 답으로 정했어요"));
      expect(levelFromSurvey(survey('학교 진도만', ['서술형이 약해요', '숙제 습관'])), (level: StudyLevel.basic, why: "진도 '학교 진도만' · 고민 '숙제 습관' 답으로 정했어요"));
      expect(levelFromSurvey(survey('학교 진도만')).level, StudyLevel.school, reason: '고민이 없으면 기초로 보지 않는다');
      expect(levelFromSurvey(survey('학교 진도만', ['서술형이 약해요'])).level, StudyLevel.school);
      expect(levelFromSurvey(survey('한 학기 선행', ['연산 실수'])), (level: StudyLevel.school, why: "진도 '한 학기 선행' 답으로 정했어요"));
    });

    test('수준을 직접 고르면 그 수준을 쓴다', () {
      expect(levelFromSurvey(survey('1년 이상 선행', ['심화 도전'], '기초')), (level: StudyLevel.basic, why: '직접 고른 수준이에요'));
    });

    test('규칙에 쓰는 글자는 설문 선택지에 있는 글자다', () {
      expect(DemoStore.progs, containsAll([kAdvancedProg, kSchoolOnlyProg]));
      expect(DemoStore.worries, containsAll([kAdvancedWorry, ...kBasicWorries]));
      expect(kStyleWords.keys, DemoStore.styles);
      // 화면에 보이는 규칙 설명에도 같은 글자가 들어 있다
      final shown = levelRulesFor('수학').map((r) => r.$1).join();
      for (final word in [kAdvancedProg, kAdvancedWorry, kSchoolOnlyProg, ...kBasicWorries]) {
        expect(shown, contains(word));
      }
      expect(levelRulesFor('수학').map((r) => r.$2), [StudyLevel.advanced, StudyLevel.basic, StudyLevel.school]);
    });
  });

  group('설문 조건 맞춰 보기', () {
    final all = [
      _academy('작은반', {
        'shuttle': true,
        'fee': {'min': 180000, 'max': 300000},
        'courses': [_course('초등수학 심화', cap: 6)..['monthly'] = 180000],
      }),
      _academy('큰반', {
        'fee': {'min': 350000, 'max': 400000},
        'courses': [_course('초등수학 심화', cap: 15)..['monthly'] = 350000],
      }),
      _academy('모름', {
        'courses': [
          {'name': '초등수학 심화', 'level': '초등', 'subject': '수학'},
        ],
      }),
    ];

    test('답하지 않은 조건은 보지 않는다', () {
      final r = _run(all, StudyLevel.advanced);
      for (final p in r.backed) {
        expect(p.checks.map((c) => c.label).toSet(), {'수준'}, reason: p.academy.id);
        expect(p.checks.first.state, CheckState.ok);
      }
    });

    test('반 크기 · 예산 · 셔틀: 맞음 · 안 맞음 · 정보 없음을 가르고, 정보가 없으면 안 맞는 것으로 보지 않는다', () {
      final r = recommendByLevel(all: all, area: '평촌 학원가', grade: '초3', subject: '수학', level: StudyLevel.advanced, smallClass: true, budget: 200000, shuttle: true);
      expect(_checks(r, '작은반'), {'반 크기': (CheckState.ok, '정원 6명 반'), '예산': (CheckState.ok, '월 18만원부터'), '셔틀': (CheckState.ok, '운행')});
      expect(_checks(r, '큰반'), {'반 크기': (CheckState.miss, '가장 작은 반이 정원 15명'), '예산': (CheckState.miss, '월 35만원부터'), '셔틀': (CheckState.unknown, '운행 여부 미정')});
      expect(_checks(r, '모름'), {'반 크기': (CheckState.unknown, '정원 정보 없음'), '예산': (CheckState.unknown, '교습비 정보 없음'), '셔틀': (CheckState.unknown, '운행 여부 미정')});
      expect(_ids(r.backed), ['작은반', '모름', '큰반'], reason: '맞는 조건이 많은 학원이 먼저, 안 맞는 학원이 정보 없는 학원보다 뒤');
    });

    test('학원이 등록한 반의 정원 · 수강료가 있으면 그 값으로 본다', () {
      final r = recommendByLevel(
        all: all,
        area: '평촌 학원가',
        grade: '초3',
        subject: '수학',
        level: StudyLevel.advanced,
        smallClass: true,
        budget: 200000,
        classes: {
          '큰반': [_class('초3', '심화반')],
        },
      );
      final pick = r.backed.firstWhere((p) => p.academy.id == '큰반');
      final byLabel = {for (final c in pick.checks) c.label: c};
      expect((byLabel['반 크기']!.state, byLabel['반 크기']!.text, byLabel['반 크기']!.source), (CheckState.ok, '정원 8명 반', EvidenceSource.academy));
      expect((byLabel['예산']!.state, byLabel['예산']!.text, byLabel['예산']!.source), (CheckState.ok, '월 20만원부터', EvidenceSource.academy));
    });

    test('수업 방식: 이용자 평가가 먼저, 없으면 과정명 · 이름의 낱말, 그것도 없으면 정보 없음', () {
      final styled = [
        _academy('평가', {
          'courses': [_course('초등수학 심화')],
        }),
        _academy('과정명', {
          'courses': [_course('초등 사고력수학 심화')],
        }),
        _academy('없음', {
          'courses': [_course('초등수학 심화')],
        }),
      ];
      final r = recommendByLevel(
        all: styled,
        area: '평촌 학원가',
        grade: '초3',
        subject: '수학',
        level: StudyLevel.advanced,
        style: '사고력·창의',
        reviews: {
          '평가': [
            _review(null, styles: ['사고력·창의']),
            _review(null, styles: ['토론·발표']),
          ],
        },
      );
      expect(_checks(r, '평가')['수업 방식'], (CheckState.ok, '사고력·창의 평가 1건'));
      expect(_checks(r, '과정명')['수업 방식'], (CheckState.ok, "교습과정 '초등 사고력수학 심화'"));
      expect(_checks(r, '없음')['수업 방식'], (CheckState.unknown, '수업 방식 정보 없음'));
      expect(_ids(r.backed).last, '없음');
    });
  });

  group('문장 추천과 과목 근거', () {
    test('학년이 지정된 과정은 학년 범위를 지키고 수학이 어렵다는 요청은 기본 과정을 우선한다', () {
      final intent = localIntent('수학이 너무 어려워요', null);
      expect(intent.preferredLevel, '기초');
      expect(intent.level, isNull);
      expect(localIntent('영어로 말하기가 어려워요', null).preferredLevel, isNull);
      final ai = decodeIntent({'subject': '수학', 'topics': [], 'level': null, 'preferredLevel': '기초'}, null, request: '수학 어려워');
      expect(ai.preferredLevel, intent.preferredLevel);
      expect(namesGrade('수학 고1~고3', '고2'), isTrue);
      expect(namesGrade('수학 고2,3', '고3'), isTrue);
      expect(namesGrade('수학 고1,3', '고2'), isFalse);
      expect(namesGrade('수학중(2,3)', '고2'), isFalse);
      expect(namesGrade('고등수학1학년', '고2'), isFalse);
      expect(namesGrade('고등수학Ⅰ', '고2'), isNull);
      expect(namesGrade('고등 1:1 개별지도', '고2'), isNull);
      final all = [
        _academy('A', {
          'levels': ['고등'],
          'courses': [_course('고2 수학', level: '고등')],
        }),
        _academy('B', {
          'levels': ['고등'],
          'courses': [_course('고1 수학 기초', level: '고등'), _course('고등수학', level: '고등'), _course('고2 수학 기본', level: '고등')],
        }),
      ];
      final result = recommendByLevel(all: all, area: '', grade: '고2', subject: '수학', level: null, preferredLevel: StudyLevel.basic);
      expect(_ids(result.backed), ['B', 'A']);
      expect(result.backed.first.checks.single.text, contains('고2 수학 기본'));
    });

    test('토론은 교과를 넘나들고 과목을 명시한 요청은 해당 교과에 한정된다', () {
      final goal = localIntent('자기 의견을 친구들과 주고받고 싶어요', null);
      expect(goal.subject, isNull);
      expect(goal.topics, ['토론']);
      final english = localIntent('영어로 토론을 배우고 싶어요', null);
      expect(english.subject, '영어');
      expect(english.topics, ['토론']);
      expect(localIntent('영어 대신 토론을 배우고 싶어요', null).subject, isNull);
      expect(localIntent('로봇을 배우고 싶어요', null).courseTerms, contains('로봇'));
      final ai = decodeIntent(
        {
          'subject': '논술',
          'topics': ['토론'],
          'style': '토론·발표',
        },
        null,
        request: '토론을 배우고 싶어요',
      );
      expect(ai.subject, isNull);
      expect(ai.topics, ['토론']);
      expect(ai.style, isNull);
      expect(matchesSkill('BRAIN 사고력', 'AI 활용'), isFalse);
      expect(matchesSkill('생성형 AI 실습', 'AI 활용'), isTrue);
      expect(matchesSkill('인공지능 기초', 'AI 활용'), isTrue);
      expect(matchesSkill('코딩 기초', 'AI 활용'), isFalse);
    });

    test('여러 역량을 고르면 같은 학년·과목의 한 수업에 모두 있어야 한다', () {
      final all = [
        _academy('A', {
          'subjects': ['영어'],
          'courses': [_course('디베이트와 스피치', subject: '영어')],
        }),
        _academy('B', {
          'subjects': ['논술', '영어'],
          'courses': [_course('디베이트와 스피치', subject: '논술'), _course('영문법', subject: '영어')],
        }),
        _academy('C', {
          'subjects': ['영어'],
          'courses': [_course('스피치반', subject: '영어'), _course('토론반', subject: '영어')],
        }),
        _academy('D', {
          'subjects': ['영어'],
          'courses': [_course('토론과 발표', level: '중등', subject: '영어')],
        }),
        _academy('E', {
          'subjects': ['영어'],
        }),
      ];
      final r = recommendByLevel(
        all: all,
        area: '',
        grade: '초3',
        subject: '영어',
        topics: ['토론', '발표·스피치'],
        level: null,
        requireAllChecks: true,
        classes: {
          'E': [_class('초3', '토론과 발표', subject: '영어')],
        },
      );
      expect(_ids(r.backed), unorderedEquals(['A', 'E']));
    });

    test('논술에 국영수과 종합반, 다른 과목 리뷰와 학원 전체 최저가가 섞이지 않는다', () {
      final academy = _academy('H021', {
        'subjects': ['국어', '영어', '수학', '과학', '논술'],
        'levels': ['중등'],
        'fee': {'min': 100000},
        'tags': ['수학 토론반'],
        'courses': [_course('중등종합심화반(국,영,수,과)', subject: '종합', level: '중등')],
      });
      LevelResult run(String subject) => recommendByLevel(
        all: [academy],
        area: '',
        subject: subject,
        grade: '중1',
        level: StudyLevel.advanced,
        budget: 200000,
        style: '토론·발표',
        smallClass: true,
        reviews: {
          'H021': [
            _review('심화', subject: '수학'),
            _review('심화', subject: null, styles: ['토론·발표']),
          ],
        },
      );
      expect(run('논술').backed, isEmpty);
      final checks = run('논술').unknown.single.checks;
      expect(checks.every((c) => c.state == CheckState.unknown), isTrue);
      expect(run('과학').backed.single.confidence, Confidence.high);
    });

    test('문장의 구체적인 과정명과 예산·정원이 같은 과정에서 확인돼야 한다', () {
      final intent = decodeIntent(
        {
          'subject': '코딩',
          'topics': [],
          'courseTerms': ['파이썬', '자바'],
        },
        null,
        request: '코딩 파이썬을 배우고 싶어요',
      );
      expect(intent.courseTerms, ['파이썬']);
      final academy = _academy('코딩학원', {
        'subjects': ['코딩'],
        'courses': [
          _course('파이썬 A', subject: '코딩', cap: 5)..['monthly'] = 400000,
          _course('파이썬 B', subject: '코딩', cap: 15)..['monthly'] = 200000,
          _course('자바', subject: '코딩', cap: 4)..['monthly'] = 200000,
        ],
      });
      final r = recommendByLevel(
        all: [academy],
        area: '',
        grade: '초3',
        subject: intent.subject,
        level: null,
        courseTerms: intent.courseTerms,
        budget: 300000,
        smallClass: true,
        requireAllChecks: true,
      );
      expect(r.backed, isEmpty);
    });

    test('문장에서 원하는 활동만 찾고 같은 과목의 등록 과정에서 근거를 가져온다', () {
      final r = localIntent('영어 지문은 읽는데 입이 안 떨어져요', null);
      expect(r.subject, '영어');
      expect(r.topics, ['말하기']);
      expect(r.level, isNull);
      expect(localIntent('영어 독해 말고 회화를 배우고 싶어요', null).topics, ['말하기']);
      expect(localIntent('파이썬을 배우고 싶어요', null).subject, '코딩');
      final ai = decodeIntent({
        'subject': '영어',
        'topics': ['말하기', '연산 실수', '허구', '말하기'],
        'budget': -1,
        'style': '허구',
      }, null);
      expect(ai.topics, ['말하기']);
      expect(ai.budget, isNull);
      expect(ai.style, isNull);
      final all = [
        _academy('A', {
          'subjects': ['영어'],
          'courses': [_course('초등 영어회화', subject: '영어')],
        }),
        _academy('B', {
          'subjects': ['영어'],
          'courses': [_course('독해 심화반', subject: '영어')],
        }),
        _academy('C', {
          'subjects': ['영어', '외국어'],
          'courses': [_course('중국어회화', subject: '외국어')],
        }),
      ];
      final result = recommendByLevel(all: all, area: '', grade: '초3', subject: r.subject, topics: r.topics, level: null);
      expect(_ids(result.backed), ['A']);
      expect(result.backed.single.checks.single.text, contains('초등 영어회화'));
      expect(result.backed.single.checks.single.label, '말하기');
    });
  });

  group('요금제 값', () {
    test('정가 99,000원 · 할인가 49,500원 · 할인율 50%', () {
      final standard = kBizPlans.firstWhere((p) => p.id == 'biz-standard');
      expect(standard.price.list, 99000);
      expect(standard.price.sale, 49500);
      expect(standard.price.percentOff, kLaunchPercent);
      expect(kBizPlans.first.price.free, isTrue, reason: '기본 입점은 무료');
      for (final p in kBizPlans.where((p) => p.price.sale != null)) {
        expect(p.price.percentOff, kLaunchPercent, reason: p.name);
      }
      expect(kPlusPlan.price.list, 4900);
      expect(wonComma(99000), '99,000원');
      expect(wonComma(4900), '4,900원');
    });

    test('할인 코드: 대소문자 · 빈칸을 가리지 않고, 없는 코드는 null', () {
      expect(promoOf(' alum-plus-a123 '), kPlusPromo);
      expect(promoOf('ALUM-BIZ-50'), kBizPromo);
      expect(promoOf('ALUM'), isNull);
      expect(promoOf(''), isNull);
    });

    test('할인 코드 안내 글: 정가 → 할인가', () {
      expect(kPlusPromo.rate, '첫 달 100% 할인');
      expect(kPlusPromo.saleText, '0원');
      expect(kPlusPromo.detail, '월 4,900원 → 첫 달 0원');
      expect(kBizPromo.rate, '첫 3개월 50% 할인');
      expect(kBizPromo.saleText, '월 49,500원');
      expect(kBizPromo.detail, 'Standard 정가 월 99,000원 → 월 49,500원');
    });

    test('가입 혜택: 학부모는 PLUS, 학원 관계자는 BIZ, 학생은 없음', () {
      expect(welcomePromoFor(UserRole.parent), kPlusPromo);
      expect(welcomePromoFor(UserRole.staff), kBizPromo);
      expect(welcomePromoFor(UserRole.student), isNull);
    });
  });
}
