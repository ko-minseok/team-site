#!/bin/bash
# sync.sh 상황별 검사. 임시 폴더에 연습용 저장소를 만들어 돌린다.
set -u
SYNC="$(cd "$(dirname "$0")" && pwd)/sync.sh"
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
export GIT_AUTHOR_NAME=팀원 GIT_AUTHOR_EMAIL=t@example.com GIT_COMMITTER_NAME=팀원 GIT_COMMITTER_EMAIL=t@example.com
pass=0; failn=0

check() { # 이름 기대코드 실제코드 [추가조건결과]
  if [ "$2" = "$3" ] && [ "${4-ok}" = ok ]; then pass=$((pass+1)); echo "통과: $1"
  else failn=$((failn+1)); echo "실패: $1 (기대 $2, 실제 $3, 조건 ${4:-거짓})"; fi
}
run() { out=$(bash "$SYNC" "$1" 2>&1); code=$?; }

git init -q --bare -b main "$T/remote.git"
git clone -q "$T/remote.git" "$T/a" 2>/dev/null
( cd "$T/a" && echo "제목" > page.txt && git add . && git commit -qm "첫 페이지" && git push -q origin main )
git clone -q "$T/remote.git" "$T/me"
( cd "$T/me" && git checkout -qb my-work && echo "내 파일" > mine.txt && git add . && git commit -qm "내 작업" )
push_main() { ( cd "$T/a" && echo "$2" > "$1" && git add . && git commit -qm "$3" && git push -q origin main ); }

mkdir "$T/plain"; run "$T/plain"; check "git 저장소 아님" 1 $code
git init -q "$T/noorigin"; run "$T/noorigin"; check "origin 없음" 1 $code

run "$T/me"; check "이미 최신" 0 $code "$(echo "$out" | grep -q '이미 최신' && echo ok)"

push_main about.txt "소개" "소개 페이지 추가"
run "$T/me"; check "브랜치에 main 가져오기" 0 $code "$(cd "$T/me"; test -f about.txt && test -f mine.txt && echo ok)"
run "$T/me"; check "두 번째 실행은 이미 최신" 0 $code "$(echo "$out" | grep -q '이미 최신' && echo ok)"

push_main team.txt "팀" "팀 페이지"
echo "저장 안 함" > "$T/me/draft.txt"
head=$(git -C "$T/me" rev-parse HEAD)
run "$T/me"; check "커밋 안 한 변경 있으면 멈춤" 1 $code "$( [ "$(git -C "$T/me" rev-parse HEAD)" = "$head" ] && test -f "$T/me/draft.txt" && echo ok)"
rm "$T/me/draft.txt"

( cd "$T/me" && echo "내 제목" > page.txt && git commit -qam "제목 수정(나)" )
push_main page.txt "팀원 제목" "제목 수정(팀원)"
head=$(git -C "$T/me" rev-parse HEAD)
run "$T/me"; check "충돌 시 취소하고 원상복구" 2 $code "$( [ "$(git -C "$T/me" rev-parse HEAD)" = "$head" ] && [ -z "$(git -C "$T/me" status --porcelain)" ] && echo "$out" | grep -q 'page.txt' && echo ok)"

git clone -q "$T/remote.git" "$T/noid"; ( cd "$T/noid" && git checkout -qb x && echo y > y.txt && git add . && git commit -qm y && git config user.useConfigOnly true )
push_main news.txt "소식" "소식 페이지"
head=$(git -C "$T/noid" rev-parse HEAD)
out=$(env -u GIT_COMMITTER_NAME -u GIT_COMMITTER_EMAIL -u GIT_AUTHOR_NAME -u GIT_AUTHOR_EMAIL HOME="$T" GIT_CONFIG_NOSYSTEM=1 bash "$SYNC" "$T/noid" 2>&1); code=$?
check "충돌 아닌 병합 실패는 실패로 보고" 1 $code "$( [ "$(git -C "$T/noid" rev-parse HEAD)" = "$head" ] && [ -z "$(git -C "$T/noid" status --porcelain)" ] && echo "$out" | grep -q '병합하지 못했습니다' && echo ok)"

git clone -q "$T/remote.git" "$T/onmain";( cd "$T/onmain" && git reset -q --hard HEAD~1 )
run "$T/onmain"; check "main에 있을 때 앞으로 감기" 0 $code "$( [ "$(git -C "$T/onmain" rev-parse HEAD)" = "$(git -C "$T/onmain" rev-parse origin/main)" ] && echo ok)"

( cd "$T/onmain" && git reset -q --hard HEAD~1 && echo x > local.txt && git add . && git commit -qm "main에 직접 커밋" )
head=$(git -C "$T/onmain" rev-parse HEAD)
run "$T/onmain"; check "main에 내 커밋 섞임" 1 $code "$( [ "$(git -C "$T/onmain" rev-parse HEAD)" = "$head" ] && echo ok)"

( cd "$T/onmain" && git checkout -q --detach )
run "$T/onmain"; check "detached HEAD" 1 $code

echo "결과: 통과 $pass, 실패 $failn"
[ "$failn" -eq 0 ]
