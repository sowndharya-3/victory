import { useEffect, useState } from 'react'
import {
  fetchAdminBooks, createBook, updateBook, publishBook, unpublishBook, archiveBook,
  uploadBookFile, uploadPreviewPage, uploadReaderPage, commitReaderPages,
} from '../../api/books'
import { publishReaderPages } from './readerPages'

function AdminBooksPage() {
  const token = localStorage.getItem('vtee-admin-token')
  const [books, setBooks] = useState([])
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState('')
  const [busy, setBusy] = useState(false)
  const [showArchived, setShowArchived] = useState(false)
  const [title, setTitle] = useState('')
  const [onlinePrice, setOnlinePrice] = useState('')
  const [hardCopyPrice, setHardCopyPrice] = useState('')
  const [editingId, setEditingId] = useState(null)
  const [editTitle, setEditTitle] = useState('')
  const [editDescription, setEditDescription] = useState('')
  const [editCategory, setEditCategory] = useState('')
  const [editOnline, setEditOnline] = useState('')
  const [editHardcopy, setEditHardcopy] = useState('')
  const [fieldErrors, setFieldErrors] = useState({})
  const [readerProgress, setReaderProgress] = useState('')

  const load = async () => {
    setLoading(true)
    setError('')
    try {
      setBooks(await fetchAdminBooks(token))
    } catch (err) {
      setError(err.message)
    } finally {
      setLoading(false)
    }
  }

  useEffect(() => { load() }, [])

  const withBusy = async (fn) => {
    setBusy(true)
    setError('')
    try {
      await fn()
      await load()
    } catch (err) {
      setError(err.message)
    } finally {
      setBusy(false)
    }
  }

  const handleAdd = (e) => {
    e.preventDefault()
    withBusy(async () => {
      await createBook(token, { title, onlinePrice: Number(onlinePrice), hardcopyPrice: Number(hardCopyPrice) })
      setTitle('')
      setOnlinePrice('')
      setHardCopyPrice('')
    })
  }

  const startEdit = (book) => {
    setEditingId(book.id)
    setEditTitle(book.title)
    setEditDescription(book.description || '')
    setEditCategory(book.category || '')
    setEditOnline(book.onlinePrice ?? '')
    setEditHardcopy(book.hardcopyPrice ?? '')
    setFieldErrors({})
  }

  const handleSaveEdit = async (e) => {
    e.preventDefault()
    const errs = {}
    const book = books.find(b => b.id === editingId)
    for (const [key, v] of [['onlinePrice', editOnline], ['hardcopyPrice', editHardcopy]]) {
      const n = Number(v)
      if (String(v).trim() === '' ? book?.published : !(n >= 1)) errs[key] = 'Enter a price of at least 1'
    }
    setFieldErrors(errs)
    if (Object.keys(errs).length) return
    setBusy(true)
    setError('')
    try {
      const changes = { title: editTitle, description: editDescription, category: editCategory.trim() || null }
      if (String(editOnline).trim() !== '') changes.onlinePrice = String(editOnline).trim()
      if (String(editHardcopy).trim() !== '') changes.hardcopyPrice = String(editHardcopy).trim()
      await updateBook(token, editingId, changes)
      setEditingId(null)
      await load()
    } catch (err) {
      setFieldErrors(err.fields ?? {})
      setError(err.fields ? '' : err.message)
    } finally {
      setBusy(false)
    }
  }

  const handleFileChange = (book, kind) => (e) => {
    const file = e.target.files[0]
    if (!file) return
    withBusy(() => uploadBookFile(token, book.id, kind, file))
  }

  const handleReaderPdf = (book) => (e) => {
    const file = e.target.files[0]
    e.target.value = ''
    if (!file) return
    withBusy(async () => {
      try {
        const count = await publishReaderPages(file, {
          upload: (n, blob) => uploadReaderPage(token, book.id, n, blob),
          commit: (n) => commitReaderPages(token, book.id, n),
          onProgress: (n, total) => setReaderProgress(`Preparing reader pages for "${book.title}": page ${n} of ${total}… keep this tab open`),
        })
        setReaderProgress(`Reader ready: ${count} pages for "${book.title}".`)
      } catch (err) {
        setReaderProgress('')
        throw err
      }
    })
  }

  const handlePreviewChange = (book, pageNumber) => (e) => {
    const file = e.target.files[0]
    if (!file) return
    withBusy(() => uploadPreviewPage(token, book.id, pageNumber, file))
  }

  // ponytail: only show the full-page loader on first mount; reloading after a
  // mutation keeps the table mounted so React patches rows in place instead of
  // unmounting/remounting the whole page (which also detached in-flight DOM refs).
  if (loading && books.length === 0) return <div><h2>Books</h2><p>Loading…</p></div>

  return (
    <div>
      <h2>Books</h2>
      {error && <p className="form-error">{error}</p>}
      {readerProgress && <p className="form-success" role="status">{readerProgress}</p>}
      <form onSubmit={handleAdd}>
        <label htmlFor="new-title">Title</label>
        <input id="new-title" className="form-control" value={title} onChange={e => setTitle(e.target.value)} required />
        <label htmlFor="new-online-price">Online Price</label>
        <input id="new-online-price" type="number" className="form-control" value={onlinePrice} onChange={e => setOnlinePrice(e.target.value)} required />
        <label htmlFor="new-hardcopy-price">Hard Copy Price</label>
        <input id="new-hardcopy-price" type="number" className="form-control" value={hardCopyPrice} onChange={e => setHardCopyPrice(e.target.value)} required />
        <button type="submit" className="btn btn-primary" disabled={busy}>Add Book</button>
      </form>

      <label className="admin-check"><input type="checkbox" checked={showArchived} onChange={e => setShowArchived(e.target.checked)} /> Show archived</label>
      <div className="admin-table-wrap">
      <table>
        <thead>
          <tr><th>Title</th><th>Status</th><th>Files</th><th>Actions</th></tr>
        </thead>
        <tbody>
          {books.filter(b => showArchived || !b.archived).map(book => (
            <tr key={book.id}>
              <td>
                {editingId === book.id ? (
                  <form onSubmit={handleSaveEdit}>
                    <label htmlFor={`edit-title-${book.id}`}>Edit Title</label>
                    <input id={`edit-title-${book.id}`} className="form-control" value={editTitle} onChange={e => setEditTitle(e.target.value)} required />
                    <label htmlFor={`edit-description-${book.id}`}>Edit Description</label>
                    <textarea id={`edit-description-${book.id}`} className="form-control" rows={4} value={editDescription} onChange={e => setEditDescription(e.target.value)} />
                    {fieldErrors.title && <p className="form-error">{fieldErrors.title}</p>}
                    {fieldErrors.description && <p className="form-error">{fieldErrors.description}</p>}
                    <label htmlFor={`edit-category-${book.id}`}>Category</label>
                    <input id={`edit-category-${book.id}`} className="form-control" value={editCategory} onChange={e => setEditCategory(e.target.value)} />
                    {fieldErrors.category && <p className="form-error">{fieldErrors.category}</p>}
                    <label htmlFor={`edit-online-${book.id}`}>Edit Online Price</label>
                    <input id={`edit-online-${book.id}`} inputMode="decimal" className="form-control" value={editOnline} onChange={e => setEditOnline(e.target.value)} />
                    {fieldErrors.onlinePrice && <p className="form-error">{fieldErrors.onlinePrice}</p>}
                    <label htmlFor={`edit-hardcopy-${book.id}`}>Edit Hard Copy Price</label>
                    <input id={`edit-hardcopy-${book.id}`} inputMode="decimal" className="form-control" value={editHardcopy} onChange={e => setEditHardcopy(e.target.value)} />
                    {fieldErrors.hardcopyPrice && <p className="form-error">{fieldErrors.hardcopyPrice}</p>}
                    <button type="submit" disabled={busy}>Save Changes</button>
                    <button type="button" onClick={() => setEditingId(null)}>Cancel</button>
                  </form>
                ) : (
                  book.title
                )}
              </td>
              <td>{book.archived ? 'Archived' : book.published ? 'Published' : 'Unpublished'}</td>
              <td>
                <label>Cover {book.hasCover ? '✓' : ''}
                  <input type="file" accept="image/*" onChange={handleFileChange(book, 'cover')} disabled={busy} />
                </label>
                <label>Index {book.hasIndex ? '✓' : ''}
                  <input type="file" accept="image/*,application/pdf" onChange={handleFileChange(book, 'index')} disabled={busy} />
                </label>
                <label>Reader pages from PDF {book.readerPageCount ? `✓ ${book.readerPageCount} pages` : ''}
                  <input type="file" accept="application/pdf" onChange={handleReaderPdf(book)} disabled={busy} />
                </label>
                <label>Full PDF on server (only for hosts with PDF tools) {book.hasPdf ? '✓' : ''}
                  <input type="file" accept="application/pdf" onChange={handleFileChange(book, 'pdf')} disabled={busy} />
                </label>
                <label>Preview 1
                  <input type="file" accept="image/*" onChange={handlePreviewChange(book, 1)} disabled={busy} />
                </label>
                <label>Preview 2
                  <input type="file" accept="image/*" onChange={handlePreviewChange(book, 2)} disabled={busy} />
                </label>
              </td>
              <td>
                <button onClick={() => startEdit(book)} disabled={busy}>Edit</button>
                {!book.archived && (
                  <button
                    onClick={() => withBusy(() => (book.published ? unpublishBook(token, book.id) : publishBook(token, book.id)))}
                    disabled={busy}
                  >
                    {book.published ? 'Unpublish' : 'Publish'}
                  </button>
                )}
                {!book.archived && (
                  <button onClick={() => withBusy(() => archiveBook(token, book.id))} disabled={busy}>Archive</button>
                )}
              </td>
            </tr>
          ))}
        </tbody>
      </table>
      </div>
    </div>
  )
}

export default AdminBooksPage
