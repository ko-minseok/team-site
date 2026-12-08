#!/bin/bash
# 사용법: sync.sh [저장소 경로]   (기본: 현재 폴더)
# 종료 코드: 0 완료/이미 최신, 1 진행 불가(아무것도 바뀌지 않음), 2 충돌(병합 취소, 아무것도 바뀌지 않음)
set -u
cd "${1:-.}" || exit 1

fail() { echo "실패: $1"; exit 1; }

git rev-parse --is-inside-work-tree >/dev/null 2>&1 || fail "git 저장소가 아닙니다."
git remote get-url origin >/dev/null 2>&1 || fail "원격 저장소(origin)가 연결되어 있지 않습니다."

if [ -e "$(git rev-parse --git-path MERGE_HEAD)" ] || [ -e "$(git rev-parse --git-path rebase-merge)" ] || [ -e "$(git rev-parse --git-path rebase-apply)" ]; then
  fail "이전 병합이나 rebase가 끝나지 않은 상태입니다. 먼저 정리해야 합니다."
fi

branch=$(git symbolic-ref --quiet --short HEAD) || fail "브랜치가 아닌 특정 시점(detached HEAD)에 있습니다."

dirty=$(git status --porcelain)
if [ -n "$dirty" ]; then
  echo "실패: 저장(커밋)하지 않은 변경이 있어 멈췄습니다. 아래 파일을 먼저 커밋하세요."
  echo "$dirty"
  exit 1
fi

git fetch --quiet origin || fail "원격 저장소에서 내려받지 못했습니다. 인터넷 연결이나 권한을 확인하세요."

main=$(git symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null)
main=${main#origin/}
[ -n "$main" ] || main=main
git rev-parse --verify --quiet "origin/$main" >/dev/null || fail "원격에 $main 브랜치가 없습니다."

new=$(git rev-list --count "HEAD..origin/$main")
if [ "$new" -eq 0 ]; then
  echo "이미 최신: $branch 브랜치에 $main 의 내용이 모두 들어 있습니다."
  exit 0
fi

before=$(git rev-parse HEAD)
echo "가져올 커밋 ${new}개:"
git log --format='  - %s (%an)' "HEAD..origin/$main"

if [ "$branch" = "$main" ]; then
  git merge --ff-only --quiet "origin/$main" || fail "$main 브랜치에 내 커밋이 섞여 있어 자동으로 맞출 수 없습니다. 내 작업은 새 브랜치로 옮겨야 합니다."
else
  if ! merge_out=$(git merge --no-edit --quiet "origin/$main" 2>&1); then
    conflicts=$(git diff --name-only --diff-filter=U)
    [ -e "$(git rev-parse --git-path MERGE_HEAD)" ] && git merge --abort
    if [ -z "$conflicts" ]; then
      echo "실패: 병합하지 못했습니다. 아무것도 바뀌지 않았습니다. git 메시지:"
      echo "$merge_out" | sed 's/^/  /'
      exit 1
    fi
    echo "충돌: 아래 파일을 나와 팀원이 같은 곳을 고쳤습니다. 병합을 취소해 원래 상태로 되돌렸습니다."
    echo "$conflicts" | sed 's/^/  - /'
    exit 2
  fi
fi

echo "완료: $main 의 최신 내용을 $branch 브랜치에 가져왔습니다."
echo "바뀐 파일:"
git diff --stat "$before" HEAD | sed 's/^/  /'
