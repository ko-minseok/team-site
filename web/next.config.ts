import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  // GitHub Pages 정적 배포 설정
  // .github/workflows/deploy.yml 이 NEXT_PUBLIC_BASE_PATH=/저장소명 을 넘김
  output: "export",
  basePath: process.env.NEXT_PUBLIC_BASE_PATH ?? "",
  trailingSlash: true,
  images: {
    // 정적 export 에는 이미지 최적화 서버가 없으므로, 원본 파일 주소에 basePath 만 붙임
    loader: "custom",
    loaderFile: "./image-loader.ts",
  },
};

export default nextConfig;
