import { publishReaderPages } from './readerPages'

const fakePdf = (numPages) => ({ numPages, destroy: vi.fn() })

test('renders and uploads every page in order, then commits the page count', async () => {
  const pdf = fakePdf(3)
  const calls = []
  const count = await publishReaderPages('file', {
    load: async () => pdf,
    render: async (_pdf, n) => `jpeg-${n}`,
    upload: async (n, blob) => calls.push(['upload', n, blob]),
    commit: async (n) => calls.push(['commit', n]),
    onProgress: (n, total) => calls.push(['progress', n, total]),
  })
  expect(count).toBe(3)
  expect(calls).toEqual([
    ['progress', 1, 3], ['upload', 1, 'jpeg-1'],
    ['progress', 2, 3], ['upload', 2, 'jpeg-2'],
    ['progress', 3, 3], ['upload', 3, 'jpeg-3'],
    ['commit', 3],
  ])
  expect(pdf.destroy).toHaveBeenCalled()
})

test('a failed upload stops before commit, so the current reader pages stay', async () => {
  const pdf = fakePdf(3)
  const commit = vi.fn()
  await expect(publishReaderPages('file', {
    load: async () => pdf,
    render: async () => 'jpeg',
    upload: async (n) => { if (n === 2) throw new Error('Too many attempts') },
    commit,
  })).rejects.toThrow('Too many attempts')
  expect(commit).not.toHaveBeenCalled()
  expect(pdf.destroy).toHaveBeenCalled()
})
