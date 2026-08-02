/// <reference types="uniwind/types" />

// Side-effect CSS imports (`import './global.css'`) have no type by default,
// so TypeScript reports TS2882 on the one in src/app/_layout.tsx.
declare module '*.css' {
  const content: void
  export default content
}
