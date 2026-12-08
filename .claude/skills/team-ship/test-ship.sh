#!/bin/bash
# ship.sh 상황별 검사. 임시 폴더의 연습용 저장소와 가짜 gh 로 돌린다. 실제 GitHub에는 아무것도 보내지 않는다.
set -u
SHIP="$(cd "$(dirname "$0")" && pwd)/ship.sh"
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
export GIT_AUTHOR_NAME=팀원 GIT_AUTHOR_EMAIL=t@example.com GIT_COMMITTER_NAME=팀원 GIT_COMMITTER_EMAIL=t@example.com
pass=0; failn=0

check() { # 이름 기대코드 실제코드 [추가조건결과]
  if [ "$2" = "$3" ] && [ "${4-ok}" = ok ]; then pass=$((pass+1)); echo "통과: $1"
  else failn=$((failn+1)); echo "실패: $1 (기대 $2, 실제 $3, 조건 ${4:-거짓})"; echo "$out" | sed 's/^/    | /'; fi
}

mkdir -p "$T/bin"
cat > "$T/bin/gh" <<'EOF'
#!/bin/bash
echo "$*" >> "$FAKE_GH_DIR/gh.log"
case "$1 $2" in
  "auth status") exit "${FAKE_GH_AUTH:-0}" ;;
  "pr view") [ -f "$FAKE_GH_DIR/pr-$3" ] && [ "$*" != "${*%--jq*}" ] && cat "$FAKE_GH_DIR/pr-$3"; [ -f "$FAKE_GH_DIR/pr-$3" ] ;;
  "pr create") while [ $# -gt 0 ]; do [ "$1" = --head ] && h=$2; shift; done
               echo "https://github.com/team/site/pull/1" > "$FAKE_GH_DIR/pr-$h"; cat "$FAKE_GH_DIR/pr-$h" ;;
esac
EOF
chmod +x "$T/bin/gh"
export PATH="$T/bin:$PATH" FAKE_GH_DIR="$T"

printf 'feat: 팀 페이지 추가\n\nCo-Authored-By: 테스트 <t@example.com>\n' > "$T/msg.txt"
printf '## 왜\n테스트\n' > "$T/body.txt"
ship() { out=$(bash "$SHIP" --title "feat: 팀 페이지 추가" --message-file "$T/msg.txt" --body-file "$T/body.txt" --repo "$@" 2>&1); code=$?; }

git init -q --bare -b main "$T/remote.git"
git clone -q "$T/remote.git" "$T/me" 2>/dev/null
( cd "$T/me" && mkdir -p web/node_modules/.bin && printf '{"scripts":{"lint":"exit ${FAKE_LINT:-0}"}}\n' > web/package.json \
  && printf '#!/bin/sh\nexit ${FAKE_TSC:-0}\n' > web/node_modules/.bin/tsc && chmod +x web/node_modules/.bin/tsc \
  && printf 'node_modules\n' > .gitignore && git add . && git commit -qm init && git push -q origin main )
M="$T/me"
main_head() { git -C "$M" rev-parse main; }
uncommitted() { [ -n "$(git -C "$M" status --porcelain)" ] && echo ok; }

mkdir "$T/plain"; ship "$T/plain"; check "git 저장소 아님" 1 $code
ship "$M"; check "제출할 변경 없음" 1 $code

echo "팀" > "$M/team.txt"; h=$(main_head)
out=$(bash "$SHIP" --title t --message-file "$T/none.txt" --body-file "$T/body.txt" --repo "$M" 2>&1); code=$?
check "커밋 메시지 파일 없음" 1 $code
FAKE_GH_AUTH=1 ship "$M" --branch add-team; check "GitHub 로그인 안 됨" 1 $code "$( [ "$(main_head)" = "$h" ] && echo "$out" | grep -q '로그인' && uncommitted)"
ship "$M"; check "main인데 --branch 없음" 1 $code "$( [ "$(main_head)" = "$h" ] && uncommitted)"
ship "$M" --branch "Team Page"; check "잘못된 브랜치 이름" 1 $code "$( [ "$(main_head)" = "$h" ] && uncommitted)"

echo "SECRET=1" > "$M/.env"
ship "$M" --branch add-team; check "비밀 파일(.env) 있으면 멈춤" 1 $code "$( [ "$(main_head)" = "$h" ] && echo "$out" | grep -q '.env' && echo ok)"
rm "$M/.env"

FAKE_LINT=1 ship "$M" --branch add-team; check "lint 실패" 3 $code "$( [ "$(main_head)" = "$h" ] && [ "$(git -C "$M" branch --show-current)" = main ] && uncommitted)"
FAKE_TSC=2 ship "$M" --branch add-team; check "타입 검사 실패" 3 $code "$( [ "$(main_head)" = "$h" ] && [ "$(git -C "$M" branch --show-current)" = main ] && uncommitted)"
[ -f "$T/gh.log" ] && grep -q 'pr create' "$T/gh.log" && echo "실패: 여기까지 PR이 만들어지면 안 됨" && failn=$((failn+1))

ship "$M" --branch add-team
check "main에서 새 브랜치로 커밋·push·PR 생성" 0 $code "$( [ "$(main_head)" = "$h" ] \
  && [ "$(git -C "$M" branch --show-current)" = add-team ] \
  && [ "$(git -C "$T/remote.git" rev-parse add-team)" = "$(git -C "$M" rev-parse HEAD)" ] \
  && [ "$(git -C "$T/remote.git" rev-parse main)" = "$h" ] \
  && [ "$(git -C "$M" log -1 --format=%s)" = "feat: 팀 페이지 추가" ] \
  && grep -q 'pr create --base main --head add-team --title feat: 팀 페이지 추가' "$T/gh.log" \
  && echo "$out" | grep -q 'pull/1' && echo ok)"

ship "$M"; check "변경 없이 다시 실행 → 새 PR 없이 기존 PR 안내" 0 $code "$( [ "$(grep -c 'pr create' "$T/gh.log")" = 1 ] && echo "$out" | grep -q '기존 PR' && echo ok)"

echo "팀 수정" > "$M/team.txt"
ship "$M"
check "같은 브랜치에 추가 변경 → 기존 PR에 반영" 0 $code "$( [ "$(grep -c 'pr create' "$T/gh.log")" = 1 ] \
  && [ "$(git -C "$T/remote.git" rev-parse add-team)" = "$(git -C "$M" rev-parse HEAD)" ] \
  && echo "$out" | grep -q '기존 PR' && echo ok)"

git clone -q "$T/remote.git" "$T/other"; ( cd "$T/other" && git checkout -q add-team && echo x > x.txt && git add . && git commit -qm other && git push -q origin add-team )
echo "또 수정" > "$M/team.txt"
ship "$M"
check "원격 브랜치가 앞서 있으면 push 거절, 커밋은 보존" 4 $code "$( [ "$(git -C "$M" log -1 --format=%s)" = "feat: 팀 페이지 추가" ] \
  && [ -z "$(git -C "$M" status --porcelain)" ] \
  && [ "$(git -C "$T/remote.git" log -1 --format=%s add-team)" = other ] && echo ok)"

echo "결과: 통과 $pass, 실패 $failn"
[ "$failn" -eq 0 ]
