program invest;

{$mode objfpc}
{$H+}
{$codepage utf8}

uses
  {$IFDEF UNIX}
  cwstring,
  {$ENDIF}
  SysUtils, DateUtils;

const
  BrokerRate = 0.15;    // Комиссия брокера, %
  ExchangeRate = 0.01;  // Комиссия биржи, %

var
  Fmt: TFormatSettings;

  PurchaseDate, MaturityDate: TDateTime;
  HoldingDays, CouponCount: Integer;

  CleanPrice, AccruedInterest: Double;
  Nominal, CouponValue: Double;

  PriceWithNKD: Double;
  BrokerFee, ExchangeFee, TotalFees: Double;
  PurchaseCost, CouponTotal, TotalReceipts: Double;
  Profit, TotalYield, AnnualYield: Double;

function ReadNonNegative(const Prompt: string): Double;
var
  S: string;
  Value: Double;
begin
  repeat
    Write(Prompt);
    ReadLn(S);

    // Принимаем и точку, и запятую.
    S := StringReplace(Trim(S), ',', '.', [rfReplaceAll]);

    if TryStrToFloat(S, Value, Fmt) then
      if Value >= 0 then
      begin
        Result := Value;
        Exit;
      end;

    WriteLn('Ошибка: введите число не меньше нуля.');
  until False;
end;

function ReadCouponCount: Integer;
var
  S: string;
  Value: Integer;
begin
  repeat
    Write('Количество будущих купонных выплат: ');
    ReadLn(S);

    if TryStrToInt(Trim(S), Value) then
      if Value >= 0 then
      begin
        Result := Value;
        Exit;
      end;

    WriteLn('Ошибка: введите целое число не меньше нуля.');
  until False;
end;

function ReadDateValue(const Prompt: string): TDateTime;
var
  S: string;
  Value: TDateTime;
begin
  repeat
    Write(Prompt);
    ReadLn(S);

    if TryStrToDate(Trim(S), Value, Fmt) then
    begin
      Result := Value;
      Exit;
    end;

    WriteLn(
      'Ошибка: используйте формат ДД.ММ.ГГГГ, например 13.11.2026.'
    );
  until False;
end;

function Money(const Value: Double): string;
begin
  Result := FormatFloat('0.00', Value, Fmt);
end;

begin
  Fmt := DefaultFormatSettings;
  Fmt.ShortDateFormat := 'dd.mm.yyyy';
  Fmt.DateSeparator := '.';
  Fmt.DecimalSeparator := '.';

  WriteLn('Расчет простой доходности облигации к погашению');
  WriteLn('--------------------------------------------------');
  WriteLn('Все суммы вводятся в рублях на одну облигацию.');
  WriteLn('Комиссия брокера: ', Money(BrokerRate), '%');
  WriteLn('Комиссия биржи:   ', Money(ExchangeRate), '%');
  WriteLn('Комиссии начисляются на цену покупки с НКД.');
  WriteLn('НДФЛ в этом расчете не учитывается.');
  WriteLn;

  PurchaseDate := ReadDateValue('Дата покупки (ДД.ММ.ГГГГ): ');

  repeat
    MaturityDate := ReadDateValue(
      'Дата погашения (ДД.ММ.ГГГГ): '
    );

    if MaturityDate <= PurchaseDate then
      WriteLn('Ошибка: погашение должно быть позже покупки.');
  until MaturityDate > PurchaseDate;

  HoldingDays := DaysBetween(MaturityDate, PurchaseDate);

  WriteLn;
  WriteLn('-------------------- Покупка ---------------------');

  repeat
    CleanPrice := ReadNonNegative(
      'Цена покупки БЕЗ НКД, руб.: '
    );

    AccruedInterest := ReadNonNegative(
      'НКД при покупке, руб.: '
    );

    PriceWithNKD := CleanPrice + AccruedInterest;

    if PriceWithNKD <= 0 then
      WriteLn('Ошибка: цена покупки с НКД должна быть больше нуля.');
  until PriceWithNKD > 0;

  BrokerFee := PriceWithNKD * BrokerRate / 100;
  ExchangeFee := PriceWithNKD * ExchangeRate / 100;

  TotalFees := BrokerFee + ExchangeFee;
  PurchaseCost := PriceWithNKD + TotalFees;

  WriteLn;
  WriteLn('Цена с НКД: ', Money(PriceWithNKD), ' руб.');
  WriteLn('Комиссия брокера: ', Money(BrokerFee), ' руб.');
  WriteLn('Комиссия биржи: ', Money(ExchangeFee), ' руб.');
  WriteLn('Всего комиссий: ', Money(TotalFees), ' руб.');
  WriteLn('Итого расходы: ', Money(PurchaseCost), ' руб.');

  WriteLn;
  WriteLn('--------------- Будущие поступления --------------');

  Nominal := ReadNonNegative(
    'Сумма погашения облигации, руб.: '
  );

  CouponValue := ReadNonNegative(
    'Размер одного купона, руб.: '
  );

  CouponCount := ReadCouponCount;

  CouponTotal := CouponValue * CouponCount;
  TotalReceipts := Nominal + CouponTotal;

  Profit := TotalReceipts - PurchaseCost;

  TotalYield := Profit / PurchaseCost * 100;
  AnnualYield := TotalYield * 365 / HoldingDays;

  WriteLn;
  WriteLn('------------------- Результат --------------------');

  WriteLn('Дней владения: ', HoldingDays);
  WriteLn('Расходы с НКД и комиссиями: ',
    Money(PurchaseCost), ' руб.');

  WriteLn('Количество будущих купонов: ', CouponCount);
  WriteLn('Сумма будущих купонов: ', Money(CouponTotal), ' руб.');
  WriteLn('Сумма погашения: ', Money(Nominal), ' руб.');
  WriteLn('Всего будущих поступлений: ',
    Money(TotalReceipts), ' руб.');

  WriteLn;

  if Profit > 0 then
    WriteLn('Прибыль после комиссий: ', Money(Profit), ' руб.')
  else if Profit < 0 then
    WriteLn('Убыток с учетом комиссий: ', Money(-Profit), ' руб.')
  else
    WriteLn('Прибыль равна нулю.');

  WriteLn('Доходность за весь срок: ', Money(TotalYield), '%');
  WriteLn('Простая годовая доходность: ', Money(AnnualYield), '%');

  WriteLn;
  WriteLn('НДФЛ не рассчитывался и не вычитался.');
  WriteLn('Расчет предполагает одинаковый размер будущих купонов');
  WriteLn('и погашение указанной суммы в конце срока.');
  WriteLn('Количество выплат указывайте по купонному календарю.');
end.