// <Image src="/파일명" /> 이 GitHub Pages 의 /저장소명/파일명 을 가리키게 함
export default function imageLoader({ src }: { src: string; width: number; quality?: number }) {
  return src.startsWith("/") ? `${process.env.NEXT_PUBLIC_BASE_PATH ?? ""}${src}` : src;
}
