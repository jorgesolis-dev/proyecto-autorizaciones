import {test,expect} from '@playwright/test';
import {createHmac} from 'node:crypto';
function decodeBase32(raw:string){let bits=0,value=0;const bytes:number[]=[];for(const c of raw.toUpperCase().replace(/[^A-Z2-7]/g,'')){const x='ABCDEFGHIJKLMNOPQRSTUVWXYZ234567'.indexOf(c);value=(value<<5)|x;bits+=5;if(bits>=8){bits-=8;bytes.push((value>>bits)&255);}}return Buffer.from(bytes);}
function totp(secret:string){const counter=Buffer.alloc(8);counter.writeBigUInt64BE(BigInt(Math.floor(Date.now()/30000)));const h=createHmac('sha1',decodeBase32(secret)).update(counter).digest();return ((h.readUInt32BE(h[h.length-1]!&15)&0x7fffffff)%1000000).toString().padStart(6,'0');}
const base='http://localhost:5174',auth=base+'/api/v1/internal/auth';
test('fresh Keycloak realm enrolls TOTP, creates secure session and revokes on logout',async({page,context})=>{
 test.setTimeout(120_000);
 await page.goto(base);await page.getByRole('link',{name:'Iniciar sesión institucional'}).click();
 await page.locator('#username').fill('operador');await page.locator('#password').fill('LocalDemo-Only-2026!');await page.locator('#kc-login').click();
 // First login only, manual enrollment mode exposes the synthetic base32 key.
 await page.locator('#mode-manual').click();const key=(await page.locator('#kc-totp-secret-key').innerText()).trim();expect(key.length).toBeGreaterThan(8);
 await page.locator('#totp').fill(totp(key));await page.locator('#userLabel').fill('Integration test device');await page.locator('input[type=submit],button[type=submit]').first().click();
 await expect(page.getByRole('heading',{name:'Sesión institucional activa'})).toBeVisible({timeout:30_000});
 const cookie=(await context.cookies(base)).find(c=>c.name==='__Host-internal');expect(cookie).toMatchObject({httpOnly:true,secure:true,sameSite:'Lax',path:'/'});
 const res=await context.request.get(auth+'/session');expect(res.status()).toBe(200);const session=await res.json();expect(session.roles).toEqual(['OPERADOR']);expect(session.permissions).toContain('complaints.read');expect(session.siteIds).toHaveLength(1);
 const queue=await context.request.get(base+'/api/v1/internal/complaints');expect(queue.status()).toBe(200);const list=await queue.json();expect(list.items.map((x:{number:string})=>x.number)).toEqual(['DEMOAAAA234567AB']);const item=list.items[0];expect(item.claimant).toBeUndefined();const detail=await context.request.get(base+'/api/v1/internal/complaints/'+item.id);expect(detail.status()).toBe(200);expect((await detail.json()).claimant.document).toBeUndefined();const hidden=await context.request.get(base+'/api/v1/internal/complaints?number=DEMOBBBB234567AB');expect((await hidden.json()).items).toEqual([]);const reviewHeaders={Origin:base,'X-CSRF-Token':session.csrfToken,'X-Expected-Version':String(item.version),'Idempotency-Key':'review-integration-0001'};const command=base+'/api/v1/internal/complaints/'+item.id+'/review';expect((await context.request.post(command,{headers:reviewHeaders})).status()).toBe(200);expect((await context.request.post(command,{headers:reviewHeaders})).status()).toBe(200);expect((await context.request.post(command,{headers:{...reviewHeaders,'Idempotency-Key':'review-integration-0002'}})).status()).toBe(409);
 const denied=await context.request.post(auth+'/logout',{headers:{Origin:base,'X-CSRF-Token':'wrong'}});expect(denied.status()).toBe(403);
 await page.getByRole('button',{name:'Cerrar sesión'}).first().click();await expect(page.getByRole('link',{name:'Iniciar sesión institucional'})).toBeVisible();expect((await context.request.get(auth+'/session')).status()).toBe(401);
 // Stolen/replayed old cookie must fail server-side, not merely be removed in UI.
 expect((await context.request.get(auth+'/session',{headers:{Cookie:`__Host-internal=${cookie!.value}`}})).status()).toBe(401);
});
