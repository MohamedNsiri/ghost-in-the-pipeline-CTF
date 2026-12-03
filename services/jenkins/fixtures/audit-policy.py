import json
from pathlib import Path

directory = Path(__file__).parent

policy = json.loads(
    (directory / "pipeline-policy.json").read_text()
)

fixture = json.loads(
    (directory / "release-validation.json").read_text()
)

print("[*] Auditing CI/CD trust boundaries")

for name, stage in policy["stages"].items():
    if (
        stage["trust_level"] == "developer"
        and stage["release_data_access"]
    ):
        print(f"[!] Trust boundary violation: {name}")
        print("[!] Restricted synthetic data exposed")
        print(fixture["validation_reference"])
        raise SystemExit(1)

print("[+] No trust boundary violations detected")
