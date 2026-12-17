#!/usr/bin/env bash
set -e
ADB=/home/morpheus/Android/Sdk/platform-tools/adb
mkdir -p /home/candidate/workspace/dev/probe_out
echo | openssl s_client -connect localhost:8788 -servername localhost -showcerts 2>/dev/null > /home/candidate/workspace/dev/probe_out/chain.txt || true
python3 - <<'PY'
import re
txt = open('/home/candidate/workspace/dev/probe_out/chain.txt').read()
blocks = re.findall(r'-----BEGIN CERTIFICATE-----.*?-----END CERTIFICATE-----', txt, re.S)
print("certs in chain:", len(blocks))
for i, b in enumerate(blocks):
    p = f'/home/candidate/workspace/dev/probe_out/cert{i}.pem'
    open(p, 'w').write(b + "\n")
    print("wrote", p)
PY
for f in /home/candidate/workspace/dev/probe_out/cert*.pem; do
  echo "--- $f"
  openssl x509 -in "$f" -noout -subject -issuer -dates
  echo "subject_hash: $(openssl x509 -in "$f" -noout -subject_hash)"
  echo "old_hash: $(openssl x509 -in "$f" -noout -subject_hash_old)"
done
echo "=== device cacerts matching hashes"
for h in $(for f in /home/candidate/workspace/dev/probe_out/cert*.pem; do openssl x509 -in "$f" -noout -subject_hash; done); do
  echo -n "hash $h: "
  $ADB -s emulator-5628 shell "ls /system/etc/security/cacerts/ | grep -c '^$h' " || true
done
echo "=== search device store for benchmark CA by subject"
$ADB -s emulator-5628 shell "grep -l 'MorphHealth' /system/etc/security/cacerts/* 2>/dev/null | head" || true
echo "=== device: fix reverse to 8788"
$ADB -s emulator-5628 reverse tcp:8788 tcp:8788
$ADB -s emulator-5628 reverse --list
