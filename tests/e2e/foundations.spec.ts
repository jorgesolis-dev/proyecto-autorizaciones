import {test,expect} from '@playwright/test';
import AxeBuilder from '@axe-core/playwright';
const portal=process.env.PORTAL_URL??'http://127.0.0.1:5173';
const backoffice=process.env.BACKOFFICE_URL??'http://127.0.0.1:5174';
test('portal loads real synthetic catalogs through API',async({page})=>{
 await page.goto(portal);await expect(page.getByRole('heading',{name:'Canal de quejas y reclamos'})).toBeVisible();await page.getByRole('link',{name:'Ver registro de demostración'}).click();
 await expect(page.getByLabel('Sede de prueba')).toBeVisible();await page.getByLabel('Sede de prueba').selectOption({label:'Sede de demostración'});await expect(page.getByText('14 categorías disponibles.')).toBeVisible();await expect(page.getByRole('button',{name:/Continuar con verificación/})).toBeDisabled();
 const findings=await new AxeBuilder({page}).withTags(['wcag2a','wcag2aa','wcag21a','wcag21aa']).analyze();expect(findings.violations.filter(v=>v.impact==='critical'||v.impact==='serious')).toEqual([]);
});
test('backoffice has explicit synthetic navigation and no login form',async({page})=>{
 await page.goto(backoffice);await page.getByRole('link',{name:'Bandeja de ejemplo'}).click();await expect(page.getByRole('table',{name:'Reclamos ficticios'})).toBeVisible();await page.getByRole('link',{name:'Acceso institucional'}).click();await expect(page.getByText(/No se solicitan credenciales/)).toBeVisible();
});
test('mobile viewport and focus',async({page})=>{await page.setViewportSize({width:320,height:700});await page.goto(portal);await page.keyboard.press('Tab');await expect(page.getByRole('link',{name:'Saltar al contenido'})).toBeFocused();expect(await page.evaluate(()=>document.documentElement.scrollWidth<=window.innerWidth)).toBe(true);});
test('public API no-store and contract projection',async({request})=>{const response=await request.get(`${portal}/api/v1/public/catalogs`);expect(response.status()).toBe(200);expect(response.headers()['cache-control']).toBe('no-store');expect(response.headers()['x-correlation-id']).toMatch(/^[0-9a-f-]{36}$/);const data=await response.json();expect(data.categories).toHaveLength(14);expect(Object.keys(data.categories[0]).sort()).toEqual(['code','id','name']);});
