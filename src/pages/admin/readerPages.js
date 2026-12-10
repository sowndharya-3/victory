// Turns the full book PDF into the secure reader's page images in the admin's browser and uploads them one by one,
// so the host needs no PDF tools and the full PDF never has to be stored on it. Same resolution as the server
// renderer (110 dpi JPEG). pdf.js is loaded only when an admin uses this.
const DPI = 110
const MAX_SIDE_PX = 3000 // the server refuses images over 5 MB; real book pages at 110 dpi are ~900 x 1300 px

export async function loadPdf(file) {
  const pdfjs = await import('pdfjs-dist')
  pdfjs.GlobalWorkerOptions.workerSrc = (await import('pdfjs-dist/build/pdf.worker.min.mjs?url')).default
  return pdfjs.getDocument({ data: await file.arrayBuffer(), isEvalSupported: false }).promise
}

export async function renderPage(pdf, pageNumber) {
  const page = await pdf.getPage(pageNumber)
  const base = page.getViewport({ scale: 1 })
  const scale = Math.min(DPI / 72, MAX_SIDE_PX / Math.max(base.width, base.height))
  const viewport = page.getViewport({ scale })
  const canvas = document.createElement('canvas')
  canvas.width = Math.ceil(viewport.width)
  canvas.height = Math.ceil(viewport.height)
  const ctx = canvas.getContext('2d')
  ctx.fillStyle = '#fff'
  ctx.fillRect(0, 0, canvas.width, canvas.height)
  await page.render({ canvasContext: ctx, viewport }).promise
  page.cleanup()
  const blob = await new Promise((resolve) => canvas.toBlob(resolve, 'image/jpeg', 0.85))
  canvas.width = canvas.height = 0
  if (!blob) throw new Error(`Page ${pageNumber} could not be prepared`)
  return blob
}

// Renders and uploads pages 1..N in order, then commits them. Page 1 starts a fresh upload on the server, so a
// failed run is simply started again; the book's current reader pages stay until the commit succeeds.
export async function publishReaderPages(file, { upload, commit, onProgress, load = loadPdf, render = renderPage }) {
  const pdf = await load(file)
  try {
    const count = pdf.numPages
    for (let n = 1; n <= count; n++) {
      onProgress?.(n, count)
      await upload(n, await render(pdf, n))
    }
    await commit(count)
    return count
  } finally {
    pdf.destroy?.()
  }
}
