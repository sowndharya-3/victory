#!/usr/bin/env bash
# HTTP checks for the admin "reader pages" upload (hosts without poppler) and the versioned health check.
set -uo pipefail
BASE_URL="${BASE_URL:-http://localhost:8080}"
PASS=0; FAIL=0
check() { if [ "$2" = "true" ]; then echo "PASS: $1"; PASS=$((PASS+1)); else echo "FAIL: $1"; FAIL=$((FAIL+1)); fi; }
code() { curl -s -o /tmp/rp_body -w "%{http_code}" "$@"; }

HEALTH=$(curl -s "$BASE_URL/api/health")
check "health reports status, database and version" "$(echo "$HEALTH" | grep -q '"status":"ok","database":"ok","version":"' && echo true || echo false)"

ADMIN=$(curl -s -X POST "$BASE_URL/api/admin/login" -H "Content-Type: application/json" -d '{"username":"admin","password":"adminpass123"}' | grep -o '"token":"[^"]*"' | cut -d'"' -f4)
check "admin token" "$([ -n "$ADMIN" ] && echo true || echo false)"
CUST=$(curl -s -X POST "$BASE_URL/api/auth/register" -H "Content-Type: application/json" -d "{\"name\":\"R\",\"email\":\"rp-$(date +%s)@example.com\",\"password\":\"password123\"}" | grep -o '"token":"[^"]*"' | cut -d'"' -f4)
JPG=backend/tests/fixtures/test.jpg
TXT=backend/tests/fixtures/test.pdf   # not a JPEG
ID=$(curl -s -X POST "$BASE_URL/api/admin/books" -H "Authorization: Bearer $ADMIN" -H "Content-Type: application/json" -d '{"title":"Reader pages test","onlinePrice":99,"hardcopyPrice":250}' | grep -o '"id":[0-9]*' | head -1 | cut -d: -f2)
check "book created" "$([ -n "$ID" ] && echo true || echo false)"
U="$BASE_URL/api/admin/books/$ID/reader-pages"

check "no token: 401"                 "$([ "$(code -X POST "$U/1" -F "file=@$JPG;type=image/jpeg")" = 401 ] && echo true || echo false)"
check "customer token: 403"           "$([ "$(code -X POST "$U/1" -H "Authorization: Bearer $CUST" -F "file=@$JPG;type=image/jpeg")" = 403 ] && echo true || echo false)"
check "page 0 refused: 400"           "$([ "$(code -X POST "$U/0" -H "Authorization: Bearer $ADMIN" -F "file=@$JPG;type=image/jpeg")" = 400 ] && echo true || echo false)"
check "page abc refused: 400"         "$([ "$(code -X POST "$U/abc" -H "Authorization: Bearer $ADMIN" -F "file=@$JPG;type=image/jpeg")" = 400 ] && echo true || echo false)"
check "non-image refused: 400"        "$([ "$(code -X POST "$U/1" -H "Authorization: Bearer $ADMIN" -F "file=@$TXT;type=image/jpeg")" = 400 ] && echo true || echo false)"
check "page 1 uploaded: 200"          "$([ "$(code -X POST "$U/1" -H "Authorization: Bearer $ADMIN" -F "file=@$JPG;type=image/jpeg")" = 200 ] && echo true || echo false)"
check "page 2 uploaded: 200"          "$([ "$(code -X POST "$U/2" -H "Authorization: Bearer $ADMIN" -F "file=@$JPG;type=image/jpeg")" = 200 ] && echo true || echo false)"
check "commit 3 with 2 pages: 409"    "$([ "$(code -X POST "$U/commit" -H "Authorization: Bearer $ADMIN" -H "Content-Type: application/json" -d '{"pageCount":3}')" = 409 ] && echo true || echo false)"
check "commit as customer: 403"       "$([ "$(code -X POST "$U/commit" -H "Authorization: Bearer $CUST" -H "Content-Type: application/json" -d '{"pageCount":2}')" = 403 ] && echo true || echo false)"
check "commit 2: 200"                 "$([ "$(code -X POST "$U/commit" -H "Authorization: Bearer $ADMIN" -H "Content-Type: application/json" -d '{"pageCount":2}')" = 200 ] && grep -q '"readerPageCount":2' /tmp/rp_body && echo true || echo false)"
check "admin book shows readerPageCount 2" "$(curl -s "$BASE_URL/api/admin/books/$ID" -H "Authorization: Bearer $ADMIN" | grep -q '"readerPageCount":2' && echo true || echo false)"
check "customer without purchase cannot read: 403" "$([ "$(code "$BASE_URL/api/books/$ID/read/pages/1" -H "Authorization: Bearer $CUST")" = 403 ] && echo true || echo false)"
check "logged out cannot read: 401"   "$([ "$(code "$BASE_URL/api/books/$ID/read/pages/1")" = 401 ] && echo true || echo false)"
check "pages not reachable under /uploads" "$([ "$(code "$BASE_URL/uploads/books/$ID/pages/1.jpg")" = 404 ] && echo true || echo false)"

docker compose exec -T mysql mysql -u vtee -pchangeme vtee -e "DELETE FROM books WHERE id=$ID" >/dev/null 2>&1
docker compose exec -T php sh -c "rm -rf storage/books/$ID" >/dev/null 2>&1

echo "RESULT: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
