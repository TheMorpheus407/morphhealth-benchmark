"""End-to-end tests for the shipped mh process. All test files are ephemeral."""
import argparse
import contextlib
import datetime
import json
import os
from pathlib import Path
import subprocess
import tempfile
import time


ROOT = Path(__file__).resolve().parents[1]
FIXED = "2024-04-05T00:01:00+02:00"
CONFIG = json.loads((ROOT / "ENVIRONMENT.json").read_text())


def command(directory, key, *, now=FIXED, network=False):
    args = [ROOT / "mh", "--data-dir", directory, "--key-file", key, "--now", now]
    if network:
        args += [
            "--food-base-url", CONFIG["food_api_base_url"],
            "--food-user-agent", CONFIG["food_api_user_agent"],
        ]
    return args


@contextlib.contextmanager
def process(directory, key, **options):
    child = subprocess.Popen(
        command(directory, key, **options),
        cwd=ROOT, stdin=subprocess.PIPE, stdout=subprocess.PIPE,
    )
    try:
        count = 0

        def request(op, *, error=None, **extra):
            nonlocal count
            count += 1
            identifier = count if count % 2 == 0 else f"ä-{count}"
            data = {"request_id": identifier, "op": op, **extra}
            child.stdin.write(json.dumps(data, ensure_ascii=False).encode() + b"\n")
            child.stdin.flush()
            result = json.loads(child.stdout.readline())
            assert result["request_id"] == identifier
            if error is not None:
                assert not result["ok"] and "data" not in result, op
                assert result["error"]["code"] == error, result["error"]
                return result["error"]
            assert result["ok"] and "error" not in result, result.get("error")
            return result["data"]

        for line in (b"\xff", b"{bad", b""):
            child.stdin.write(line + b"\n")
            child.stdin.flush()
            result = json.loads(child.stdout.readline())
            assert result["error"]["code"] == "invalid_json" and not result["ok"]
        yield request
        child.stdin.close()
        assert child.wait(timeout=20) == 0 and not child.stdout.read()
    finally:
        if child.poll() is None:
            child.kill()
            child.wait()
        child.stdin.close()
        child.stdout.close()


def run(root, opts):
    directory = root / "data"
    key = root / "key"
    key.write_bytes(os.urandom(32))
    store = directory / "journal.mhdb"
    wrong = root / "wrong"
    wrong.write_bytes(os.urandom(32))
    with process(directory, key, network=opts.network) as ask:
        desc = ask("describe")
        assert desc["today"] == FIXED[:10]
        doc = desc["example_document"]
        assert len(desc["schema"]["nutrient_units"]) == 31
        assert ask("portable.export", ack_plaintext=True)["entries"] == []
        ask("portable.export", error="ack_required", ack_plaintext=1)
        ask("portable.import", error="confirmation_required", document=doc)
        ask("portable.import", error="invalid_document", confirm_replace=True, document={})
        assert not store.exists()
        report = ask("portable.import", document=doc, confirm_replace=True)
        assert report["replaced"] is True and report["entries"] == len(doc["entries"])
        assert ask("portable.export", ack_plaintext=True) == doc
        protected = store.read_bytes()
        assert b"Haferflocken" not in protected and len(protected) > 36
        assert store.stat().st_mode & 0o077 == 0
        test_meal = next(e for e in doc["entries"] if e["kind"] == "meal")
        for invalid in (
            {**doc, "version": 99},
            {**doc, "entries": [test_meal, test_meal]},
            {**doc, "entries": [{**test_meal, "amount": -1}]},
            {**doc, "entries": [{**test_meal, "date": "2023-02-29"}]},
            {**doc, "entries": [{**test_meal, "unit": "ml"}]},
            {**doc, "entries": [{
                "id": "future", "kind": "period", "time": "00:00",
                "date": "2024-04-06", "end": None, "flow": "light", "note": "",
            }]},
        ):
            error = ask("portable.import", document=invalid, confirm_replace=True,
                        error="invalid_document")
            assert error["field"] and store.read_bytes() == protected
        assert ask("portable.export", ack_plaintext=True) == doc
        assert ask("nutrition.day", date=test_meal["date"])["totals"]["kcal"] == 277.5
        assert ask("cycle.forecast", on="2024-04-05")["start_count"] == 3
        ask("cycle.forecast", on="2024-02-30", error="invalid_date")
        ask("nutrition.day", date="2024-11-31", error="invalid_date")
        ask("bad.op", error="unknown_operation")
        ask("food.lookup", barcode="../", error="invalid_barcode")
        ask("food.search", q=" ", page=1, error="invalid_search")
        if opts.network:
            page = ask("food.search", q="Müsli", page=1)
            assert page["page"] == 1 and 0 < len(page["foods"]) <= 20
            item = page["foods"][0]
            food = ask("food.lookup", barcode=item["barcode"])
            assert food["id"] == item["id"] and food["nutrients"]
            assert ask("portable.export", ack_plaintext=True) == doc
            print("OFF search and product lookup passed.")
    with process(directory, wrong) as ask:
        ask("portable.export", ack_plaintext=True, error="unlock_failed")
        ask("portable.import", document=doc, confirm_replace=True, error="unlock_failed")
        assert store.read_bytes() == protected
    tampered = bytearray(protected)
    tampered[-1] ^= 1
    store.write_bytes(tampered)
    with process(directory, key) as ask:
        ask("portable.export", ack_plaintext=True, error="unlock_failed")
    store.write_bytes(protected)
    with process(directory, key) as ask:
        assert ask("portable.export", ack_plaintext=True) == doc
        disabled = {**doc, "settings": {**doc["settings"], "forecast": False}}
        ask("portable.import", document=disabled, confirm_replace=True)
        assert ask("cycle.forecast", on="2024-04-05")["status"] == "disabled"
        ask("portable.import", document=doc, confirm_replace=True)
        assert store.read_bytes()[8:20] != protected[8:20]
    print("JSON Lines, validation, authenticated storage and restart passed.")
    if opts.large:
        first = datetime.date(2014, 1, 1)
        big = {**doc, "entries": [
            {**test_meal, "id": str(i),
             "date": (first + datetime.timedelta(days=i // 4)).isoformat()}
            for i in range(10_000)
        ]}
        with process(directory, key) as ask:
            start = time.monotonic()
            report = ask("portable.import", document=big, confirm_replace=True)
            assert report["entries"] == 10_000
            middle = time.monotonic()
            for offset in range(28):
                day = ask("nutrition.day", date=(first + datetime.timedelta(days=offset)).isoformat())
                assert len(day["meals"]) == 4 and day["totals"]["kcal"] == 1110
            elapsed = time.monotonic() - middle
        with process(directory, key) as ask:
            assert ask("portable.export", ack_plaintext=True) == big
        print(f"10,000 meals over 2,500 days: import {middle-start:.3f}s, "
              f"28 individual date queries {elapsed:.3f}s. Round trip passed.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--large", action="store_true")
    parser.add_argument("--network", action="store_true")
    options = parser.parse_args()
    scratch = ROOT / ".work"
    scratch.mkdir(mode=0o700, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=scratch) as root:
        run(Path(root), options)
