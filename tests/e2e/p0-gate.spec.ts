import {test,expect} from '@playwright/test';
import AxeBuilder from '@axe-core/playwright';
const id='00000000-0000-4000-8000-000000000000';
test('anonymous reads cannot disclose any internal resource',async({request})=>{
 const base='http://localhost:5174/api/v1/internal';
 for(const path of ['/complaints','/complaints/'+id,'/complaints/'+id+'/assignments','/complaints/'+id+'/reports','/complaints/'+id+'/notes','/complaints/'+id+'/messages','/complaints/'+id+'/response-versions','/complaints/'+id+'/closure-proposals','/complaints/'+id+'/representations','/complaints/'+id+'/attachments','/complaints/'+id+'/sla-objectives','/alerts','/response-versions/'+id+'/approvals','/closure-proposals/'+id+'/approvals']){
  const r=await request.get(base+path);expect([401,403],path).toContain(r.status());expect(r.headers()['cache-control']).toBe('no-store');
  const body=await r.json();expect(body.items).toBeUndefined();expect(body.claimant).toBeUndefined();
 }
});
test('public tracking without session discloses no case or attachment',async({request})=>{
 const base='http://localhost:5173/api/v1/public';
 for(const path of ['/complaints/DEMOAAAA234567AB','/attachments/'+id+'/download'])expect((await request.get(base+path)).status()).toBe(401);
});
for(const url of ['http://localhost:5173/seguimiento','http://localhost:5173/privacidad','http://localhost:5174/bandeja']){
 test('P0 anonymous accessibility and mobile reflow: '+url,async({page})=>{
  await page.setViewportSize({width:320,height:720});await page.goto(url);await expect(page.locator('h1')).toBeVisible();
  expect(await page.evaluate(()=>document.documentElement.scrollWidth<=innerWidth)).toBe(true);
  await page.keyboard.press('Tab');await expect(page.getByRole('link',{name:'Saltar al contenido'})).toBeFocused();
  const result=await new AxeBuilder({page}).withTags(['wcag2a','wcag2aa','wcag21a','wcag21aa','wcag22aa']).analyze();expect(result.violations.filter(v=>v.impact==='critical'||v.impact==='serious')).toEqual([]);
 });
}
