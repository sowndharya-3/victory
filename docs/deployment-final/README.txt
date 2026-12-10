======================================================================
VICTORY TODAY EDUCATION - FINAL DEPLOYMENT PACKAGE
README.txt
======================================================================

Package ......... VTEE-FINAL-DEPLOYMENT-v1.1.0
Built ........... 10 December 2026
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
                the same domain under /api through the small folder
                public_html/api (no symbolic link, no SSH).
1.3 Database  : MySQL 8.0 or MariaDB 10.11 (both tested) [CONFIRMED].
1.4 Payments  : Razorpay Checkout + webhooks.
1.5 Books     : Covers and index (preview) PDFs are public. Full book PDFs
                are PRIVATE and are only shown page-by-page as images in
                the secure online reader, to customers who bought them.


----------------------------------------------------------------------
2. PACKAGE CONTENTS
----------------------------------------------------------------------

VTEE-FINAL-DEPLOYMENT-v1.1.0/
|
|-- PACKAGE-INFO.txt          version, source commit, file checksums
|
|-- public_html/              WEBSITE FILES (upload into public_html)
|   |-- .htaccess             routing + security headers (hidden file)
|   |-- index.html
|   |-- assets/               JavaScript, CSS, fonts, logo, founder photo
|   `-- api/                  API entry folder (a normal folder)
|       |-- index.php         loads ../../vtee-backend
|       |-- .htaccess         API routing and protection (hidden file)
|       `-- uploads/books/    book covers / index PDFs (written by admin)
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
|   |   `-- prerender_book.php    (only for servers with PDF tools)
|   |-- public/               API code entry, used via public_html/api
|   `-- storage/books/        PRIVATE reader pages (written by admin)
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
    |-- book-1/  cover/  preview/
    `-- book-2/  cover/  preview/

The two FULL book PDFs are supplied SEPARATELY in the private file
VTEE-PRIVATE-BOOK-PDFS-v1.1.0.zip (only for the admin's computer, for
"Reader pages from PDF"; never uploaded to the server).

Not included on purpose: source code (src/ of the React app), tests,
node_modules, Docker files, any .env with real values, development test
data, screenshots.


----------------------------------------------------------------------
3. WHICH DOCUMENT TO READ, IN ORDER
----------------------------------------------------------------------

1. README.txt              this file
2. DEPLOY-HOSTINGER.txt    step-by-step deployment (start here)
3. DATABASE-SETUP.txt      used in step 5 of the deployment
4. ENV-CONFIGURATION.txt   used in step 6 of the deployment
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
  [ ] PHP 8.2 or newer (tested on 8.2 and 8.4) with extensions:
      pdo_mysql, curl, openssl, fileinfo, mbstring, json
  [ ] PHP function stream_socket_client NOT disabled (contact e-mail)
  [ ] MySQL 8.0 or MariaDB 10.11 or newer, database charset utf8mb4
  [ ] Apache or LiteSpeed with .htaccess (mod_rewrite, mod_headers)
  [ ] HTTPS certificate for victorytodayeducation.com
  [ ] hPanel File Manager, phpMyAdmin and Cron Jobs
      (SSH is NOT needed; scripts run once through a Cron Job)
  [ ] Outgoing SMTP to smtp.hostinger.com (port 465 or 587)
  [ ] Upload limit 50 MB or more
  [ ] Disk space: about 45 MB per book (reader page images, measured
      44 MB for book 2); about 150 MB for the two books with room to
      spare, plus the database and logs

NOT required (since v1.1.0): SSH, symbolic links, root, VPS, Docker,
poppler-utils (pdfinfo/pdftoppm), prlimit. The reader pages are prepared
in the admin's browser (BOOK-UPLOAD.txt). Hostinger Premium shared
hosting is enough.


----------------------------------------------------------------------
5. SECURITY RULES
----------------------------------------------------------------------

- vtee-backend/ must be OUTSIDE public_html (next to it).
- Full book PDFs are not stored on shared hosting at all.
- The .env file is created on the server only. Never email, share,
  screenshot or commit it.
- Full book PDFs never go into public_html.
- Razorpay LIVE keys are used only after the TEST-mode checklist passes and
  the owner approves in writing.
- Do not use any Razorpay key that was ever shared in chat or email.
