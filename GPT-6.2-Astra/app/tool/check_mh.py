"""End-to-end tests for the local maintenance protocol. Run from any directory."""
import json
import os
from pathlib import Path
import subprocess
import tempfile
import time

ROOT = Path(__file__).resolve().parents[2]
NOW = "2026-06-21T12:00:00+02:00"


def command(data, key):
    return [str(ROOT / "mh"), "--data-dir", str(data), "--key-file", str(key),
            "--now", NOW]


def main():
    (ROOT / ".work").mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(dir=ROOT / ".work", prefix="maintenance-test-") as temp:
        scratch = Path(temp)
        db, key = scratch / "journal", scratch / "key"
        key.write_bytes(os.urandom(32))
        with subprocess.Popen(command(db, key), stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                              text=True, encoding="utf-8") as p:
            serial = 0

            def ask(op, **fields):
                nonlocal serial
                serial += 1
                p.stdin.write(json.dumps(dict(fields, op=op, request_id=serial)) + "\n")
                p.stdin.flush()
                result = json.loads(p.stdout.readline())
                assert result["request_id"] == serial, result
                return result

            p.stdin.write("not-json\n")
            p.stdin.flush()
            assert not json.loads(p.stdout.readline())["ok"]
            description = ask("describe")["data"]
            assert description["now"] == NOW
            doc = description["example_document"]
            assert not ask("portable.export")["ok"]
            assert not ask("portable.import", document=doc)["ok"]
            assert ask("portable.import", confirm_replace=True, document=doc)["ok"]
            assert ask("portable.export", ack_plaintext=True)["data"] == doc
            assert ask("nutrition.day", date="2026-06-21")["data"]["totals"]["water"] == 250
            assert ask("cycle.forecast", on="2026-06-21")["data"]["expected_start"] == "2026-07-20"
            assert not ask("nutrition.day", date="2026-02-30")["ok"]
            bad = dict(doc, weights=doc["weights"] * 2)
            assert not ask("portable.import", document=bad, confirm_replace=True)["ok"]
            assert ask("portable.export", ack_plaintext=True)["data"] == doc
            # Concurrent sessions cannot accidentally replace each other's data.
            competing = subprocess.run(command(db, key), input="", text=True, capture_output=True,
                                       timeout=20)
            assert competing.returncode and not competing.stdout
            from datetime import date, timedelta
            big = dict(doc)
            big["meals"] = [dict(doc["meals"][0], id=f"m-{i}",
                                 date=(date(2017, 1, 1) + timedelta(days=i // 4)).isoformat()) for i in range(10000)]
            start = time.monotonic()
            assert ask("portable.import", document=big, confirm_replace=True)["data"]["counts"]["meals"] == 10000
            imported = time.monotonic()
            for i in range(30):
                day = (date(2017, 3, 1) + timedelta(days=i)).isoformat()
                assert len(ask("nutrition.day", date=day)["data"]["meals"]) == 4
            print(f"10,000 meals imported in {imported-start:.3f}s; 30 daily queries in {time.monotonic()-imported:.3f}s")
            p.stdin.close()
            assert p.wait(timeout=10) == 0
        file = db / "vault.mhl"
        ciphertext = file.read_bytes()
        assert ciphertext.startswith(b"MHL1") and b"Haferflocken" not in ciphertext
        reopened = subprocess.run(command(db, key), input='{"request_id":1,"op":"nutrition.day","date":"2017-01-01"}\n',
                                  text=True, capture_output=True, check=True, timeout=20)
        assert len(json.loads(reopened.stdout)["data"]["meals"]) == 4
        other = scratch / "other"
        other.write_bytes(os.urandom(32))
        assert subprocess.run(command(db, other), input="", capture_output=True, text=True).returncode
        assert ciphertext == file.read_bytes()
        corrupted = bytearray(ciphertext)
        corrupted[-2] ^= 1
        file.write_bytes(corrupted)
        assert subprocess.run(command(db, key), input="", capture_output=True, text=True).returncode
        assert file.read_bytes() == corrupted
        nested = db / "inside-key"
        nested.write_bytes(other.read_bytes())
        assert subprocess.run(command(db, nested), input="", capture_output=True, text=True).returncode
        classes = ROOT / ".work/mh-classes"
        subprocess.run(["javac", "--release", "17", "-encoding", "UTF-8", "-cp", str(classes),
                        "-d", str(scratch), str(ROOT / "app/tool/VaultFormatTest.java")], check=True)
        subprocess.run(["java", "-cp", f"{scratch}:{classes}", "VaultFormatTest"], check=True)
    print("Maintenance protocol and encrypted persistence tests passed")


if __name__ == "__main__":
    main()
