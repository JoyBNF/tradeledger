# TradeLedger (Desktop + Android)

A simple trading ledger with P&L reports and month-end fee/tax audit.

## Quick Run (developer)

1. Install Flutter (3.22+).
2. `flutter pub get`
3. Run Desktop: `flutter run -d windows` (or `macos`/`linux`)
4. Run Android: connect a device → `flutter run -d android`

## Supabase Sync (optional)
- Create tables: instruments, transactions, splits, lots, prices (add `user_id` text column).
- Enable RLS with policy `user_id = auth.uid()` (or your static ID while testing).
- In the app → Settings: paste Supabase URL, anon key, and your User ID → Save → Push Now.

## Import
Use the **Import** tab to post a broker CSV with headers like:
`date, symbol, side, qty, price, brokerage, stt, gst, stamp, exchange, type, strategy`

Strategy column becomes `strategy=...` tag for strategy-wise P&L.
