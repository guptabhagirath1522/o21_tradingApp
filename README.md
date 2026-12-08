# O21 Trader

A Flutter trading-app prototype driven by a mock real-time market feed. It has four features: **Watchlists**, a **Live Market** overview, a **Buy/Sell ticket**, and **Holdings** with live P&L. Ten NSE stocks are used throughout: RELIANCE, TCS, INFY, HDFCBANK, ICICIBANK, SBIN, ITC, LT, BHARTIARTL, AXISBANK.

> Walkthrough video: _add your Loom / recording link here_

## Running

Requires Flutter **stable** (built with Flutter 3.50 / Dart 3.14).

```bash
flutter pub get && flutter run
```

No backend, keys or extra setup. Runs on Android, iOS, web, Windows, macOS and Linux.

```bash
flutter test      # 75 unit + widget tests
flutter analyze   # clean
```

## Features

| Tab | What you can do |
| --- | --- |
| **Market** | Live LTP, change, change % and day range for all 10 stocks. Each LTP cell flashes green or red on a tick. A breadth bar shows how many stocks are advancing vs declining. Tap a row to trade. |
| **Watchlists** | Create, rename and delete multiple watchlists (⋮ menu or the chips). Add stocks with the picker FAB, drag the handle to reorder, swipe left to remove (with Undo). Tap a row to open the ticket. |
| **Holdings** | Summary card (invested, current value, total P&L ₹ and %), then rows showing qty, avg cost, LTP, current value and P&L. Sort by P&L (default, high → low), symbol, or current value. Pick the active sort again to flip its direction. |
| **Orders** | Executed order history with wallet balance. Sells show realised P&L. |

The **feed chip** in every app bar (e.g. `20 ticks/s`) opens the feed settings: pause/resume, tick rate per stock (0.5 – 20/s, where 5+ is stress level), a toggle for Flutter's performance overlay to check for jank, and **Reset demo account**.

## Architecture

```
lib/
  main.dart                     entry point
  app/                          composition root, DI scope, theme, navigation shell
  core/
    money/                      Money (integer paise) and Percent (basis points)
    persistence/                KeyValueStore port + SharedPreferences / in-memory adapters
    config/app_config.dart      tick rate, starting balance, limits
    result.dart                 Ok / Err for user-facing operations
  features/
    market/      domain/ (Stock, Quote, MarketFeed)  data/ (MockMarketFeed, QuoteStore)  presentation/
    trading/     domain/ (Order, Holding, Portfolio, validation)  data/  application/ (PortfolioController)  presentation/
    watchlist/   domain/  data/  application/ (WatchlistController)  presentation/
    holdings/    application/ (HoldingsViewModel)  presentation/
  shared/        formatting + reusable widgets (QuoteBuilder, PriceFlash, EmptyState…)
```

Each feature is split into **domain** (pure Dart models and rules), **data** (persistence and the feed), **application** (ChangeNotifier controllers) and **presentation** (widgets). State management uses only Flutter primitives: `ChangeNotifier`, `ValueNotifier` and `ListenableBuilder`, with an `InheritedWidget` (`AppScope`) for dependency injection. The only runtime dependency is `shared_preferences`.

### Market data: one source of truth

- **`MarketFeed`** is an interface. The UI never sees the implementation, so the mock could be swapped for a WebSocket feed without changing any widgets.
- **`MockMarketFeed`** generates a mean-reverting random walk (Box–Muller noise) per stock.
  - Prices snap to the NSE 5-paise tick size and stay within ±8% of the previous close.
  - Ticks land on random stocks, so arrival is irregular like a real feed rather than lockstep.
  - Per-tick volatility scales with `1/√rate`, so prices move at the same speed per second at any tick rate; only the granularity changes.
  - The tick rate is configurable via `AppConfig.defaultTicksPerSecondPerStock` and at runtime from feed settings.
  - At high rates the timer never drops below a 16 ms period; it emits several ticks per callback instead.
- **`QuoteStore`** is the *only* thing that consumes the feed. It holds one `ValueListenable<Quote>` per symbol, and every widget showing a price subscribes through `QuoteBuilder`.

### Real-time performance

- **Per-symbol subscriptions.** A tick for SBIN rebuilds only the SBIN cells. Tests verify this with Flutter's rebuild hook.
- **Frame-coalesced publishing.** Ticks update an internal "latest" map immediately but are published to listeners at most once per frame. At 200 ticks/s, the UI cost is still at most one rebuild per changed symbol per frame. Ticks that change nothing visible are not published at all.
- **Minimal rebuild scope.**
  - Static parts of each row (symbol, name, quantity, cost) sit outside the subscription.
  - `PriceFlash` animates only a background `DecoratedBox` and reuses its child for every animation frame.
  - List items get `RepaintBoundary`s automatically from the list views.
