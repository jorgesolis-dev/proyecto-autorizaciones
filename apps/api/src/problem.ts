import { ArgumentsHost, Catch, ExceptionFilter, HttpException } from '@nestjs/common';
import type { Request, Response } from 'express';
import type { Problem } from '@nexo/contracts';
@Catch()
export class ProblemFilter implements ExceptionFilter {
  catch(error: unknown, host: ArgumentsHost) {
    const ctx=host.switchToHttp(); const req=ctx.getRequest<Request>(); const res=ctx.getResponse<Response>();
    const status=error instanceof HttpException?error.getStatus():500;
    const known:Record<number,[string,string]>={400:['VALIDATION_ERROR','Solicitud inválida'],401:['AUTH_REQUIRED','Autenticación requerida'],403:['FORBIDDEN','Acceso denegado'],404:['RESOURCE_NOT_FOUND','Recurso no disponible'],413:['PAYLOAD_TOO_LARGE','Solicitud demasiado grande'],415:['UNSUPPORTED_MEDIA_TYPE','Formato no admitido'],429:['RATE_LIMITED','Demasiadas solicitudes'],503:['SERVICE_UNAVAILABLE','Servicio temporalmente no disponible']};
    const [code,title]=known[status]??['INTERNAL_ERROR','No se pudo completar la operación'];
    const correlationId=String(res.getHeader('X-Correlation-Id'));
    if(status>=500) console.error(JSON.stringify({level:'error',status,correlationId,method:req.method}));
    const payload:Problem={type:`urn:reclamos:problem:${code.toLowerCase().replaceAll('_','-')}`,title,status,code,correlationId};
    res.status(status).type('application/problem+json').json(payload);
  }
}
