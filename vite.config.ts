import { defineConfig } from 'vitest/config';

// base 用相对路径：放在 GitHub Pages 的子目录里也能打开
export default defineConfig({
  base: './',
  build: { chunkSizeWarningLimit: 2000 },
  test: { include: ['tests/unit/**/*.test.ts'], testTimeout: 60000 },
});
