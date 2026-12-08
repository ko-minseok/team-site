#!/bin/bash
# 사용법: ship.sh --title 제목 --message-file 커밋메시지파일 --body-file PR본문파일 [--branch 새브랜치이름] [--repo 경로]
# 종료 코드: 0 PR 준비됨, 1 진행 불가(아무것도 바뀌지 않음), 3 검사 실패(아무것도 바뀌지 않음), 4 push 거절(커밋은 내 컴퓨터에만 있음)
set -u

fail() { echo "실패: $1"; exit 1; }

title="" message_file="" body_file="" new_branch="" repo="."
while [ $# -gt 0 ]; do
  case "$1" in
    --title) title=$2; shift 2 ;;
    --message-file) message_file=$2; shift 2 ;;
    --body-file) body_file=$2; shift 2 ;;
    --branch) new_branch=$2; shift 2 ;;
    --repo) repo=$2; shift 2 ;;
    *) fail "알 수 없는 옵션: $1" ;;
  esac
done
[ -n "$title" ] || fail "--title 이 필요합니다."
[ -s "$message_file" ] || fail "커밋 메시지 파일(--message-file)이 비어 있거나 없습니다."
[ -s "$body_file" ] || fail "PR 본문 파일(--body-file)이 비어 있거나 없습니다."
message_file=$(cd "$(dirname "$message_file")" && pwd)/$(basename "$message_file")
body_file=$(cd "$(dirname "$body_file")" && pwd)/$(basename "$body_file")

cd "$repo" || fail "폴더를 열 수 없습니다: $repo"
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || fail "git 저장소가 아닙니다."
git remote get-url origin >/dev/null 2>&1 || fail "원격 저장소(origin)가 연결되어 있지 않습니다."
command -v gh >/dev/null 2>&1 || fail "GitHub 명령 도구(gh)가 설치되어 있지 않습니다."
gh auth status >/dev/null 2>&1 || fail "GitHub에 로그인되어 있지 않습니다. 터미널에서 'gh auth login'을 직접 실행하세요."
for state in MERGE_HEAD rebase-merge rebase-apply; do
  [ -e "$(git rev-parse --git-path $state)" ] && fail "이전 병합이나 rebase가 끝나지 않은 상태입니다. 먼저 정리해야 합니다."
done
branch=$(git symbolic-ref --quiet --short HEAD) || fail "브랜치가 아닌 특정 시점(detached HEAD)에 있습니다."

git fetch --quiet origin || fail "원격 저장소에서 내려받지 못했습니다. 인터넷 연결이나 권한을 확인하세요."
main=$(git symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null)
main=${main#origin/}
[ -n "$main" ] || main=main

changes=$(git status --porcelain)
ahead=$(git rev-list --count "origin/$main..HEAD" 2>/dev/null || echo 0)
[ -n "$changes" ] || [ "$ahead" -gt 0 ] || fail "제출할 변경이 없습니다."

secrets=$(git status --porcelain --untracked-files=all | cut -c4- | grep -E '(^|/)(\.env(\..*)?|.*\.pem|.*\.key|credentials\.json|id_rsa.*)$' | grep -vE '\.env\.example$')
[ -z "$secrets" ] || fail "비밀번호·키가 들어 있을 수 있는 파일이 있어 멈췄습니다. 커밋하지 마세요: $(echo $secrets)"

if [ "$branch" = "$main" ]; then
  [ -n "$new_branch" ] || fail "지금 $main 브랜치에 있습니다. --branch 로 새 브랜치 이름을 주세요."
  echo "$new_branch" | grep -Eq '^[a-z0-9]+([-/][a-z0-9]+)*$' || fail "브랜치 이름 \"$new_branch\"는 쓸 수 없습니다. 영어 소문자·숫자·하이픈만 (예: add-team-page)."
  git rev-parse --verify --quiet "refs/heads/$new_branch" >/dev/null && fail "\"$new_branch\" 브랜치가 이미 있습니다. 다른 이름을 주세요."
fi

if [ -f web/package.json ]; then
  [ -d web/node_modules ] || fail "web/ 에 패키지가 설치되어 있지 않습니다. 'npm --prefix web install'을 먼저 실행하세요."
  echo "검사 중: 코드 규칙(lint)…"
  lint_out=$(npm --prefix web run --silent lint 2>&1) || { echo "검사 실패: 코드 규칙(lint). 아무것도 커밋하지 않았습니다."; echo "$lint_out" | tail -30; exit 3; }
  echo "검사 중: 타입(TypeScript)…"
  tsc_out=$(cd web && node_modules/.bin/tsc --noEmit 2>&1) || { echo "검사 실패: 타입(TypeScript). 아무것도 커밋하지 않았습니다."; echo "$tsc_out" | tail -30; exit 3; }
fi

if [ "$branch" = "$main" ]; then
  git switch --quiet -c "$new_branch" || fail "새 브랜치를 만들지 못했습니다."
  echo "새 브랜치: $new_branch ($main 에서는 작업하지 않습니다)"
  branch=$new_branch
fi

if [ -n "$changes" ]; then
  git add -A
  git commit --quiet -F "$message_file" || fail "커밋하지 못했습니다."
  echo "커밋: $(git log -1 --format=%s)"
fi

if ! push_out=$(git push --quiet -u origin "$branch" 2>&1); then
  echo "push 거절: 원격의 $branch 브랜치에 내 컴퓨터에 없는 커밋이 있습니다. 커밋은 내 컴퓨터에 안전하게 있습니다. /sync 후 다시 /team-ship 하세요."
  echo "$push_out" | sed 's/^/  /'
  exit 4
fi
echo "push: origin/$branch"

existing=$(gh pr view "$branch" --json url,state --jq 'select(.state == "OPEN") | .url' 2>/dev/null)
if [ -n "$existing" ]; then
  echo "기존 PR에 반영됨: $existing"
  exit 0
fi
url=$(gh pr create --base "$main" --head "$branch" --title "$title" --body-file "$body_file") || fail "PR을 만들지 못했습니다. 브랜치는 이미 올라가 있으니 다시 실행하면 됩니다."
echo "PR 생성: $url"
