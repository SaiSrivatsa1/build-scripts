"""Use SHA-256 for the upstream test certificate under modern crypto policy.

Only the fixture's signature digest changes. TLS tests and assertions remain
intact; no system crypto policy, library implementation, or timing gate changes.
"""
from pathlib import Path
import sys

path = Path(sys.argv[1]) / "test/regress_ssl.c"
old = "X509_sign(x509, key, EVP_sha1())"
new = "X509_sign(x509, key, EVP_sha256())"
text = path.read_text()
if text.count(old) != 1:
    raise SystemExit("Expected exactly one upstream SHA-1 certificate fixture")
path.write_text(text.replace(old, new))
print("Test fixture adaptation: X509_sign uses SHA-256; assertions unchanged")
