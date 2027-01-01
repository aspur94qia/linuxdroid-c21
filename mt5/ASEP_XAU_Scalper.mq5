// ASEP XAUUSD Scalper - MT5 EA
// Attach to XAUUSD M5. H1 MACD turning-point trend filter; M5 same-direction re-turn entries.
// No fixed TP: positions close when the confirmed H1 trend reverses.
#property strict
#property version   "1.00"
#property description "H1/M5 MACD turning-point scalper with swing SL and H1 reversal exit"

#include <Trade/Trade.mqh>
CTrade trade;

input double InpLots = 0.01;
input int    InpMaxPositions = 3;
input int    InpMaxSpreadPoints = 100;
input int    InpSwingLookback = 6;
input int    InpSLBufferPoints = 50;
input ulong  InpMagic = 270101;
input int    InpDeviationPoints = 30;
input bool   InpEnableBuy = true;
input bool   InpEnableSell = true;

int hMacdM5 = INVALID_HANDLE;
int hMacdH1 = INVALID_HANDLE;
datetime lastM5Bar = 0;
datetime lastH1Bar = 0;
int trend = 0; // +1 buy, -1 sell, 0 not yet confirmed
string trendKey;

double MacdValue(const int handle,const int shift)
{
   double v[];
   ArraySetAsSeries(v,true);
   if(CopyBuffer(handle,0,shift,1,v)!=1) return EMPTY_VALUE;
   return v[0];
}

// A turn is confirmed only after three fully closed bars have moved away from the pivot.
bool ConfirmTurn(const int handle,const int direction)
{
   double p=MacdValue(handle,5);
   double a=MacdValue(handle,4);
   double b=MacdValue(handle,3);
   double c=MacdValue(handle,2);
   double d=MacdValue(handle,1);
   if(p==EMPTY_VALUE || a==EMPTY_VALUE || b==EMPTY_VALUE || c==EMPTY_VALUE || d==EMPTY_VALUE) return false;
   if(direction<0) return (a>p && a>b && b>c && c>d);
   return (a<p && a<b && b<c && c<d);
}

int CountPositions()
{
   int n=0;
   for(int i=PositionsTotal()-1;i>=0;i--)
   {
      ulong ticket=PositionGetTicket(i);
      if(ticket>0 && PositionGetString(POSITION_SYMBOL)==_Symbol &&
         (ulong)PositionGetInteger(POSITION_MAGIC)==InpMagic) n++;
   }
   return n;
}

void CloseAllEA()
{
   for(int i=PositionsTotal()-1;i>=0;i--)
   {
      ulong ticket=PositionGetTicket(i);
      if(ticket>0 && PositionGetString(POSITION_SYMBOL)==_Symbol &&
         (ulong)PositionGetInteger(POSITION_MAGIC)==InpMagic)
         trade.PositionClose(ticket);
   }
}

double NormalizeLots(double lots)
{
   double minv=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MIN);
   double maxv=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MAX);
   double step=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_STEP);
   lots=MathMax(minv,MathMin(maxv,lots));
   if(step>0) lots=MathFloor(lots/step)*step;
   return NormalizeDouble(lots,2);
}

bool SpreadOK()
{
   double ask=SymbolInfoDouble(_Symbol,SYMBOL_ASK);
   double bid=SymbolInfoDouble(_Symbol,SYMBOL_BID);
   return ((ask-bid)/_Point <= InpMaxSpreadPoints);
}

void UpdateH1Trend()
{
   datetime t=iTime(_Symbol,PERIOD_H1,0);
   if(t==0 || t==lastH1Bar) return;
   lastH1Bar=t;
   int old=trend;
   if(ConfirmTurn(hMacdH1,-1)) trend=-1;
   else if(ConfirmTurn(hMacdH1,1)) trend=1;
   if(trend!=old && trend!=0)
   {
      GlobalVariableSet(trendKey,trend);
      if(old!=0) CloseAllEA();
      Print("H1 trend changed to ",(trend>0?"BUY":"SELL"),"; EA positions closed on reversal.");
   }
}

double SwingStop(const int direction)
{
   double x=(direction<0 ? -DBL_MAX : DBL_MAX);
   for(int i=1;i<=InpSwingLookback;i++)
   {
      double v=(direction<0 ? iHigh(_Symbol,PERIOD_M5,i) : iLow(_Symbol,PERIOD_M5,i));
      if(direction<0) x=MathMax(x,v); else x=MathMin(x,v);
   }
   double buffer=InpSLBufferPoints*_Point;
   return NormalizeDouble(direction<0 ? x+buffer : x-buffer,_Digits);
}

void OpenSignal(const int direction)
{
   if(CountPositions()>=InpMaxPositions || !SpreadOK()) return;
   double lots=NormalizeLots(InpLots);
   double sl=SwingStop(direction);
   trade.SetExpertMagicNumber(InpMagic);
   trade.SetDeviationInPoints(InpDeviationPoints);
   bool ok=false;
   if(direction<0 && InpEnableSell)
      ok=trade.Sell(lots,_Symbol,0,sl,0,"H1/M5 MACD SELL");
   if(direction>0 && InpEnableBuy)
      ok=trade.Buy(lots,_Symbol,0,sl,0,"H1/M5 MACD BUY");
   if(ok) Print("Opened ",(direction>0?"BUY":"SELL")," ",DoubleToString(lots,2)," lots; SL=",DoubleToString(sl,_Digits),"; TP follows H1 reversal.");
   else if(direction!=0) Print("Order rejected: ",trade.ResultRetcodeDescription());
}

int OnInit()
{
   hMacdM5=iMACD(_Symbol,PERIOD_M5,12,26,9,PRICE_CLOSE);
   hMacdH1=iMACD(_Symbol,PERIOD_H1,12,26,9,PRICE_CLOSE);
   if(hMacdM5==INVALID_HANDLE || hMacdH1==INVALID_HANDLE) return INIT_FAILED;
   trendKey="ASEP_XAU_TREND_"+_Symbol+"_"+IntegerToString((int)InpMagic);
   if(GlobalVariableCheck(trendKey)) trend=(int)GlobalVariableGet(trendKey);
   trade.SetExpertMagicNumber(InpMagic);
   Print("ASEP XAUUSD Scalper ready. Attach to XAUUSD M5. Initial H1 trend: ",trend);
   return INIT_SUCCEEDED;
}

void OnDeinit(const int reason)
{
   if(hMacdM5!=INVALID_HANDLE) IndicatorRelease(hMacdM5);
   if(hMacdH1!=INVALID_HANDLE) IndicatorRelease(hMacdH1);
}

void OnTick()
{
   UpdateH1Trend();
   datetime t=iTime(_Symbol,PERIOD_M5,0);
   if(t==0 || t==lastM5Bar) return;
   lastM5Bar=t;
   if(trend==-1 && ConfirmTurn(hMacdM5,-1)) OpenSignal(-1);
   if(trend==1 && ConfirmTurn(hMacdM5,1)) OpenSignal(1);
}
