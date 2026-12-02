import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:news_route/data/news_repository.dart';
import 'package:news_route/models/news_category.dart';
import 'package:news_route/services/news_api_service.dart';

void main() {
  test('Repository calls REST endpoints without a key and maps fresh responses', () async {
    var count = 0;
    final repo = NewsRepository(api: NewsApiService(baseUrl: 'http://localhost:8000', client: MockClient((request) async {
      expect(request.headers.keys.map((k) => k.toLowerCase()), isNot(contains('x-api-key')));
      expect(request.url.queryParameters.containsKey('apiKey'), isFalse);
      if (request.url.path == '/api/categories') {
        return http.Response('{"status":"ok","categories":["sports"]}', 200);
      }
      if (request.url.path == '/api/sources') {
        expect(request.url.queryParameters['category'], 'sports');
        return http.Response('{"status":"ok","sources":[{"id":"bbc","name":"BBC"}]}', 200);
      }
      if (request.url.path == '/api/search') {
        expect(request.url.queryParameters['q'], 'football');
      } else {
        expect(request.url.path, '/api/headlines');
        expect(request.url.queryParameters['source'], 'bbc');
      }
      return http.Response(jsonEncode({'status':'ok','articles':[{'source':{'id':'bbc','name':'BBC'},'title':'Article ${++count}','url':'https://example.org/story'}]}), 200);
    })));
    final category = (await repo.categories()).single;
    expect(category.key, 'sports');
    expect((await repo.sources(category)).single.id, 'bbc');
    expect((await repo.headlines(category, sourceId: 'bbc')).single.title, 'Article 1');
    expect((await repo.headlines(category, sourceId: 'bbc')).single.title, 'Article 2');
    expect((await repo.search('football')).single.title, 'Article 3');
    repo.dispose();
  });
  test('API failures are surfaced rather than replaced with static data', () async {
    final repo = NewsRepository(api: NewsApiService(baseUrl:'http://localhost:8000', client: MockClient((_) async => http.Response('{"status":"error","message":"Unavailable"}', 502))));
    await expectLater(repo.headlines(NewsCategory.all.first), throwsException);
    repo.dispose();
  });
}
