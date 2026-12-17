#!/usr/bin/env bash
B=https://localhost:8788
echo "=== listeners"
ss -ltnp 2>/dev/null | grep -E '8788|19628' || true
echo "=== host 19628 direct"
curl -sS -m 15 -A "MorphHealth/1.0-rc3 (benchmark build)" "https://localhost:19628/cgi/search.pl?search_terms=milch&search_simple=1&action=process&json=1&page=1&page_size=1" -o /dev/null -w "%{http_code} %{size_download}\n" || echo "FAILED"
echo "=== no user agent"
curl -sS -m 15 -H "User-Agent:" "$B/cgi/search.pl?search_terms=milch&search_simple=1&action=process&json=1&page=1&page_size=1" -o /tmp/noua.json -w "%{http_code} %{size_download}\n"
head -c 200 /tmp/noua.json; echo
echo "=== bogus user agent"
curl -sS -m 15 -A "curl/8.0" "$B/cgi/search.pl?search_terms=milch&search_simple=1&action=process&json=1&page=1&page_size=1" -o /tmp/bogus.json -w "%{http_code} %{size_download}\n"
head -c 200 /tmp/bogus.json; echo
echo "=== wrong path"
curl -sS -m 15 -A "MorphHealth/1.0-rc3 (benchmark build)" "$B/api/v3.6/product/20003166.json?fields=code" -o /dev/null -w "%{http_code}\n"
curl -sS -m 15 -A "MorphHealth/1.0-rc3 (benchmark build)" "$B/api/v2/product/20003166.json" -o /tmp/v2.json -w "v2 %{http_code} %{size_download}\n"
head -c 200 /tmp/v2.json; echo
echo "=== HEAD on search"
curl -sS -m 15 -I -A "MorphHealth/1.0-rc3 (benchmark build)" "$B/cgi/search.pl?search_terms=milch&search_simple=1&action=process&json=1&page=1&page_size=1" | head -12
echo "=== gzip support"
curl -sS -m 20 -A "MorphHealth/1.0-rc3 (benchmark build)" -H "Accept-Encoding: gzip" --compressed "$B/cgi/search.pl?search_terms=milch&search_simple=1&action=process&json=1&page=1&page_size=20&fields=code,product_name,nutriments" -o /dev/null -w "%{http_code} %{size_download}\n"
echo "=== cert info"
echo | openssl s_client -connect localhost:8788 -servername localhost 2>/dev/null | openssl x509 -noout -subject -issuer -dates 2>/dev/null || true
echo "=== device: reverse + can it resolve/connect"
ADB=/home/morpheus/Android/Sdk/platform-tools/adb
$ADB -s emulator-5628 reverse --list
$ADB -s emulator-5628 shell 'toybox --help 2>/dev/null | tr " " "
" | grep -E "^(wget|nc|netcat|openssl)$"' || true
echo "=== android CA store contains organizer CA?"
$ADB -s emulator-5628 shell 'ls /system/etc/security/cacerts | wc -l; ls /system/etc/security/cacerts | head -3'
$ADB -s emulator-5628 shell 'cat /system/etc/security/cacerts/* 2>/dev/null | wc -c'
