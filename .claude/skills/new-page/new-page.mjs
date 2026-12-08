#!/usr/bin/env node
import { existsSync, mkdirSync, renameSync, writeFileSync } from "node:fs";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const APP_DIR = resolve(dirname(fileURLToPath(import.meta.url)), "../../../web/app");
const SEGMENT = /^[a-z][a-z0-9]*(-[a-z0-9]+)*$/;

function fail(message) {
  console.error(`실패: ${message}`);
  process.exit(1);
}

const [slug, ...titleWords] = process.argv.slice(2);
if (!slug) fail("페이지 이름이 필요합니다. 예: node new-page.mjs team-intro \"팀 소개\"");

const segments = slug.replace(/^\/+|\/+$/g, "").split("/");
for (const segment of segments) {
  if (!SEGMENT.test(segment)) {
    fail(`"${segment}"는 URL 이름으로 쓸 수 없습니다. 영어 소문자·숫자·하이픈만, 첫 글자는 영어 소문자 (예: team-intro).`);
  }
}

const route = segments.join("/");
const title = titleWords.join(" ").trim() || route;
const componentName =
  segments.at(-1).split("-").map((w) => w[0].toUpperCase() + w.slice(1)).join("") + "Page";

const pageDir = join(APP_DIR, ...segments);
const pageFile = join(pageDir, "page.tsx");

if (existsSync(pageFile)) {
  console.log(`이미 있음: web/app/${route}/page.tsx (건드리지 않음)`);
  console.log(`확인 주소: http://localhost:3000/${route}/`);
  process.exit(0);
}

const source = `export default function ${componentName}() {
  return (
    <main>
      <h1>${title.replace(/[{}<>]/g, "")}</h1>
    </main>
  )
}
`;

mkdirSync(pageDir, { recursive: true });
const tmp = `${pageFile}.tmp-${process.pid}`;
writeFileSync(tmp, source);
renameSync(tmp, pageFile);

console.log(`만듦: web/app/${route}/page.tsx`);
console.log(`확인 주소: http://localhost:3000/${route}/`);
