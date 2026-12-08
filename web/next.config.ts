import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  // GitHub Pages 정적 배포 설정
  // actions/configure-pages 가 NEXT_PUBLIC_BASE_PATH=/저장소명 을 주입함
  output: "export",
  basePath: process.env.NEXT_PUBLIC_BASE_PATH ?? "",
  trailingSlash: true,
  images: {
    // 정적 export 에서는 Next.js 이미지 최적화 서버가 없으므로 비활성화
    unoptimized: true,
  },
};

export default nextConfig;
