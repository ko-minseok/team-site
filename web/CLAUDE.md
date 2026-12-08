# web/ — Next.js 프로젝트 지침

루트의 팀 공통 지침과 함께 적용됩니다. 이 파일은 `web/` 안에서 작업할 때 추가로 적용되는 웹 전용 규칙입니다.

---

## 기술 스택

| 항목 | 기술 | 비고 |
|------|------|------|
| 프레임워크 | Next.js 14 (App Router) | 파일 이름이 곧 URL |
| 언어 | TypeScript | 오탈자·타입 실수를 미리 잡아줌 |
| 스타일 | Tailwind CSS | 클래스명으로 디자인 (별도 CSS 파일 최소화) |
| 배포 | GitHub Pages | main 머지 시 자동 배포 |

---

## 페이지 추가 규칙

Next.js App Router에서는 **폴더 이름 = URL 경로**입니다.

```
app/about/page.tsx   →   /about 페이지
app/team/page.tsx    →   /team  페이지
```

새 페이지는 `/new-page` 스킬로 만드세요. 직접 만들 때는 아래 형식을 따릅니다:

```tsx
// app/[페이지명]/page.tsx
export default function 페이지명Page() {
  return (
    <main>
      <h1>페이지 제목</h1>
    </main>
  )
}
```

---

## 스타일 규칙 (Tailwind)

- 새로운 CSS 파일 생성 금지 — Tailwind 클래스만 사용
- 색상·간격·폰트는 Tailwind 기본값 우선 사용
- 공통 UI 요소(버튼·카드 등)는 `components/` 에 분리

---

## 컴포넌트 규칙

- 2개 이상의 페이지에서 쓰이는 UI → `components/` 폴더에 분리
- 파일명은 PascalCase: `Header.tsx`, `ProductCard.tsx`
- `'use client'`는 꼭 필요할 때만 (버튼 클릭, 입력 등 인터랙션 있을 때)

---

## 이미지

- `public/` 에 넣은 파일은 `<Image src="/파일명" />` 으로 씀 — 배포 주소의 `/team-site` 는 `image-loader.ts` 가 자동으로 붙임
- 이미지는 꼭 Next.js `<Image>` 컴포넌트로 (`<img>` 나 CSS `url()` 은 배포 사이트에서 깨짐)

---

## 금지 사항

- `any` 타입 사용
- `console.log` 를 코드에 남기기
- 승인 없이 새 npm 패키지 추가
