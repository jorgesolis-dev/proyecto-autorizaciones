import {defineConfig} from 'vite';
import react from '@vitejs/plugin-react';
const proxy={'/api/v1/internal':{target:process.env.API_PROXY_TARGET??'http://127.0.0.1:3000',changeOrigin:false}};
export default defineConfig({plugins:[react()],server:{proxy,strictPort:true},preview:{proxy,strictPort:true}});
