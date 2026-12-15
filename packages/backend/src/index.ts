import { Injectable, OnModuleDestroy } from '@nestjs/common';
import { createDatabase } from '@nexo/database';
import type { PrismaClient } from '@nexo/database';
import type { PublicCatalog } from '@nexo/contracts';
@Injectable()
export class DatabaseService implements OnModuleDestroy {
  readonly client: PrismaClient = createDatabase();
  async ready(): Promise<boolean> { try { await this.client.$queryRaw`SELECT 1`; return true; } catch { return false; } }
  async onModuleDestroy() { await this.client.$disconnect(); }
}
@Injectable()
export class CatalogService {
  constructor(private readonly db: DatabaseService) {}
  async list(): Promise<PublicCatalog> {
    const [sites,services,categories] = await this.db.client.$transaction([
      this.db.client.site.findMany({where:{active:true},select:{id:true,code:true,name:true},orderBy:{name:'asc'}}),
      this.db.client.service.findMany({where:{active:true,relSite1:{active:true}},select:{id:true,siteId:true,code:true,name:true},orderBy:{name:'asc'}}),
      this.db.client.category.findMany({where:{active:true},select:{id:true,code:true,name:true},orderBy:{name:'asc'}})
    ]);
    return {sites,services,categories,privacyNoticeVersion:'DEMO-NO-REAL-DATA',privacyNoticeUrl:'/privacidad',urgentNotice:'No es un canal de urgencias. Si necesitás atención inmediata, recurrí al servicio de emergencias correspondiente.',maxAttachments:5,maxAttachmentBytes:10*1024*1024};
  }
}
export * from './security-core.js';
export * from './audit.js';
export * from './complaint-policy.js';
export * from './receipt-core.js';
export * from './receipt-storage.js';
export * from './clam.js';

export * from './intake-core.js';

export * from './operations-core.js';
export * from './communications-core.js';

export * from './closure-core.js';
