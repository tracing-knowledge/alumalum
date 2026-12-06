import '../../../domain/models/user_profile.dart';

// 요금제 · 프로모션 값(교수님 피드백 반영 261130).
// 가격 · 혜택 문구 · 할인 코드를 바꿀 때는 이 파일만 고친다. 결제는 연결되어 있지 않다(안내와 시연만).

/// 월 요금. 정가를 먼저 보이고 할인가를 제안한다(정가 앵커링).
class Price {
  const Price({required this.list, this.sale, this.saleNote = '', this.after = ''});

  /// 정가(원/월). 0 이면 무료.
  final int list;

  /// 할인가(원/월). 없으면 정가 그대로 판다.
  final int? sale;

  /// 할인 조건. 예: '첫 3개월'
  final String saleNote;

  /// 할인이 끝난 뒤 안내. 예: '4개월 차부터 월 99,000원'
  final String after;

  bool get free => list == 0;
  int get percentOff => sale == null || list == 0 ? 0 : ((list - sale!) * 100 / list).round();
}

class Plan {
  const Plan({required this.id, required this.name, required this.target, required this.price, required this.items, this.trial = ''});

  final String id, name;

  /// 누구를 위한 요금제인지(카드 오른쪽 위 꼬리표)
  final String target;
  final Price price;
  final List<String> items;

  /// 무료 체험 안내. 예: '첫 1개월 무료'
  final String trial;
}

/// 출시 기념 할인: 정가의 절반, 가입 후 첫 3개월.
const kLaunchPercent = 50;
const kLaunchMonths = 3;

/// PLUS 월 요금(원). 요금제 카드와 가입 혜택 안내가 함께 쓴다.
const kPlusMonthly = 4900;

/// BIZ Standard 요금. 요금제 카드와 BIZ 할인 코드 안내가 함께 쓴다.
const kStandardPrice = Price(list: 99000, sale: 49500, saleNote: '첫 $kLaunchMonths개월', after: '${kLaunchMonths + 1}개월 차부터 월 99,000원');

const kPlusPlan = Plan(
  id: 'plus',
  name: '알음알음 PLUS',
  target: '학부모 회원',
  price: Price(list: kPlusMonthly),
  trial: '첫 1개월 무료',
  items: [
    '과목별 맞춤 학원 추천',
    'AI 상담노트',
    '맞춤 알림 서비스',
    '학원 이벤트 정보 제공',
    '제휴 교재 · 학습용품 · 문구 10% 할인',
    '제휴 학원 등록 시 교재비 총 1회 지원(추후 영수증 제출)',
    '제휴 학원 동시 등록 시 학원 등록비 1회 10% 할인 쿠폰 제공',
  ],
);

/// 학원 요금제. 기본 입점은 무료로 두어 학원 정보(DB)가 먼저 쌓이게 하고, 홍보를 넓힐 때 Standard · Premium 을 고른다.
const kBizPlans = [
  Plan(
    id: 'biz-free',
    name: 'BIZ 무료 입점',
    target: '모든 학원',
    price: Price(list: 0),
    items: ['학원 정보 · 반별 수강료 등록', '상담 카드 받기 · 답장', '라운지 홍보 글 · 설명회 등록', '출결 입력 · 알림장 보내기'],
  ),
  Plan(
    id: 'biz-standard',
    name: 'BIZ Standard',
    target: '학원 사업자',
    price: kStandardPrice,
    items: ['무료 입점의 모든 기능', '학원 상세페이지 홍보', '학원 이벤트 홍보', '조회 수 및 상담 클릭 성과 확인'],
  ),
  Plan(
    id: 'biz-premium',
    name: 'BIZ Premium',
    target: '학원 사업자',
    price: Price(list: 149000, sale: 74500, saleNote: '첫 $kLaunchMonths개월', after: '${kLaunchMonths + 1}개월 차부터 월 149,000원'),
    items: ['Standard의 모든 혜택', '검색 결과 상단 노출(AD 표시)', '학부모 및 학생 학원정보 팝업 노출'],
  ),
];

/// 제휴 업체(교재 · 셔틀 · 문구) 서비스를 함께 쓰는 학원의 BIZ 요금 할인율
const kPartnerBundlePercent = 10;

/// 할인 코드. 가입 환영 팝업과 요금제 화면의 코드 입력이 함께 쓴다.
class PromoCode {
  const PromoCode({required this.code, required this.plan, required this.title, required this.price, this.base = ''});

  final String code;

  /// 'plus' · 'biz'
  final String plan;
  final String title;

  /// 정가와 할인가. 안내 팝업은 정가에 취소선을 긋고 할인가를 크게 보인다.
  final Price price;

  /// 어느 요금제의 금액인지. 예: 'Standard'. 요금제가 하나뿐이면 비운다.
  final String base;

  /// 할인율 한 줄. 예: '첫 3개월 50% 할인'
  String get rate => '${price.saleNote} ${price.percentOff}% 할인';

  /// 할인가. 예: '월 49,500원'. 무료면 '0원'
  String get saleText => price.sale == 0 ? '0원' : '월 ${wonComma(price.sale ?? price.list)}';

  /// 정가 → 할인가 한 줄. 예: 'Standard 정가 월 99,000원 → 월 49,500원', '월 4,900원 → 첫 달 0원'
  String get detail => '${base.isEmpty ? '' : '$base 정가 '}월 ${wonComma(price.list)} → ${price.sale == 0 ? '${price.saleNote} ' : ''}$saleText';
}

const kPlusPromo = PromoCode(code: 'ALUM-PLUS-A123', plan: 'plus', title: 'PLUS 1개월 무료 체험', price: Price(list: kPlusMonthly, sale: 0, saleNote: '첫 달'));
const kBizPromo = PromoCode(code: 'ALUM-BIZ-50', plan: 'biz', title: 'BIZ 출시 기념 할인', price: kStandardPrice, base: 'Standard');
const kPromoCodes = [kPlusPromo, kBizPromo];

/// 입력한 글자에 맞는 할인 코드. 대소문자 · 앞뒤 빈칸은 가리지 않는다.
PromoCode? promoOf(String input) {
  final code = input.trim().toUpperCase();
  return kPromoCodes.where((p) => p.code == code).firstOrNull;
}

/// 가입한 회원에게 처음 한 번 안내하는 혜택. 학생은 유료 요금제가 없어 안내하지 않는다.
PromoCode? welcomePromoFor(UserRole role) => switch (role) {
  UserRole.parent => kPlusPromo,
  UserRole.staff => kBizPromo,
  UserRole.student => null,
};

/// '99,000원'. 요금은 '9만 9천원' 대신 숫자 그대로 보인다.
String wonComma(int v) => '${v.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ',')}원';
