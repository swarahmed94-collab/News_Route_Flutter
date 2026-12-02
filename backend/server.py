"""Development REST gateway for the official NewsAPI v2 endpoints."""
import argparse
import json
import os
import urllib.error
import urllib.parse
import urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

CATEGORIES = ('general', 'business', 'sports', 'technology', 'entertainment', 'health', 'science')
BASE = 'https://newsapi.org/v2/'

class ApiError(Exception):
    def __init__(self, status, message, code='gatewayError'):
        self.status, self.message, self.code = status, message, code


def api_key():
    value = os.environ.get('NEWS_API_KEY', '').strip()
    if value:
        return value
    path = Path(__file__).with_name('.env')
    if path.exists():
        for line in path.read_text().splitlines():
            name, sep, value = line.partition('=')
            if sep and name.strip() == 'NEWS_API_KEY':
                return value.strip().strip('"\'')
    return ''


def upstream(route, params):
    key = api_key()
    if not key:
        raise ApiError(503, 'Configure NEWS_API_KEY on the backend.', 'keyNotConfigured')
    req = urllib.request.Request(BASE + route + '?' + urllib.parse.urlencode(params),
                                 headers={'X-Api-Key': key, 'Accept': 'application/json', 'User-Agent': 'NewsRoute/1.0'})
    try:
        with urllib.request.urlopen(req, timeout=15) as response:
            result = json.load(response)
    except urllib.error.HTTPError as error:
        try:
            body = json.load(error)
        except (ValueError, OSError):
            body = {}
        raise ApiError(error.code, str(body.get('message', 'NewsAPI request failed.')).replace(key, '[redacted]'), body.get('code', 'upstreamError')) from None
    except (OSError, ValueError):
        raise ApiError(502, 'Could not reach NewsAPI. Check internet access and retry.') from None
    if result.get('status') != 'ok':
        raise ApiError(502, str(result.get('message', 'NewsAPI returned an error.')).replace(key, '[redacted]'))
    return result


def dispatch(path, params):
    get = lambda name, default='': params.get(name, [default])[0]
    if path in ('/', '/health'):
        return {'status': 'ok', 'service': 'News Route', 'provider': 'NewsAPI', 'keyConfigured': bool(api_key())}
    if path == '/api/categories':
        return {'status': 'ok', 'categories': list(CATEGORIES)}
    if path == '/api/search':
        query = get('q').strip()
        if not query or len(query) > 500:
            raise ApiError(400, 'Search query must be 1–500 characters.')
        return upstream('everything', {'q': query, 'sortBy': 'publishedAt', 'pageSize': 50})
    if path in ('/api/sources', '/api/headlines'):
        category = get('category', 'general')
        if category not in CATEGORIES:
            raise ApiError(400, 'Unknown category.')
        if path == '/api/sources':
            result = upstream('top-headlines/sources', {'category': category})
            return {**result, 'sources': [{'id': '', 'name': 'All'}] + result['sources']}
        source = get('source').strip()
        filters = {'sources': source} if source else {'country': 'us', 'category': category}
        return upstream('top-headlines', {**filters, 'pageSize': 50})
    raise ApiError(404, 'Unknown endpoint.')


class Handler(BaseHTTPRequestHandler):
    def send_json(self, status, payload):
        body = json.dumps(payload, ensure_ascii=False).encode()
        self.send_response(status)
        self.send_header('Content-Type', 'application/json; charset=utf-8')
        self.send_header('Content-Length', str(len(body)))
        self.send_header('Cache-Control', 'no-store')
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        uri = urllib.parse.urlsplit(self.path)
        try:
            self.send_json(200, dispatch(uri.path, urllib.parse.parse_qs(uri.query)))
        except ApiError as error:
            self.send_json(error.status, {'status': 'error', 'code': error.code, 'message': error.message})
        except (KeyError, TypeError, ValueError):
            self.send_json(502, {'status': 'error', 'message': 'Invalid upstream response.'})


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--host', default='127.0.0.1')
    parser.add_argument('--port', type=int, default=8000)
    args = parser.parse_args()
    if not api_key():
        print('Set NEWS_API_KEY in backend/.env before requesting news.', flush=True)
    print(f'News Route API: http://{args.host}:{args.port}', flush=True)
    ThreadingHTTPServer((args.host, args.port), Handler).serve_forever()
