---
name: team-ship
description: 내 변경을 검사(lint·타입)하고 브랜치에 커밋해 GitHub PR을 만든다. 작업을 마친 뒤 /team-ship 으로 실행.
disable-model-invocation: true
argument-hint: "[바꾼 내용 한 줄]"
---

# 내 작업을 PR로 제출하기

1. `git status`와 `git diff`로 무엇이 바뀌었는지 읽는다. `$ARGUMENTS`가 있으면 그것을 의도로 삼는다. 의도와 맞지 않는 변경이 섞여 있으면 멈추고 사용자에게 묻는다.
2. 세 가지를 쓴다. 파일은 Claude의 임시(scratchpad) 폴더에 둔다.
   - **제목**: Conventional Commits 형식, 한국어 설명. 예: `feat: 팀 소개 페이지 추가`
   - **커밋 메시지 파일**: 제목 한 줄, 빈 줄, 시스템이 알려준 Co-Authored-By 줄.
   - **PR 본문 파일**: 아래 틀 그대로.
     ```markdown
     ## 왜
     <이 변경이 필요한 이유 한두 문장>

     ## 무엇을
     - <바뀐 것, 비개발자가 읽을 수 있는 말로>

     ## 어디서 확인
     - 배포 후 <페이지 주소 또는 화면 위치>

     🤖 Generated with [Claude Code](https://claude.com/claude-code)
     ```
   main 브랜치에 있으면 브랜치 이름도 정한다 (영어 kebab-case, 예: `add-team-page`).
3. 실행한다. git·gh 명령을 따로 치지 않는다.
   ```bash
   bash "<이 스킬의 Base directory>/ship.sh" --title "<제목>" --message-file <파일> --body-file <파일> [--branch <이름>]
   ```
4. 결과를 쉬운 말로 전한다.
   - **0**: PR 주소와 "팀장 확인 후 main에 머지되면 2~3분 뒤 배포"를 알린다.
   - **1**: 아무것도 바뀌지 않았다고 먼저 말하고 이유를 전한다. GitHub 로그인이 필요하면 사용자가 직접 `gh auth login`을 하도록 안내한다.
   - **3**: 검사 오류를 쉬운 말로 풀어 설명하고 고칠지 묻는다. 검사를 건너뛰지 않는다. 오류가 `.next/dev/` 안의 파일만 가리키면 지운 페이지가 남긴 오래된 캐시이므로, `web/.next/dev` 폴더를 지우고 다시 실행한다.
   - **4**: 커밋은 안전하다고 말하고 `/sync` 후 다시 실행하도록 안내한다. 강제 push는 하지 않는다.

`ship.sh`를 고쳤다면 `bash test-ship.sh`(같은 폴더)를 돌려 전부 통과하는지 확인한다.
