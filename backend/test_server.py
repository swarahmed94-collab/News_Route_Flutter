import unittest
from unittest.mock import patch
from server import dispatch, upstream, ApiError
import json
import io

class GatewayTests(unittest.TestCase):
    @patch('server.upstream', return_value={'status':'ok','articles':[]})
    def test_category(self, call):
        dispatch('/api/headlines', {'category':['sports']})
        call.assert_called_once_with('top-headlines', {'country':'us','category':'sports','pageSize':50})

    @patch('server.upstream', return_value={'status':'ok','articles':[]})
    def test_source(self, call):
        dispatch('/api/headlines', {'category':['sports'],'source':['bbc-news']})
        call.assert_called_once_with('top-headlines', {'sources':'bbc-news','pageSize':50})

    @patch('server.upstream', return_value={'status':'ok','sources':[{'id':'bbc-news','name':'BBC'}]})
    def test_sources(self, call):
        result=dispatch('/api/sources', {'category':['general']})
        call.assert_called_once_with('top-headlines/sources', {'category':'general'})
        self.assertEqual(result['sources'][1]['id'],'bbc-news')

    @patch('server.upstream', return_value={'status':'ok','articles':[]})
    def test_search(self, call):
        dispatch('/api/search', {'q':['football']})
        call.assert_called_once_with('everything', {'q':'football','sortBy':'publishedAt','pageSize':50})

    @patch('server.api_key', return_value='')
    def test_missing_key(self, key):
        with self.assertRaises(ApiError) as error:
            upstream('everything', {'q':'test'})
        self.assertEqual(error.exception.status,503)

    @patch('server.api_key', return_value='test-token')
    @patch('server.urllib.request.urlopen')
    def test_auth_header(self, request, key):
        request.return_value.__enter__.return_value=io.BytesIO(b'{"status":"ok","articles":[]}')
        upstream('everything', {'q':'a & b'})
        req=request.call_args.args[0]
        self.assertEqual(req.get_header('X-api-key'),'test-token')
        self.assertNotIn('test-token',req.full_url)
        self.assertTrue(req.full_url.startswith('https://newsapi.org/v2/everything?'))

    def test_invalid_search(self):
        with self.assertRaises(ApiError): dispatch('/api/search', {})

if __name__ == '__main__': unittest.main()
