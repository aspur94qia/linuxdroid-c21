#!/usr/bin/env python3
"""Local ARM64 scalper starter. Safe by default: paper trading only."""
import argparse, json, time, urllib.request
from datetime import datetime, timezone

class PaperBroker:
    def __init__(self, balance): self.balance=balance; self.position=None
    def place(self, side, price, size):
        if self.position is not None: return {"ok":False,"reason":"position already open"}
        self.position={"side":side,"entry":price,"size":size,"time":datetime.now(timezone.utc).isoformat()}
        return {"ok":True,"position":self.position}
    def close(self, price):
        if not self.position: return None
        p=self.position; pnl=(price-p["entry"])*p["size"]*(1 if p["side"]=="BUY" else -1)
        self.balance+=pnl; self.position=None
        return {"closed":p,"exit":price,"pnl":round(pnl,5),"balance":round(self.balance,2)}

def ema(values, period):
    k=2/(period+1); out=[]
    for i,v in enumerate(values): out.append(v if i==0 else v*k+out[-1]*(1-k))
    return out

def fetch_binance(symbol, interval, limit):
    url=f"https://api.binance.com/api/v3/klines?symbol={symbol}&interval={interval}&limit={limit}"
    req=urllib.request.Request(url,headers={"User-Agent":"LocalScalper/0.1"})
    with urllib.request.urlopen(req,timeout=15) as r: raw=json.loads(r.read())
    return [{"time":x[0],"open":float(x[1]),"high":float(x[2]),"low":float(x[3]),"close":float(x[4])} for x in raw]

def main():
    ap=argparse.ArgumentParser()
    ap.add_argument("--symbol",default="BTCUSDT")
    ap.add_argument("--interval",default="1m")
    ap.add_argument("--balance",type=float,default=1000)
    ap.add_argument("--size",type=float,default=0.001)
    ap.add_argument("--once",action="store_true")
    a=ap.parse_args(); broker=PaperBroker(a.balance); last=None
    print("LOCAL SCALPER | PAPER MODE ONLY | no real orders",flush=True)
    print(f"Market data: Binance public feed | {a.symbol} {a.interval}",flush=True)
    while True:
        try:
            candles=fetch_binance(a.symbol,a.interval,100)
            closes=[c["close"] for c in candles]
            fast,slow=ema(closes,9),ema(closes,21)
            signal="BUY" if fast[-2]<=slow[-2] and fast[-1]>slow[-1] else "SELL" if fast[-2]>=slow[-2] and fast[-1]<slow[-1] else "WAIT"
            price=closes[-1]
            print(datetime.now().strftime("%Y-%m-%d %H:%M:%S"),"price",price,"signal",signal,flush=True)
            if signal in ("BUY","SELL") and signal!=last:
                if broker.position: print("CLOSE",broker.close(price),flush=True)
                print("PAPER ORDER",broker.place(signal,price,a.size),flush=True)
            last=signal
        except Exception as e: print("DATA/ENGINE ERROR:",e,flush=True)
        if a.once: break
        time.sleep(15)

if __name__=="__main__": main()
