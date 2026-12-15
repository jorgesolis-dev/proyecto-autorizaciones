import 'reflect-metadata';
import { NestFactory } from '@nestjs/core';
import type { NestExpressApplication } from '@nestjs/platform-express';
import { ValidationPipe } from '@nestjs/common';
import { randomUUID } from 'node:crypto';
import type { Request, Response, NextFunction } from 'express';
import helmet from 'helmet';
import { rateLimit } from 'express-rate-limit';
import { readPort, assertDevelopmentOnly } from '@nexo/config';
import { AppModule } from './app.module.js';
import { ProblemFilter } from './problem.js';
async function bootstrap(){
  assertDevelopmentOnly(process.env.NEXO_ENV);
  const app=await NestFactory.create<NestExpressApplication>(AppModule,{logger:['error','warn'],bodyParser:false});
  app.enableShutdownHooks();
  app.use((req:Request,res:Response,next:NextFunction)=>{
    res.setHeader('X-Correlation-Id',randomUUID());res.setHeader('Cache-Control','no-store');
    // All current endpoints are read-only. Reject cross-origin state changes even on unknown paths.
    if(!['GET','HEAD','OPTIONS'].includes(req.method)){
      const allowed=(process.env.ALLOWED_ORIGINS??'').split(',').map(x=>x.trim()).filter(Boolean);
      if(!req.headers.origin || !allowed.includes(req.headers.origin)){
        res.status(403).type('application/problem+json').json({type:'urn:reclamos:problem:forbidden',title:'Acceso denegado',status:403,code:'FORBIDDEN',correlationId:res.getHeader('X-Correlation-Id')});return;
      }
    }
    next();
  });
  app.use(helmet());
  app.use('/api/v1',rateLimit({windowMs:60_000,limit:120,standardHeaders:'draft-7',legacyHeaders:false,handler:(_req,res)=>{res.setHeader('Retry-After','60');res.status(429).type('application/problem+json').json({type:'urn:reclamos:problem:rate-limited',title:'Demasiadas solicitudes',status:429,code:'RATE_LIMITED',correlationId:res.getHeader('X-Correlation-Id')});}}));
  app.useBodyParser('json',{limit:'64kb'});app.useGlobalPipes(new ValidationPipe({transform:true,whitelist:true,forbidNonWhitelisted:true,forbidUnknownValues:true}));app.useGlobalFilters(new ProblemFilter());
  await app.listen(readPort(process.env.API_PORT,3000),'0.0.0.0');
}
bootstrap().catch(()=>{console.error('API startup failed; verify configuration');process.exitCode=1;});
