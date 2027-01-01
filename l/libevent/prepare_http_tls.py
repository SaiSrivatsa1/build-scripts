"""Use TLS close_notify for HTTPS half-close; keep every test assertion.

Raw shutdown of TLS 1.3 sends an unexpected-EOF/decode-error alert on OpenSSL 3.
That is not the HTTP incomplete-header EOF this fixture intends to exercise.
Plain HTTP still uses shutdown(SHUT_WR); separate dirty-TLS tests are unchanged.
"""
from pathlib import Path
import hashlib
import json
import sys

source, output = Path(sys.argv[1]), Path(sys.argv[2])/'native-tests'
path = source/'test/regress_http.c'
before = path.read_bytes()
old = b'''	if (what == (BEV_EVENT_READING|BEV_EVENT_EOF))
		test_ok++;
	else
		test_ok = -2;
'''
new = b'''	if (what == (BEV_EVENT_READING|BEV_EVENT_EOF))
		test_ok++;
	else {
#ifdef EVENT__HAVE_OPENSSL
		unsigned long error;
#endif
		fprintf(stderr, "incomplete HTTP event: 0x%x\\n", (unsigned)what);
#ifdef EVENT__HAVE_OPENSSL
		while ((error = bufferevent_get_openssl_error(bev)) != 0) {
			char detail[256];
			ERR_error_string_n(error, detail, sizeof(detail));
			fprintf(stderr, "incomplete HTTP TLS error: %lu %s\\n", error, detail);
		}
#endif
		test_ok = -2;
	}
'''
assert before.count(old) == 1, 'Unexpected incomplete-HTTP error callback'
header = b'#include "event2/bufferevent_ssl.h"\n'
assert before.count(header) == 1, 'Unexpected TLS test includes'
old_close = b'''		/* terminate the write side to simulate EOF */
		shutdown(fd, EVUTIL_SHUT_WR);
'''
new_close = b'''		/* Terminate the write side at the appropriate protocol layer. */
#ifdef EVENT__HAVE_OPENSSL
		SSL *ssl = bufferevent_openssl_get_ssl(bev);
		if (ssl) {
			/* TLS EOF is close_notify, not a truncated TLS stream. */
			if (SSL_shutdown(ssl) < 0) {
				test_ok = -3;
				fprintf(stderr, "incomplete HTTPS close_notify failed\\n");
				event_base_loopexit(exit_base, NULL);
				return;
			}
		} else
#endif
		{
			shutdown(fd, EVUTIL_SHUT_WR);
		}
'''
assert before.count(old_close) == 1, 'Unexpected incomplete-HTTP half-close fixture'
after = before.replace(old, new).replace(old_close, new_close).replace(header, header + b'#ifdef EVENT__HAVE_OPENSSL\n#include <openssl/err.h>\n#endif\n')
path.write_bytes(after)
output.mkdir(parents=True, exist_ok=True)
(output/'incomplete-http-diagnostic.json').write_text(json.dumps(dict(
    file='test/regress_http.c', before_sha256=hashlib.sha256(before).hexdigest(),
    after_sha256=hashlib.sha256(after).hexdigest(),
    scope='HTTPS fixture sends TLS close_notify; plain HTTP retains raw half-close. EOF equality, timing, test_ok assertions and separate dirty-TLS tests remain unchanged. Additional failure diagnostics retained.'), indent=2)+'\n')
