# Local Scalper Engine (ARM64)

This is a local, rootless Linux userspace engine intended to be packaged inside the Android app.

## Current build scope
- Python 3 engine runs locally on the phone.
- Public Binance candle feed (no API key) is used for the initial smoke-test market data.
- EMA 9/21 cross signal loop.
- PaperBroker only. It does not send real orders and cannot connect to an MT5 Android account.
- Default mode is paper trading; do not treat its output as a trading recommendation.

## Run
```sh
/opt/scalper/run-paper.sh --symbol BTCUSDT --interval 1m
```

A live broker adapter is intentionally not enabled until its protocol, authentication and order lifecycle can be implemented and tested. MT5 Android does not host desktop Expert Advisors.
