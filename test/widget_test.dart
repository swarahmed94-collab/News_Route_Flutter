import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:news_route/main.dart';
import 'package:news_route/data/news_repository.dart';
import 'package:news_route/services/news_api_service.dart';
import 'package:news_route/state/news_app_state.dart';

void main() {
  testWidgets('Home renders categories returned by API', (tester) async {
    final repo = NewsRepository(api: NewsApiService(baseUrl:'http://localhost:8000', client: MockClient((_) async => http.Response('{"status":"ok","categories":["sports"]}', 200))));
    await tester.pumpWidget(NewsRouteApp(state: NewsAppState(repo)));
    await tester.pump(const Duration(milliseconds: 1100));
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsOneWidget);
    expect(find.bySemanticsLabel('Sports, View All'), findsOneWidget);
    expect(find.bySemanticsLabel('Business, View All'), findsNothing);
  });
}
