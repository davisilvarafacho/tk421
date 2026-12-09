#!/usr/bin/env python3
"""Read Codex plan usage without writing or refreshing its login credentials.

Endpoint/schema: openai/codex, codex-rs/backend-client/src/client.rs.
Only ChatGPT plan usage is supported; API-key billing is a different service.
Always print one sanitized JSON result. Tokens go only to chatgpt.com.
"""
import datetime
import json
import math
import os
import sys
import time
import urllib.error
import urllib.request

CREDENTIALS = os.path.join(os.environ.get('CODEX_HOME') or os.path.expanduser('~/.codex'), 'auth.json')
URL = 'https://chatgpt.com/backend-api/wham/usage'
TIMEOUT = 15


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        return None


open_usage = urllib.request.build_opener(NoRedirect()).open


def fail(code):
    return {'ok': False, 'error': code}


def normalize(payload, now=None):
    """Map server window durations, not their position: some plans have only a week."""
    try:
        limits = payload['rate_limit']
        windows = {'session': None, 'week': None}
        for key in ('primary_window', 'secondary_window'):
            raw = limits.get(key)
            if raw is None:
                continue
            name = {18000: 'session', 604800: 'week'}[raw['limit_window_seconds']]
            used, reset = raw['used_percent'], raw['reset_at']
            if (type(used) not in (int, float) or not math.isfinite(used)
                    or type(reset) not in (int, float) or not math.isfinite(reset)):
                return fail('bad_response')
            windows[name] = {
                'percent': max(0, min(100, round(used))),
                'resetsAt': datetime.datetime.fromtimestamp(reset, datetime.timezone.utc).isoformat(),
            }
        if not any(windows.values()):
            return fail('bad_response')
        plan = payload.get('plan_type', '')
        if not isinstance(plan, str):
            return fail('bad_response')
        return {'ok': True, 'plan': plan, **windows,
                'fetchedAt': int(now if now is not None else time.time())}
    except (KeyError, TypeError, AttributeError, ValueError, OverflowError, OSError):
        return fail('bad_response')


def fetch():
    try:
        with open(CREDENTIALS) as f:
            auth = json.load(f)
        if auth.get('auth_mode') == 'apikey':
            return fail('unsupported_auth')
        tokens = auth['tokens']
        token, account = tokens['access_token'], tokens['account_id']
        if not isinstance(token, str) or not token or not isinstance(account, str) or not account:
            return fail('no_credentials')
        request = urllib.request.Request(URL, headers={
            'Authorization': 'Bearer ' + token,
            'ChatGPT-Account-Id': account,
            'User-Agent': 'tk421-quickshell/0.1',
            'Accept': 'application/json',
        })
    except (OSError, ValueError, KeyError, TypeError, AttributeError):
        return fail('no_credentials')

    try:
        with open_usage(request, timeout=TIMEOUT) as response:
            payload = json.load(response)
    except urllib.error.HTTPError as e:
        if e.code in (401, 403):
            return fail('unauthorized')
        if e.code == 429:
            return fail('rate_limited')
        return fail('http_%d' % e.code)
    except (urllib.error.URLError, TimeoutError, OSError):
        return fail('network')
    except (ValueError, UnicodeError):
        return fail('bad_response')
    return normalize(payload)


if __name__ == '__main__':
    sys.stdout.write(json.dumps(fetch()) + '\n')
