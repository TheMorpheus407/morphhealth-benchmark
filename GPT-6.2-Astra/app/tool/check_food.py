"""Read-only integration check using the configured food origin and the production CLI."""
import json
import os
from pathlib import Path
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]

def main():
    (ROOT / ".work").mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="off-check-", dir=ROOT / ".work") as tmp:
        key = Path(tmp) / "key"
        key.write_bytes(os.urandom(32))
        cmd = [str(ROOT / "mh"), "--data-dir", str(Path(tmp) / "store"), "--key-file", str(key)]
        with subprocess.Popen(cmd, stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True) as cli:
            def request(identifier, operation, **fields):
                cli.stdin.write(json.dumps(dict(request_id=identifier, op=operation, **fields)) + "\n")
                cli.stdin.flush()
                reply = json.loads(cli.stdout.readline())
                assert reply["ok"] and reply["request_id"] == identifier, reply
                return reply["data"]
            results = request(1, "food.search", q="limonade", page=1)
            assert results["page_size"] == 20 and 0 < len(results["products"]) <= 20
            barcode = results["products"][0]["barcode"]
            food = request(2, "food.lookup", barcode=barcode)
            assert food["barcode"] == barcode and food["baseUnit"] in ("g", "ml")
            assert food["name"] and isinstance(food["nutrients"], dict)
            print(f"OFF search and barcode lookup passed ({barcode}, {food['name']})")
            cli.stdin.close()
            assert cli.wait(timeout=10) == 0

if __name__ == "__main__":
    main()
