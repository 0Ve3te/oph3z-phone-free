import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';

export default defineConfig({
    plugins: [react()],
    base: './',
    build: {
        outDir: '../build',
        // Preserve phone assets stored directly in build/ (audio, gamerender, mapStyles).\n        emptyOutDir: false,
        assetsDir: 'assets',
        // Keep everything in a single, predictable assets/ folder.
        // Hashed filenames bust FiveM's aggressive CEF cache after each rebuild.
        rollupOptions: {
            output: {
                entryFileNames: 'assets/[name]-[hash].js',
                chunkFileNames: 'assets/[name]-[hash].js',
                assetFileNames: 'assets/[name]-[hash].[ext]',
            },
        },
    },
});