- **Tabular figures.** Digits are fixed width, so a changing price never shifts neighbouring text sideways.
- **Holdings re-sort without churn.**
  - `HoldingsViewModel` re-sorts on price changes but notifies only when the *row order* actually changes, e.g. when a holding crosses from loss to gain.
  - Rows are keyed, so they keep their state when they move.
  - Ties break on symbol, so equal rows don't swap back and forth.
- **No stale data.** Only the visible tab is built. Returning to a tab reads the store's current quotes. Reordered or recycled rows are keyed by symbol and re-subscribe if their symbol changes. Removed rows unsubscribe when disposed.

### Money and decimals

- **`Money` stores integer paise**, so there's no floating point anywhere in prices, balances, values or P&L. `0.1 + 0.2 == 0.3` holds, and a thousand ₹0.10 additions equal exactly ₹100.
- **Holdings store the exact invested total**, not an average price. The average (e.g. ₹300.01 / 3) would need fractional paise, so it's derived for display only and P&L never inherits its rounding.
- **Partial sells** remove cost proportionally: `invested × sold / held`, rounded half away from zero, with `BigInt` intermediates so it can't overflow. Selling the entire position removes the holding exactly.
- **Percentages** are integer basis points.
- **Indian digit grouping** throughout, e.g. `₹12,34,567.80`.
- **The holdings summary always equals the sum of its rows.** Both read the same published quotes, and integer sums are exact.

### Orders

- A market order fills at the **latest tick at the moment of submission**. That's `QuoteStore.latestQuote`, which includes a tick that arrived since the last painted frame.
- Validation runs live on the ticket, re-running as the LTP moves. It runs again inside `PortfolioController.placeMarketOrder`, so a price move between viewing and tapping can't overdraw the wallet.
- The wallet, holdings and order history are saved as **one snapshot** *before* the new state becomes visible. If saving fails, nothing is executed and the user sees an error, so the three can never disagree.
- Double-submits are blocked in both the UI and the controller.

## Error and edge-case handling

- **Quantity input** rejects empty, non-numeric, fractional (`1.5`, `2.0`), zero, negative and over-limit (> 1,00,000) values, each with its own inline message. Submit stays disabled until the input is valid.
- **Buy** is blocked when the value exceeds the balance; the error names both amounts. **Sell** is blocked when you hold none, or more than you hold.
- **Watchlist names** are trimmed, must be non-empty, at most 24 characters and unique (case-insensitive). There's a cap of 10 watchlists, and deletes ask for confirmation.
- **Corrupt or unexpected saved data** (bad JSON, wrong types, unknown or duplicate symbols) is sanitised or replaced with defaults instead of crashing on launch.
- **If platform storage can't open**, the app falls back to in-memory storage and tells the user.
- **Empty states** for no watchlists, an empty watchlist, no holdings and no orders.
- **Watchlist saves are serialised**, so a slow write can never overwrite a newer one.
- **Long figures scale down** instead of overflowing on narrow screens.

## Testing

- **Unit tests:**
  - Money and Percent arithmetic, rounding, formatting and drift.
  - Feed grid, band and rate accuracy at 1, 5 and 20 ticks/s using `fake_async`.
  - QuoteStore isolation, coalescing and direction.
  - Order validation.
  - Portfolio buy, average cost, partial and full sell, rejections, persistence, failed-save rollback and corrupt data.
  - Watchlist CRUD, reorder, picker merge, persistence and sanitising.
- **Widget tests:** every "expected scenario" in the brief.
  - Only the ticked cell rebuilds; flash direction and colour; prices are current after switching tabs.
  - Identical prices across watchlists; correct binding after reorder; removed rows stop updating.
  - Empty states; live order value on the ticket; blocked orders.
  - P&L sort reordering; summary equals the sum of rows; restart persistence.
  - Bursts of 100 ticks per frame with all 10 stocks held.

## Assumptions

- The market is always open, and the session starts at each stock's reference (previous-close) price.
- Starting wallet is ₹10,00,000. Orders are market orders only, with no brokerage or taxes. Average cost is the weighted average of buys.
- Feed settings (tick rate, pause) are debug controls and aren't persisted. Everything else persists via `shared_preferences` under versioned keys.
