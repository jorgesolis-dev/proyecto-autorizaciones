import {defineConfig} from '@playwright/test';
export default defineConfig({testDir:'./tests/e2e',use:{headless:true},workers:1,retries:0,reporter:'list'});
