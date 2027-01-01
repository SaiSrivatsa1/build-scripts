"""Backport upstream response-driven completion of the bad-request fixture."""
from pathlib import Path
import difflib
import hashlib
import json
import sys

source, output = Path(sys.argv[1]), Path(sys.argv[2])
path = source / 'test/regress_http.c'
before = path.read_text()
start = before.index('static void\nhttp_badreq_errorcb(')
end = before.index('static struct evhttp_connection *delayed_client', start)
original = before[start:end]
assert hashlib.sha256(original.encode()).hexdigest() == '6bdc7105aace31daacfa6fc1cad36705d5b28da3438059780f814356ed914604', 'Unexpected bad-request fixture'
changes = {
    '\t\tevbuffer_drain(bufferevent_get_input(bev), evbuffer_get_length(bufferevent_get_input(bev)));\n':
    '\t\tevbuffer_drain(bufferevent_get_input(bev), evbuffer_get_length(bufferevent_get_input(bev)));\n\t\tbufferevent_disable(bev, EV_READ);\n\t\tevent_base_loopexit(arg, NULL);\n',
    '\t    http_badreq_errorcb, data->base);\n\tbufferevent_enable(bev, EV_READ);\n\n\t/* first half of the http request */':
    '\t    http_errorcb, data->base);\n\tbufferevent_enable(bev, EV_READ);\n\n\t/* first half of the http request */',
    '\ttimerclear(&tv);\n\ttv.tv_usec = 10000;\n\tevent_base_once(data->base, -1, EV_TIMEOUT, http_badreq_successcb, bev, &tv);\n\n\tevent_base_dispatch(data->base);\n\n\ttt_int_op(test_ok, ==, 2);':
    '\tevent_base_dispatch(data->base);\n\n\ttt_int_op(test_ok, ==, 2);',
}
changed = original
for old, new in changes.items():
    assert changed.count(old) == 1
    changed = changed.replace(old, new)
after = before[:start] + changed + before[end:]
path.write_text(after)
output = output / 'native-tests'
output.mkdir(parents=True, exist_ok=True)
(output / 'http-bad-request-adaptation.patch').write_text(''.join(difflib.unified_diff(
    before.splitlines(True), after.splitlines(True), fromfile='upstream/test/regress_http.c', tofile='adapted/test/regress_http.c')))
(output / 'http-bad-request-adaptation.json').write_text(json.dumps(dict(
    reference='https://github.com/libevent/libevent/commit/509b37cca47d5b34356fc6a12dcfcc56d63a919b',
    scope='Complete the response phase on its actual read callback, with the normal error callback retained as a failure path. Preserve test_ok == 2, the initial empty-request phase, and every test. No retries or relaxed timing assertions.',
    before_sha256=hashlib.sha256(before.encode()).hexdigest(),
    after_sha256=hashlib.sha256(after.encode()).hexdigest()), indent=2) + '\n')
