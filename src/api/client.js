export const API_BASE_URL = import.meta.env.VITE_API_URL || 'http://localhost:8080'

// The API returns upload paths like "/uploads/books/2/cover.jpg"; they live on the API host, not the frontend's.
export function assetUrl(path) {
  return typeof path === 'string' && path.startsWith('/') ? `${API_BASE_URL}${path}` : path
}

// Retry-After in seconds (the API sends whole seconds); undefined when absent or not a number.
export function retryAfterSeconds(res) {
  const n = Number(res.headers?.get?.('Retry-After'))
  return Number.isFinite(n) && n >= 0 && res.headers.get('Retry-After') !== '' ? n : undefined
}

// Shown when the API gives no message of its own (network down, the host's HTML error page, a crash).
export const NETWORK_ERROR = 'Could not connect to the server. Please check your internet connection and try again.'
export const UNAVAILABLE_ERROR = 'This service is temporarily unavailable. Please try again in a few minutes.'

export function errorMessage(status, data) {
  if (data?.error?.message) return data.error.message
  if (status === 401) return 'Please log in again to continue.'
  if (status === 403) return 'You do not have permission to do this.'
  if (status === 413) return 'The file is too large to upload.'
  if (status === 429) return 'Too many attempts. Please wait a moment and try again.'
  if (status === 404 || status >= 500) return UNAVAILABLE_ERROR
  return 'Your request could not be completed. Please try again.'
}

async function send(url, options) {
  let res
  try {
    res = await fetch(url, options)
  } catch {
    throw Object.assign(new Error(NETWORK_ERROR), { status: 0, code: 'network_error' })
  }
  const data = await res.json().catch(() => null)
  // A 200 that is not JSON is a web page answering in place of the API (wrong /api routing on the host).
  if (res.ok && data === null) {
    throw Object.assign(new Error(UNAVAILABLE_ERROR), { status: res.status, code: 'bad_response' })
  }
  if (!res.ok) {
    // `fields` carries per-field validation messages (e.g. "address.pincode").
    throw Object.assign(new Error(errorMessage(res.status, data)), { fields: data?.error?.fields, status: res.status, code: data?.error?.code, retryAfter: retryAfterSeconds(res) })
  }
  return data
}

export async function apiRequest(path, { method = 'GET', body, token } = {}) {
  const headers = { 'Content-Type': 'application/json' }
  if (token) headers.Authorization = `Bearer ${token}`

  return send(`${API_BASE_URL}${path}`, {
    method,
    headers,
    body: body ? JSON.stringify(body) : undefined,
  })
}

export async function apiRequestFile(path, token, file, filename) {
  const formData = new FormData()
  if (filename) formData.append('file', file, filename)
  else formData.append('file', file)
  const headers = {}
  if (token) headers.Authorization = `Bearer ${token}`
  return send(`${API_BASE_URL}${path}`, { method: 'POST', headers, body: formData })
}
