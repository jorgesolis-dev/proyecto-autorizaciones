import {test,expect} from '@playwright/test';
import AxeBuilder from '@axe-core/playwright';
import {createHmac,randomUUID} from 'node:crypto';
function decodeBase32(raw:string){let bits=0,value=0;const bytes:number[]=[];for(const c of raw.toUpperCase().replace(/[^A-Z2-7]/g,'')){const x='ABCDEFGHIJKLMNOPQRSTUVWXYZ234567'.indexOf(c);value=(value<<5)|x;bits+=5;if(bits>=8){bits-=8;bytes.push((value>>bits)&255);}}return Buffer.from(bytes);}
function totp(secret:string){const counter=Buffer.alloc(8);counter.writeBigUInt64BE(BigInt(Math.floor(Date.now()/30000)));const h=createHmac('sha1',decodeBase32(secret)).update(counter).digest();return ((h.readUInt32BE(h[h.length-1]!&15)&0x7fffffff)%1000000).toString().padStart(6,'0');}
const base='http://localhost:5174',auth=base+'/api/v1/internal/auth';
test('fresh Keycloak realm enrolls TOTP, creates secure session and revokes on logout',async({page,context})=>{
 test.setTimeout(180_000);
 await page.goto(base);await page.getByRole('link',{name:'Iniciar sesión institucional'}).click();
 await page.locator('#username').fill('operador');await page.locator('#password').fill('LocalDemo-Only-2026!');await page.locator('#kc-login').click();
 // First login only, manual enrollment mode exposes the synthetic base32 key.
 await page.locator('#mode-manual').click();const key=(await page.locator('#kc-totp-secret-key').innerText()).trim();expect(key.length).toBeGreaterThan(8);
 const isCallback=(response:import('@playwright/test').Response)=>{const url=new URL(response.url());return url.origin===base&&url.pathname==='/api/v1/internal/auth/callback';};
 const enrolledAt=Math.floor(Date.now()/30000);await page.locator('#totp').fill(totp(key));await page.locator('#userLabel').fill('Integration test device');
 const callback=page.waitForResponse(isCallback,{timeout:30_000});await page.locator('input[type=submit],button[type=submit]').first().click();expect((await callback).status(),'OIDC enrollment callback must create a session').toBe(302);
 await expect(page.getByRole('heading',{name:'Sesión institucional activa'})).toBeVisible({timeout:30_000});
 // Authenticated landing: same WCAG tags and severity threshold as the anonymous gate.
 await page.setViewportSize({width:320,height:720});
 expect(await page.evaluate(()=>document.documentElement.scrollWidth<=innerWidth)).toBe(true);
 const accessibility=await new AxeBuilder({page}).withTags(['wcag2a','wcag2aa','wcag21a','wcag21aa','wcag22aa']).analyze();
 expect(accessibility.violations.filter(v=>v.impact==='critical'||v.impact==='serious')).toEqual([]);
 await page.setViewportSize({width:1280,height:720});
 const cookie=(await context.cookies(base)).find(c=>c.name==='__Host-internal');expect(cookie).toMatchObject({httpOnly:true,secure:true,sameSite:'Lax',path:'/'});
 const res=await context.request.get(auth+'/session');expect(res.status()).toBe(200);const session=await res.json();expect(session.roles).toEqual(['OPERADOR']);expect(session.permissions).toContain('complaints.read');expect(session.siteIds).toHaveLength(1);
 const queue=await context.request.get(base+'/api/v1/internal/complaints?number=DEMOAAAA234567AB');expect(queue.status()).toBe(200);const list=await queue.json();expect(list.items.map((x:{number:string})=>x.number)).toEqual(['DEMOAAAA234567AB']);const item=list.items[0];expect(item.claimant).toBeUndefined();const detail=await context.request.get(base+'/api/v1/internal/complaints/'+item.id);expect(detail.status()).toBe(200);expect((await detail.json()).claimant.document).toBeUndefined();const hidden=await context.request.get(base+'/api/v1/internal/complaints?number=DEMOBBBB234567AB');expect((await hidden.json()).items).toEqual([]);await page.goto(base+'/bandeja');await expect(page.getByRole('heading',{name:'Bandeja de reclamos'})).toBeVisible();
 const caseLink=page.getByRole('link',{name:'DEMOAAAA234567AB',exact:true});await expect(caseLink).toBeVisible();
 await page.setViewportSize({width:320,height:720});
 const checkScreen=async()=>{const geometry=await page.evaluate(()=>({viewport:innerWidth,document:document.documentElement.scrollWidth,overflow:Array.from(document.querySelectorAll('main *')).filter(el=>!el.closest('.table-wrap')&&el.getBoundingClientRect().right>innerWidth+1).slice(0,15).map(el=>({tag:el.tagName,right:Math.round(el.getBoundingClientRect().right),width:Math.round(el.getBoundingClientRect().width)}))}));expect(geometry.document,JSON.stringify(geometry)).toBeLessThanOrEqual(geometry.viewport);const scan=await new AxeBuilder({page}).withTags(['wcag2a','wcag2aa','wcag21a','wcag21aa','wcag22aa']).analyze();expect(scan.violations.filter(v=>v.impact==='critical'||v.impact==='serious')).toEqual([]);};
 await checkScreen();await caseLink.focus();await expect(caseLink).toBeFocused();await page.keyboard.press('Enter');await expect(page.getByRole('heading',{name:'Reclamo DEMOAAAA234567AB'})).toBeVisible();
 await expect(page.getByRole('heading',{name:'Clasificación y riesgos'})).toBeVisible();await checkScreen();await page.setViewportSize({width:1280,height:720});
 const reviewHeaders={Origin:base,'X-CSRF-Token':session.csrfToken,'X-Expected-Version':String(item.version),'Idempotency-Key':'review-integration-0001'};const command=base+'/api/v1/internal/complaints/'+item.id+'/review';const concurrentReview=await Promise.all([context.request.post(command,{headers:reviewHeaders}),context.request.post(command,{headers:reviewHeaders})]);expect(concurrentReview.map(r=>r.status())).toEqual([200,200]);expect(await concurrentReview[0]!.json()).toEqual(await concurrentReview[1]!.json());expect((await context.request.post(command,{headers:{...reviewHeaders,'Idempotency-Key':'review-integration-0002'}})).status()).toBe(409);
 const fresh=await (await context.request.get(base+'/api/v1/internal/complaints/'+item.id)).json();const path=base+'/api/v1/internal/complaints/'+item.id+'/classifications',h={Origin:base,'X-CSRF-Token':session.csrfToken,'X-Expected-Version':String(fresh.summary.version),'Idempotency-Key':'class-integration-0001'},body={categoryId:fresh.summary.classification.categoryId,priority:'ALTA',sensitivity:'NORMAL',reason:'Prueba sintética de reclasificación'};const cc=await context.request.post(path,{headers:h,data:body});expect(cc.status()).toBe(201);const result=await cc.json();expect(result.reviewRevision).toBe(fresh.reviewRevision+1);expect((await context.request.post(path,{headers:h,data:body})).status()).toBe(201);expect((await context.request.post(path,{headers:{...h,'Idempotency-Key':'class-integration-0002'},data:body})).status()).toBe(409);const history=await (await context.request.get(path)).json();expect(history.items.filter((x:{endedAt:string|null})=>x.endedAt===null)).toHaveLength(1);
 const risk=await context.request.post(base+'/api/v1/internal/complaints/'+item.id+'/risks',{headers:{...h,'X-Expected-Version':String(result.version),'Idempotency-Key':randomUUID()},data:{flag:'RIESGO_ACTUAL',reason:'Riesgo ficticio para verificar escalamiento'}});expect(risk.status()).toBe(201);expect((await context.request.get(base+'/api/v1/internal/complaints/'+item.id)).status()).toBe(404);
 // A stale case ID must not allow specialized reads after sensitivity changes.
 for(const resource of ['assignments','reports','notes','messages','response-versions','closure-proposals','representations','attachments','sla-objectives']){
  const deniedResource=await context.request.get(base+'/api/v1/internal/complaints/'+item.id+'/'+resource);
  expect([403,404],resource).toContain(deniedResource.status());expect(deniedResource.headers()['cache-control']).toBe('no-store');
  const body=await deniedResource.json();expect(body.items).toBeUndefined();expect(body.claimant).toBeUndefined();
 }
 
 const denied=await context.request.post(auth+'/logout',{headers:{Origin:base,'X-CSRF-Token':'wrong'}});expect(denied.status()).toBe(403);
 await page.getByRole('button',{name:'Cerrar sesión'}).first().click();await expect(page.getByRole('link',{name:'Iniciar sesión institucional'})).toBeVisible();expect((await context.request.get(auth+'/session')).status()).toBe(401);
 // Stolen/replayed old cookie must fail server-side, not merely be removed in UI.
 expect((await context.request.get(auth+'/session',{headers:{Cookie:`__Host-internal=${cookie!.value}`}})).status()).toBe(401);
 // Fresh authentication after enrollment: password + OTP, never reuse an SSO cookie alone.
 await page.getByRole('link',{name:'Iniciar sesión institucional'}).click();
 await page.locator('#username').fill('operador');await page.locator('#password').fill('LocalDemo-Only-2026!');await page.locator('#kc-login').click();
 await expect(page.locator('#otp')).toBeVisible();expect((await context.request.get(auth+'/session')).status()).toBe(401);
 const waitMs=Math.max(0,(enrolledAt+1)*30000+1000-Date.now());if(waitMs)await new Promise(resolve=>setTimeout(resolve,waitMs));
 const freshCallback=page.waitForResponse(isCallback,{timeout:30_000});await page.locator('#otp').fill(totp(key));await page.locator('input[type=submit],button[type=submit]').first().click();expect((await freshCallback).status(),'Fresh MFA callback').toBe(302);
 await expect(page.getByRole('heading',{name:'Sesión institucional activa'})).toBeVisible({timeout:30_000});
 const newSession=await context.request.get(auth+'/session');expect(newSession.status()).toBe(200);const newDto=await newSession.json();expect((await context.request.post(auth+'/logout',{headers:{Origin:base,'X-CSRF-Token':newDto.csrfToken}})).status()).toBe(204);
});
