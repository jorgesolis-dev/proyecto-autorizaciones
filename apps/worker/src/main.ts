import 'reflect-metadata';
import { Controller, Get, Module, ServiceUnavailableException } from '@nestjs/common';
import { NestFactory } from '@nestjs/core';
import { DatabaseService } from '@nexo/backend';
import { JobProcessor } from './jobs.js';
import { assertDevelopmentOnly, readPort } from '@nexo/config';
@Controller('health')
class Health {constructor(private readonly db:DatabaseService,private readonly jobs:JobProcessor){} @Get('live') live(){return {status:'ok',mode:'persistent-worker'};} @Get('ready') async ready(){if(!await this.db.ready()||!this.jobs.ready())throw new ServiceUnavailableException();return {status:'ok'};}}
@Module({controllers:[Health],providers:[DatabaseService,JobProcessor]})class WorkerModule{}
async function main(){assertDevelopmentOnly(process.env.NEXO_ENV);const app=await NestFactory.create(WorkerModule,{logger:['error','warn']});app.enableShutdownHooks();await app.listen(readPort(process.env.WORKER_PORT,3001),'0.0.0.0');}
// Only known handlers are executed; failed jobs remain visible in PostgreSQL.
main().catch(()=>{console.error('Worker startup failed');process.exitCode=1;});
