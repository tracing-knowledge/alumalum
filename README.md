# 알음알음

학원 소개 안드로이드 앱(Flutter + Firebase).

- 설치 · 사용 안내, 사용 언어와 기술, 소스 수정 방법: [docs/수정가이드.md](docs/수정가이드.md)
- 앱 코드: `lib/` · 테스트: `test/` · Firestore 보안 규칙: `firestore.rules`
- 학원 목록 가져오기 도구: `tools/import_academies/` (원본: `docs/진행 상황 및 일정.csv`)
- 보안 규칙 테스트: `tools/rules_test/`

## 과목별 맞춤 추천

홈의 **과목별 맞춤 추천**에서 새 추천을 시작하면 **문장으로 찾기**가 열립니다. 예를 들어 “영어 지문은 읽는데 말하기가 어려워요”를 입력하면 영어 말하기를 조건으로 등록된 수업을 찾습니다. **조건으로 찾기**를 누르면 과목·역량·예산을 직접 고를 수 있습니다. 추천에는 현재 선택한 방식의 입력만 적용합니다. 문장 검색 결과에서 **해석된 조건 직접 수정**을 누르면 AI가 읽어 낸 조건을 확인하고 조정할 수 있습니다.

문장 해석은 Firebase AI Logic의 Gemini Developer API를 사용합니다. 프로젝트에서 해당 제공자를 설정하고 앱에 호출 권한을 부여해야 합니다. 기본 모델은 `gemini-2.5-flash-lite`이며 빌드 시 `--dart-define=RECOMMEND_MODEL=모델명`으로 변경할 수 있습니다. 연결에 실패하면 기기에서 입력의 검색어를 찾아 적용한 조건을 표시합니다. 학원명, 수강료, 추천 근거는 앱이 보유한 등록 자료에서 가져옵니다. [Firebase 설정 안내](https://firebase.google.com/docs/ai-logic/get-started?platform=flutter)

## GitHub Pages 배포

[공개 앱 열기](https://tracing-knowledge.github.io/alumalum/) · [자동 배포 기록](https://github.com/tracing-knowledge/alumalum/actions/workflows/pages.yml)

`main`에는 Flutter 원본, 테스트, 문서와 설정을 보관합니다. 여기에 변경 사항을 푸시하면 GitHub Actions가 테스트를 실행하고 `build/web/`을 Pages에 게시합니다. 운영용 App Check 사이트 키는 저장소의 Actions 변수 `RECAPTCHA_SITE_KEY`에서 읽습니다.

`tracing-knowledge.github.io/alumalum/`용 웹 빌드는 아래 명령으로 만듭니다. `RECAPTCHA_SITE_KEY`에는 Firebase 프로젝트 `alumalum-ini`의 웹 앱에 등록한 reCAPTCHA Enterprise 공개 사이트 키를 설정합니다. 키의 허용 도메인은 `tracing-knowledge.github.io`입니다.

```sh
flutter build web --release --base-href /alumalum/ \
  --dart-define=RECOMMEND_MODEL=gemini-3.5-flash-lite \
  --dart-define=RECAPTCHA_SITE_KEY="${RECAPTCHA_SITE_KEY:?운영용 사이트 키를 설정하세요}"
```

공개 주소에서 로그인 후 **문장으로 찾기**를 실행해 결과 상단에 **AI가 문장에서 찾은 조건을 등록된 수업과 대조했어요.**가 표시되는지 확인합니다.

## 프로젝트 목적 및 저작권 안내 (Project Purpose & Copyright)

본 프로젝트 알음알음(AlumAlum)은 대학원 수업 및 학술 연구를 목적으로 개발 중인 비상업적 프로젝트입니다.

현재 교육 및 연구 목적으로만 활용되고 있으며, 실제 상업적 서비스 운영이나 수익 창출을 목적으로 사용되고 있지 않습니다.

본 저장소에 포함된 소스코드, 서비스 기획 및 자체 제작 콘텐츠는 저작권 보호 대상이며, 권리자의 사전 허가 없는 무단 복제, 수정, 재배포 및 상업적 이용을 허용하지 않습니다.

향후 프로젝트의 개발 방향 및 운영 정책은 변경될 수 있습니다.

Copyright © 2026 AlumAlum. All rights reserved.

---

**English Notice**

AlumAlum is a non-commercial project currently being developed for graduate coursework and academic research.

The project is currently intended solely for educational and research purposes and is not operated as a commercial service.

Unauthorized reproduction, modification, redistribution, or commercial use of proprietary source code and content is not permitted without prior authorization from the respective rights holders.
```
flutter pub get
flutter test
flutter run
```
