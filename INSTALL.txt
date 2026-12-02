# News Route

A Flutter news reader using the official [NewsAPI](https://newsapi.org/docs). Browse categories, filter by publisher, search articles, and open original stories. The original interface, theme and language controls are retained.

## Architecture

Flutter views → NewsRepository → NewsApiService → Python REST gateway → NewsAPI v2.

The gateway supplies the `X-Api-Key` header. No credential is compiled into Flutter or stored in Git. Article data and publisher lists come from NewsAPI; categories are its documented taxonomy. There is no offline sample-news fallback. Empty results and API errors are handled in the UI.

## Local setup

Requires Flutter, Python 3.9+, and an Android emulator or iOS simulator.

1. Copy `backend/.env.example` to `backend/.env` and set `NEWS_API_KEY` to your own NewsAPI key. Keep this file private.
2. Run `python3 backend/server.py` in the first terminal.
3. In another terminal run `flutter pub get`, then `flutter run`.

For a freshly extracted source archive missing platform wrappers only, run `flutter create --platforms=android,ios --project-name=news_route --org=com.newsroute .` first, without `--overwrite`.

Android emulator connects to `10.0.2.2:8000`; iOS simulator connects to `127.0.0.1:8000`. For a physical device, start the backend with `--host 0.0.0.0` on a trusted private network, and set `flutter run --dart-define=NEWS_API_BASE_URL=http://YOUR_LAN_IP:8000`. Use HTTPS and authenticated infrastructure for a deployed service. This local gateway is not a production server.

## API mapping

| Gateway | Official NewsAPI endpoint |
| --- | --- |
| `/health` | Local configuration check |
| `/api/categories` | Documented category taxonomy |
| `/api/sources?category=sports` | `/v2/top-headlines/sources?category=sports` |
| `/api/headlines?category=sports` | `/v2/top-headlines?country=us&category=sports` |
| `/api/headlines?source=bbc-news` | `/v2/top-headlines?sources=bbc-news` |
| `/api/search?q=football` | `/v2/everything?q=football` |

NewsAPI requires a valid key and internet connection. The Developer plan is for development/testing and has quota and freshness limits. See [pricing](https://newsapi.org/pricing). The original publisher URL is used for full articles.

## Tests

- `cd backend && python3 -m unittest -v` — gateway routing and authentication with mock upstream.
- `flutter analyze` and `flutter test` — Flutter checks.
- `curl 'http://127.0.0.1:8000/api/headlines?category=technology'` — live integration check with your configured key.
