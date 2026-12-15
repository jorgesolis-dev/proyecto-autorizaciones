import createClient from 'openapi-fetch';
import type { Client } from 'openapi-fetch';
import type { paths, Problem } from '@nexo/contracts';
export function makeApiClient(prefix = '/api/v1', csrf?: () => string | undefined): Client<paths> {
  const client = createClient<paths>({ baseUrl: prefix, credentials: 'same-origin' });
  client.use({ onRequest({ request }) {
    const token = csrf?.();
    if (token && !['GET','HEAD','OPTIONS'].includes(request.method)) request.headers.set('X-CSRF-Token',token);
    return request;
  }});
  return client;
}
export class ApiError extends Error {
  constructor(public readonly problem: Problem) { super(problem.title); }
}
