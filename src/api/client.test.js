import { apiRequest } from './client'

function mockFetch(responseBody, ok = true, status = 200) {
  global.fetch = vi.fn(() =>
    Promise.resolve({
      ok,
      status,
      json: () => Promise.resolve(responseBody),
    })
  )
}

afterEach(() => {
  vi.restoreAllMocks()
})

test('apiRequest resolves with parsed JSON on success', async () => {
  mockFetch({ token: 'abc123' })
  const result = await apiRequest('/api/auth/login', { method: 'POST', body: { email: 'a@b.com', password: 'x' } })
  expect(result).toEqual({ token: 'abc123' })
})

test('apiRequest throws the backend error message on failure', async () => {
  mockFetch({ error: { code: 'invalid_credentials', message: 'Invalid email or password' } }, false, 401)
  await expect(apiRequest('/api/auth/login', { method: 'POST', body: {} })).rejects.toThrow('Invalid email or password')
})

test('apiRequest attaches backend validation fields to the thrown error', async () => {
  mockFetch({ error: { code: 'validation_error', message: 'Validation failed', fields: { 'address.pincode': 'Invalid' } } }, false, 400)
  await expect(apiRequest('/api/orders', { method: 'POST', body: {} })).rejects.toMatchObject({
    message: 'Validation failed',
    fields: { 'address.pincode': 'Invalid' },
  })
})

test('apiRequest sends Authorization header when token is provided', async () => {
  mockFetch({ role: 'customer' })
  await apiRequest('/api/me', { token: 'my-token' })
  const [, options] = global.fetch.mock.calls[0]
  expect(options.headers.Authorization).toBe('Bearer my-token')
})

test('network failure gives a connection message, not "Request failed"', async () => {
  global.fetch = vi.fn(() => Promise.reject(new TypeError('Failed to fetch')))
  await expect(apiRequest('/api/books')).rejects.toMatchObject({ status: 0, code: 'network_error', message: expect.stringMatching(/Could not connect/) })
})

test("the host's HTML 404 page (API not connected) gives an unavailable message", async () => {
  global.fetch = vi.fn(() => Promise.resolve({ ok: false, status: 404, json: () => Promise.reject(new SyntaxError('HTML')) }))
  await expect(apiRequest('/api/books')).rejects.toThrow(/temporarily unavailable/)
})

test('a 200 HTML page in place of JSON is an error, not empty data', async () => {
  global.fetch = vi.fn(() => Promise.resolve({ ok: true, status: 200, json: () => Promise.reject(new SyntaxError('HTML')) }))
  await expect(apiRequest('/api/books')).rejects.toMatchObject({ code: 'bad_response' })
})

test('server errors without a message get a friendly message', async () => {
  mockFetch({}, false, 500)
  await expect(apiRequest('/api/books')).rejects.toThrow(/temporarily unavailable/)
  mockFetch({}, false, 429)
  await expect(apiRequest('/api/books')).rejects.toThrow(/Too many attempts/)
})
