import { HTTPException } from 'hono/http-exception';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { createApp } from './app.ts';

afterEach(() => {
  vi.restoreAllMocks();
});

describe('API', () => {
  it('reports healthy with secure headers', async () => {
    const response = await createApp().request('/health');
    expect(response.status).toBe(200);
    expect(await response.json()).toEqual({ status: 'ok' });
    expect(response.headers.get('x-content-type-options')).toBe('nosniff');
  });

  it('answers unknown routes without detail', async () => {
    const response = await createApp().request('/missing');
    expect(response.status).toBe(404);
    expect(await response.json()).toEqual({ error: 'not_found' });
  });

  it('keeps the status of a deliberate refusal but not its message', async () => {
    const app = createApp();
    app.get('/private', () => {
      throw new HTTPException(401, { message: 'private detail' });
    });

    const response = await app.request('/private');

    expect(response.status).toBe(401);
    expect(await response.json()).toEqual({ error: 'request_refused' });
  });

  it('neither returns nor logs an error message', async () => {
    const log = vi.spyOn(console, 'error').mockImplementation(() => undefined);
    const app = createApp();
    app.get('/fails', () => {
      throw new TypeError('private detail');
    });

    const response = await app.request('/fails');

    expect(response.status).toBe(500);
    expect(await response.json()).toEqual({ error: 'internal_error' });
    expect(log.mock.calls).toEqual([['{"event":"unhandled_error","type":"TypeError"}']]);
  });
});
