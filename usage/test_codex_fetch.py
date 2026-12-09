"""Offline Codex usage contract tests; never read real credentials."""
import copy
import io
import json
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch
from urllib.error import HTTPError, URLError

try:
    import codex_fetch as codex
except ImportError:
    codex = None

PAYLOAD = {
    'plan_type': 'plus',
    'rate_limit': {
        'primary_window': {'used_percent': 12.6, 'limit_window_seconds': 18000, 'reset_at': 18000},
        'secondary_window': {'used_percent': 7, 'limit_window_seconds': 604800, 'reset_at': 604800},
    },
}


class NormalizeTest(unittest.TestCase):
    def test_used_percent_and_utc_reset(self):
        self.assertIsNotNone(codex, 'Codex fetcher is not implemented')
        out = codex.normalize(PAYLOAD, now=1000)
        self.assertEqual(out, {
            'ok': True, 'plan': 'plus', 'fetchedAt': 1000,
            'session': {'percent': 13, 'resetsAt': '1970-01-01T05:00:00+00:00'},
            'week': {'percent': 7, 'resetsAt': '1970-01-08T00:00:00+00:00'},
        })

    def test_week_only_primary_is_not_a_session(self):
        out = codex.normalize({'rate_limit': {'primary_window': PAYLOAD['rate_limit']['secondary_window']}})
        self.assertIsNone(out['session'])
        self.assertEqual(out['week']['percent'], 7)

    def test_clamps_percentages(self):
        p = copy.deepcopy(PAYLOAD)
        p['rate_limit']['primary_window']['used_percent'] = 150
        p['rate_limit']['secondary_window']['used_percent'] = -2
        out = codex.normalize(p)
        self.assertEqual(out['session']['percent'], 100)
        self.assertEqual(out['week']['percent'], 0)

    def test_bad_payload_never_looks_like_zero_usage(self):
        for p in [None, [], {}, {'rate_limit': None}, {'rate_limit': {}},
                  {'rate_limit': {'primary_window': {'used_percent': 'oops'}}}]:
            with self.subTest(payload=p):
                self.assertEqual(codex.normalize(p), {'ok': False, 'error': 'bad_response'})

    def test_invalid_numbers_fail_safely(self):
        for field, value in [('used_percent', float('nan')), ('used_percent', True),
                             ('reset_at', 10**30), ('reset_at', 'secret'),
                             ('limit_window_seconds', 17)]:
            p = copy.deepcopy(PAYLOAD)
            p['rate_limit']['primary_window'][field] = value
            self.assertEqual(codex.normalize(p), {'ok': False, 'error': 'bad_response'})


class FetchTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.path = Path(self.tmp.name) / 'auth.json'
        self.path.write_text(json.dumps({'tokens': {'access_token': 'private-token', 'account_id': 'private-account'}}))
        self.addCleanup(patch.stopall)
        patch.object(codex, 'CREDENTIALS', str(self.path)).start()

    def test_reads_usage_without_changing_credentials(self):
        before = self.path.read_bytes()
        def respond(req, timeout):
            self.assertEqual(req.full_url, 'https://chatgpt.com/backend-api/wham/usage')
            self.assertEqual(req.get_header('Authorization'), 'Bearer private-token')
            self.assertEqual(req.get_header('Chatgpt-account-id'), 'private-account')
            self.assertEqual(timeout, 15)
            return io.StringIO(json.dumps(PAYLOAD))
        with patch.object(codex, 'open_usage', side_effect=respond):
            out = codex.fetch()
        self.assertTrue(out['ok'])
        self.assertNotIn('private-', json.dumps(out))
        self.assertEqual(self.path.read_bytes(), before)

    def test_missing_or_broken_login_is_sanitized(self):
        for content in ['{}', '{', '[]', '{"tokens": null}', '{"tokens":{"access_token":42}}']:
            self.path.write_text(content)
            self.assertEqual(codex.fetch(), {'ok': False, 'error': 'no_credentials'})
        self.path.unlink()
        self.assertEqual(codex.fetch(), {'ok': False, 'error': 'no_credentials'})

    def test_api_key_login_has_no_plan_limits(self):
        self.path.write_text('{"auth_mode":"apikey","OPENAI_API_KEY":"private-key"}')
        self.assertEqual(codex.fetch(), {'ok': False, 'error': 'unsupported_auth'})

    def test_http_and_network_errors_are_sanitized(self):
        for code, error in [(401, 'unauthorized'), (403, 'unauthorized'), (429, 'rate_limited'), (500, 'http_500')]:
            with patch.object(codex, 'open_usage', side_effect=HTTPError('url', code, 'private-token', {}, None)):
                self.assertEqual(codex.fetch(), {'ok': False, 'error': error})
        with patch.object(codex, 'open_usage', side_effect=URLError('private-token')):
            self.assertEqual(codex.fetch(), {'ok': False, 'error': 'network'})

    def test_non_json_response_is_sanitized(self):
        with patch.object(codex, 'open_usage', return_value=io.StringIO('<html>private-token</html>')):
            self.assertEqual(codex.fetch(), {'ok': False, 'error': 'bad_response'})

    def test_authenticated_redirect_is_not_followed(self):
        handler = codex.NoRedirect()
        self.assertIsNone(handler.redirect_request(None, None, 302, '', {}, 'https://example.com'))


if __name__ == '__main__':
    unittest.main()
