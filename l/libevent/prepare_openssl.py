"""Preserve allow_dirty_shutdown semantics with OpenSSL 3 EOF reporting.

OpenSSL 3 reports unexpected transport EOF as SSL_ERROR_SSL with the
UNEXPECTED_EOF_WHILE_READING reason, rather than SSL_ERROR_SYSCALL. Only that
specific condition is classified as dirty shutdown. The existing opt-in flag
still decides whether to deliver EOF; other TLS errors remain errors.
"""
from pathlib import Path
import hashlib
import json
import sys

source, output = Path(sys.argv[1]), Path(sys.argv[2]) / 'native-tests'
path = source / 'bufferevent_openssl.c'
original = path.read_bytes()
old = '''\tcase SSL_ERROR_SSL:
\t\t/* Protocol error. */
\t\tput_error(bev_ssl, errcode);
\t\tbreak;'''
new = '''\tcase SSL_ERROR_SSL:
\t\t/* OpenSSL 3 reports unclean transport EOF as a protocol error. */
#ifdef SSL_R_UNEXPECTED_EOF_WHILE_READING
\t\terr = ERR_peek_error();
\t\tif (ERR_GET_LIB(err) == ERR_LIB_SSL &&
\t\t    ERR_GET_REASON(err) == SSL_R_UNEXPECTED_EOF_WHILE_READING)
\t\t\tdirty_shutdown = 1;
#endif
\t\tput_error(bev_ssl, errcode);
\t\tbreak;'''
text = original.decode()
assert text.count(old) == 1, 'Unexpected upstream SSL_ERROR_SSL handler'
assert 'if (dirty_shutdown && bev_ssl->allow_dirty_shutdown)' in text
modified = text.replace(old, new).encode()
path.write_bytes(modified)
output.mkdir(parents=True, exist_ok=True)
(output/'openssl-eof-adaptation.json').write_text(json.dumps(dict(
    file='bufferevent_openssl.c', before_sha256=hashlib.sha256(original).hexdigest(),
    after_sha256=hashlib.sha256(modified).hexdigest(),
    scope='Classify only OpenSSL unexpected-EOF reason as dirty shutdown; existing opt-in and assertions unchanged.'), indent=2)+'\n')
print('Applied specific OpenSSL 3 unexpected-EOF classification; dirty-shutdown opt-in retained')
