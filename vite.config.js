import { defineConfig } from 'vite'
import vue from "@vitejs/plugin-vue";
import { djangoVitePlugin } from 'django-vite-plugin'

// Inside ddev, Vite is served through the ddev router at https://<project>.ddev.site:5173
const ddevHost = process.env.IS_DDEV_PROJECT === 'true' ? process.env.DDEV_HOSTNAME : null;

export default defineConfig({
    server: ddevHost ? {
        host: '0.0.0.0',
        port: 5173,
        strictPort: true,
        origin: `https://${ddevHost}:5173`,
        allowedHosts: [ddevHost],
        cors: { origin: process.env.DDEV_PRIMARY_URL },
        hmr: {
            host: ddevHost,
            protocol: 'wss',
            clientPort: 5173,
        },
        watch: {
            usePolling: true
        }
    } : {
        hmr: {
            host: 'localhost',
        },
        watch: {
            usePolling: true
        }
    },
    build: {
        emptyOutDir: false,
    },
    plugins: [
        vue(),
        djangoVitePlugin({
            input: [
                'resources/scss/main.scss',
                'resources/js/main.ts',
                'resources/js/login.ts'
            ],
            pyPath: "python3",
            reloader: true,
            delay: 0
        })
    ],
});