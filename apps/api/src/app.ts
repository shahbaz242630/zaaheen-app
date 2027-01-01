import { Hono } from 'hono';
import { HTTPException } from 'hono/http-exception';
import { secureHeaders } from 'hono/secure-headers';

export function createApp(): Hono {
  const app = new Hono();

  app.use(secureHeaders());

  app.get('/health', (context) => context.json({ status: 'ok' }));

  app.notFound((context) => context.json({ error: 'not_found' }, 404));

  app.onError((error, context) => {
    // Deliberate refusals (401, 413 and so on) keep their status, without their message.
    if (error instanceof HTTPException) return context.json({ error: 'request_refused' }, error.status);

    // Only the error's type is logged: a message can hold a user's own data.
    console.error(JSON.stringify({ event: 'unhandled_error', type: error.name }));
    return context.json({ error: 'internal_error' }, 500);
  });

  return app;
}
