---
name: new-page
description: web/app 아래에 새 페이지(page.tsx)를 만들고 브라우저에서 열리는지 확인한다. /new-page 페이지이름 [제목] 으로 실행.
disable-model-invocation: true
argument-hint: 페이지이름 [제목]
---

# 새 페이지 만들기

입력: `$ARGUMENTS` (첫 단어 = URL 이름, 나머지 = 화면 제목)

1. URL 이름이 한글이거나 공백이 있으면 영어 kebab-case 이름을 하나 정하고, 어떤 이름으로 바꿨는지 사용자에게 알린다. 하위 경로는 `team/members`처럼 쓴다.
2. 생성은 스크립트로만 한다. 파일을 직접 쓰지 않는다.
   ```bash
   node "<이 스킬의 Base directory>/new-page.mjs" <URL이름> <제목>
   ```
   스크립트는 실행 위치와 상관없이 `web/app`을 찾는다.
   스크립트는 이미 있는 페이지를 덮어쓰지 않는다. "이미 있음"이 나오면 그대로 사용자에게 전한다.
3. 확인: `web/`에서 개발 서버(`npm run dev`)를 띄우고, 스크립트가 출력한 주소를 브라우저 미리보기로 열어 제목이 보이는지 직접 본다. 화면이 보이지 않으면 완료라고 말하지 않는다.
4. 보고 (비개발자용 목록):
   - 만든 파일 경로
   - 확인한 주소와 화면에 보인 내용
   - 다음 단계: 내용을 채운 뒤 `/team-ship`으로 PR 제출
