import {ClosureController} from './closure.js';
import {CommunicationsController} from './communications.js';
import {AssignmentsController} from './assignments.js';
import {EvidenceController} from './evidence.js';
import {OperationalSlaController} from './operational-sla.js';
import {ClassificationController} from './classification.js';
import {IntakeController} from './intake.js';
import {ExternalController,ExternalService} from './external.js';
import {ComplaintsController} from './complaints.js';
import { IdentityController, IdentityService } from './identity.js';
import { Controller, Get, Module, ServiceUnavailableException } from '@nestjs/common';
import { DatabaseService, CatalogService } from '@nexo/backend';
@Controller('health')
class HealthController {
  constructor(private readonly db:DatabaseService) {}
  @Get('live') live(){return {status:'ok'};}
  @Get('ready') async ready(){if(!await this.db.ready())throw new ServiceUnavailableException();return {status:'ok'};}
}
@Controller('api/v1/public')
class PublicController {
  constructor(private readonly catalogs:CatalogService){}
  @Get('catalogs') async list(){try{return await this.catalogs.list();}catch{throw new ServiceUnavailableException();}}
}
@Module({controllers:[HealthController,PublicController,IdentityController,ExternalController,ComplaintsController,IntakeController,ClassificationController,AssignmentsController,EvidenceController,OperationalSlaController,CommunicationsController,ClosureController],providers:[DatabaseService,CatalogService,IdentityService,ExternalService]})
export class AppModule {}
