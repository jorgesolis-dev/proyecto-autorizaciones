import 'reflect-metadata';
import { Controller, Get, Module, ServiceUnavailableException } from '@nestjs/common';
import { NestFactory } from '@nestjs/core';
import { DatabaseService } from '@nexo/backend';
import { assertDevelopmentOnly, readPort } from '@nexo/config';
@Controller('health')
class Health {constructor(private readonly db:DatabaseService){} @Get('live') live(){return {status:'ok',mode:'foundation'};} @Get('ready') async ready(){if(!await this.db.ready())throw new ServiceUnavailableException();return {status:'ok'};}}
@Module({controllers:[Health],providers:[DatabaseService]})class WorkerModule{}
async function main(){assertDevelopmentOnly(process.env.NEXO_ENV);const app=await NestFactory.create(WorkerModule,{logger:['error','warn']});app.enableShutdownHooks();await app.listen(readPort(process.env.WORKER_PORT,3001),'0.0.0.0');}
// Sprint 2 will install the outbox processor. Do not claim or acknowledge jobs yet.
main().catch(()=>{console.error('Worker startup failed');process.exitCode=1;});
