======================================================================
VICTORY TODAY EDUCATION - FINAL DEPLOYMENT PACKAGE
README.txt
======================================================================

Package ......... VTEE-FINAL-DEPLOYMENT-v1.0.1
Built ........... 1 December 2026
Website ......... https://victorytodayeducation.com
Hosting ......... Hostinger
Source .......... GitHub sowndharya-3/victory, branch final-optimization
                  (exact commit: see CHANGELOG.txt and the file
                  PACKAGE-INFO.txt at the top of the package)

Tags used in every document:
  [CONFIRMED]  Checked against the code, the tests or the live site.
  [VERIFY]     The deployment team must check this on the server/hPanel.
  [OWNER]      A value or decision that only the site owner can give.


----------------------------------------------------------------------
1. WHAT THE WEBSITE IS
----------------------------------------------------------------------

1.1 Frontend  : React 18 single-page app built with Vite. Only the BUILT
                files are uploaded (public_html/). Node.js is NOT needed
                on the server.
1.2 Backend   : Plain PHP REST API (no framework, no Composer). Served on
                the same domain under /api.
1.3 Database  : MySQL 8.0 or MariaDB 10.11 (both tested) [CONFIRMED].
1.4 Payments  : Razorpay Checkout + webhooks.
1.5 Books     : Covers and index (preview) PDFs are public. Full book PDFs
                are PRIVATE and are only shown page-by-page as images in
                the secure online reader, to customers who bought them.


----------------------------------------------------------------------
2. PACKAGE CONTENTS
----------------------------------------------------------------------

VTEE-FINAL-DEPLOYMENT-v1.0.1/
|
|-- PACKAGE-INFO.txt          version, source commit, file checksums
|
|-- public_html/              WEBSITE FILES (upload into public_html)
|   |-- .htaccess             routing + security headers (hidden file)
|   |-- index.html
|   `-- assets/               JavaScript, CSS, fonts, logo, founder photo
|
|-- vtee-backend/             PHP BACKEND (upload NEXT TO public_html,
|   |                         never inside it)
|   |-- .env.template         settings template, no passwords
|   |-- config/               reads the .env file
|   |-- src/                  application code
|   |-- scripts/              server command-line tools
|   |   |-- check_config.php      configuration self-check
|   |   |-- seed_admin.php        creates an admin user
|   |   |-- reconcile_orders.php  cron job (every 15 minutes)
|   |   `-- prerender_book.php    prepares reader pages after a book upload
|   |-- public/               the only web-facing backend folder
|   |   |-- index.php         API entry point
|   |   |-- .htaccess         API routing and protection (hidden file)
|   |   `-- uploads/books/    book covers / index PDFs (written by admin)
|   `-- storage/books/        PRIVATE full book PDFs (written by admin)
|
|-- database/
|   |-- 01-schema.sql         complete structure for a NEW empty database
|   |-- 02-initial-data.sql   essential settings (commission, GST, shipping)
|   `-- migrations/           001-008 step files + ROLLBACK.md +
|                             premigration_checks.sql (EXISTING databases)
|
|-- documentation/            these 9 text files
|
`-- book-assets/              the two approved books
    |-- book-1/  cover/  preview/  private-full-pdf/
    `-- book-2/  cover/  preview/  private-full-pdf/

Not included on purpose: source code (src/ of the React app), tests,
node_modules, Docker files, any .env with real values, development test
data, screenshots.


----------------------------------------------------------------------
3. WHICH DOCUMENT TO READ, IN ORDER
----------------------------------------------------------------------

1. README.txt              this file
2. DEPLOY-HOSTINGER.txt    step-by-step deployment (start here)
3. DATABASE-SETUP.txt      used in step 6 of the deployment
4. ENV-CONFIGURATION.txt   used in step 7 of the deployment
5. RAZORPAY-SETUP.txt      used in step 11 of the deployment
6. BOOK-UPLOAD.txt         used in step 12 of the deployment
7. TESTING-CHECKLIST.txt   after deployment
8. TROUBLESHOOTING.txt     when something does not work
9. CHANGELOG.txt           what changed in this version, test results,
                           open items


----------------------------------------------------------------------
4. HOSTING REQUIREMENTS (check BEFORE deploying)
----------------------------------------------------------------------

Required:
  [ ] PHP 8.2 or newer (tested on 8.4) with extensions:
      pdo_mysql, curl, openssl, fileinfo, mbstring, json
  [ ] PHP functions proc_open and stream_socket_client NOT disabled
  [ ] MySQL 8.0 or MariaDB 10.11 or newer, database charset utf8mb4
  [ ] Apache or LiteSpeed with .htaccess (mod_rewrite, mod_headers)
  [ ] HTTPS certificate for victorytodayeducation.com
  [ ] SSH access (for the symbolic link and the command-line scripts)
  [ ] Cron jobs (every 15 minutes)
  [ ] Outgoing SMTP to smtp.hostinger.com (port 465 or 587)
  [ ] Upload limit 50 MB or more (book PDFs are 7-9 MB)
  [ ] Disk space: about 60 MB per book (private PDF + prepared reader
      pages, measured 51 MB for book 2); about 150 MB for the two books
      with room to spare, plus the database and logs

Required for the ONLINE BOOK READER only:
  [ ] The programs pdfinfo and pdftoppm (package "poppler-utils")
      [VERIFY] Most Hostinger SHARED plans do NOT have them. Without them
      everything works EXCEPT reading purchased digital books. They are
      available on a Hostinger VPS. scripts/check_config.php reports this.

Optional:
  [ ] /usr/bin/prlimit (extra safety limits for the reader; WARN only)


----------------------------------------------------------------------
5. SECURITY RULES
----------------------------------------------------------------------

- vtee-backend/ must be OUTSIDE public_html.
- The .env file is created on the server only. Never email, share,
  screenshot or commit it.
- Full book PDFs never go into public_html.
- Razorpay LIVE keys are used only after the TEST-mode checklist passes and
  the owner approves in writing.
- Do not use any Razorpay key that was ever shared in chat or email.
