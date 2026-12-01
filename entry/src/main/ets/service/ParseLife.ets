import { Want } from '@kit.AbilityKit';
import {
  clock,
  lots,
  marketStatusLabel,
  money,
  plainNumber,
  pnlKind,
  qty,
  sideLabel
} from '../common/Format';
import { InboxRow, PositionRow, QuoteRow, REMINDERS_ACTION, TradeRow } from '../model/AppModel';

export class GoldViewData {
  marketLabel: string = '';
  marketDetail: string = '';
  quotes: QuoteRow[] = [];
  trades: TradeRow[] = [];
  summary: string = '';
}

export class StockViewData {
  state: string = 'ok';
  message: string = '';
  navText: string = '—';
  cashText: string = '—';
  stockValueText: string = '—';
  dayChangeText: string = '—';
  dayKind: string = 'flat';
  unrealizedText: string = '—';
  unrealizedKind: string = 'flat';
  positions: PositionRow[] = [];
}

export class DeviceResult {
  ok: boolean = false;
  deviceId: string = '';
}

class StoredInboxItem {
  id: string = '';
  title: string = '';
  body: string = '';
  group: string = '';
  created_at: string = '';
  source: string = '';
  reminder_id: string = '';
  local_only: boolean = false;
}

function num(value: ESObject): number | null {
  if (typeof value === 'number' && Number.isFinite(value)) {
    return value;
  }
  return null;
}

function text(value: ESObject): string {
  if (typeof value === 'string') {
    return value;
  }
  if (typeof value === 'number') {
    return `${value}`;
  }
  return '';
}

function flag(value: ESObject): boolean {
  return value === true;
}

function isFalse(value: ESObject): boolean {
  return value === false;
}

function asObject(value: ESObject): ESObject | null {
  if (value === null || value === undefined) {
    return null;
  }
  if (typeof value !== 'object') {
    return null;
  }
  if (Array.isArray(value)) {
    return null;
  }
  return value as ESObject;
}

function asArray(value: ESObject): ESObject[] | null {
  if (!Array.isArray(value)) {
    return null;
  }
  return value as ESObject[];
}

function parseJson(raw: string, failure: string): ESObject {
  try {
    const parsed: ESObject = JSON.parse(raw) as ESObject;
    if (parsed === null || typeof parsed !== 'object' || Array.isArray(parsed)) {
      throw new Error(failure);
    }
    return parsed;
  } catch (error) {
    if (error instanceof Error && error.message === failure) {
      throw error;
    }
    throw new Error(failure);
  }
}

function errorTextFrom(body: ESObject): string {
  const detail = text(body['detail']);
  if (detail.length > 0) {
    return detail;
  }
  return text(body['message']);
}

function cleanError(value: string): string {
  if (value === 'null' || value === 'undefined') {
    return '';
  }
  return value;
}

export function parseGold(raw: string): GoldViewData {
  const body = parseJson(raw, '黄金响应不是 JSON，不能当成空仓');
  const nestedMarket = asObject(body['market']);
  let marketBody: ESObject = body;
  if (nestedMarket !== null) {
    marketBody = nestedMarket;
  }
  const nestedDeals = asObject(body['deals']);
  let dealsBody: ESObject = body;
  if (nestedDeals !== null) {
    dealsBody = nestedDeals;
  } else if (asArray(body['trades']) === null && nestedMarket !== null && asArray(nestedMarket['trades']) !== null) {
    dealsBody = nestedMarket;
  }
  const view = parseMarketObject(marketBody);
  const deals = parseDealsObject(dealsBody, view.quotes);
  view.trades = deals.trades;
  view.summary = deals.summary;
  return view;
}

function parseMarketObject(body: ESObject): GoldViewData {
  const data = new GoldViewData();
  const status = text(body['status']);
  data.marketLabel = marketStatusLabel(status);
  const account = text(body['account_id']);
  const environment = text(body['environment']);
  const lastError = cleanError(text(body['last_error']));
  const connected = flag(body['connected']);
  const parts: string[] = [];
  if (environment.length > 0) {
    parts.push(environment);
  }
  if (account.length > 0) {
    parts.push(account);
  }
  parts.push(connected ? '已连接' : '未连接');
  if (lastError.length > 0) {
    parts.push(lastError);
  }
  data.marketDetail = parts.join(' · ');
  const quotesObj = asObject(body['quotes']);
  if (quotesObj !== null) {
    const quotesRecord: Record<string, ESObject> = quotesObj as Record<string, ESObject>;
    const keys: string[] = Object.keys(quotesRecord);
    keys.sort();
    for (let index = 0; index < keys.length; index++) {
      const found: ESObject | undefined = quotesRecord[keys[index]];
      if (found === undefined) {
        continue;
      }
      const item = asObject(found);
      if (item === null) {
        continue;
      }
      const row = new QuoteRow();
      const symbol = text(item['symbol']);
      row.symbol = symbol.length > 0 ? symbol : keys[index];
      const bid = num(item['bid']);
      const ask = num(item['ask']);
      row.bid = bid === null ? Number.NaN : bid;
      row.ask = ask === null ? Number.NaN : ask;
      row.bidText = plainNumber(bid, 2);
      row.askText = plainNumber(ask, 2);
      row.spreadText = plainNumber(num(item['spread']), 2);
      row.timeText = clock(text(item['datetime_utc']));
      data.quotes.push(row);
    }
  }
  return data;
}

function parseDealsObject(body: ESObject, quotes: QuoteRow[]): GoldViewData {
  const data = new GoldViewData();
  const stats = asObject(body['stats']);
  if (stats !== null) {
    const openTrades = num(stats['open_trades']);
    const net = num(stats['total_net_profit']);
    const openText = openTrades === null ? '—' : `${openTrades}`;
    data.summary = `未平 ${openText} · 已平净盈亏 ${money(net)}`;
  }
  const trades = asArray(body['trades']);
  if (trades === null) {
    const reason = errorTextFrom(body);
    if (reason.length > 0) {
      throw new Error(reason);
    }
    throw new Error('黄金响应里没有 trades，不能当成空仓');
  }
  for (let index = 0; index < trades.length; index++) {
    const item = asObject(trades[index]);
    if (item === null) {
      continue;
    }
    const status = text(item['status']);
    const openVolume = num(item['open_volume']);
    const isOpen = status === 'open' || (openVolume !== null && openVolume > 0);
    if (!isOpen) {
      continue;
    }
    const row = new TradeRow();
    const tradeKey = text(item['trade_key']);
    row.key = tradeKey.length > 0 ? tradeKey : `${index}`;
    row.symbol = text(item['symbol_name']);
    const side = text(item['side']);
    row.sideLabel = sideLabel(side);
    const volume = openVolume !== null && openVolume > 0 ? openVolume : num(item['volume']);
    row.lots = lots(volume);
    const openPrice = num(item['open_price']);
    row.openPrice = plainNumber(openPrice, 2);
    const quote = findQuote(quotes, row.symbol);
    const mark = executablePrice(side, quote);
    row.currentPrice = plainNumber(mark, 2);
    const delta = priceDelta(side, openPrice, mark);
    if (delta === null) {
      row.floatText = quote === null ? '暂无对应报价' : '—';
    } else {
      row.floatText = `${money(delta)} 价格`;
    }
    row.floatKind = pnlKind(delta);
    const label = text(item['label']).trim();
    row.label = label.length > 0 ? label : '手动订单';
    row.openedAt = clock(text(item['opened_at']));
    row.statusLabel = status === 'partial' ? '部分平仓' : '持仓中';
    data.trades.push(row);
  }
  return data;
}

export function parseStock(raw: string): StockViewData {
  const root = parseJson(raw, '股票响应不是 JSON，不能当成空仓');
  const nested = asObject(root['overview']);
  let body: ESObject = root;
  if (nested !== null) {
    body = nested;
  }
  const data = new StockViewData();
  const summary = asObject(body['summary']);
  const configured = readConfigured(body, summary);
  const lastError = readLastError(body);
  const currency = summary === null ? '' : text(summary['base_currency']);
  if (summary !== null) {
    data.navText = withCurrency(num(summary['total_nav']), currency, false);
    data.cashText = withCurrency(num(summary['total_cash']), currency, false);
    data.stockValueText = withCurrency(num(summary['stock_value']), currency, false);
    const day = num(summary['day_change']);
    const dayPct = num(summary['day_change_pct']);
    data.dayKind = pnlKind(day);
    const dayPctText = dayPct === null ? '' : ` (${money(dayPct)}%)`;
    data.dayChangeText = `${money(day)}${dayPctText}`;
    const unrealized = num(summary['unrealized_pnl']);
    data.unrealizedKind = pnlKind(unrealized);
    data.unrealizedText = withCurrency(unrealized, currency, true);
  }
  const positionsObj = asArray(body['positions']);
  if (positionsObj === null) {
    const reason = errorTextFrom(body);
    if (reason.length > 0) {
      throw new Error(reason);
    }
    throw new Error('股票响应里没有 positions，不能当成空仓或未配置');
  }
  const positions: PositionRow[] = [];
  for (let index = 0; index < positionsObj.length; index++) {
    const item = asObject(positionsObj[index]);
    if (item === null) {
      continue;
    }
    const row = new PositionRow();
    const symbol = text(item['symbol']);
    const conid = text(item['conid']);
    row.key = `${symbol}-${conid}-${index}`;
    row.symbol = symbol.length > 0 ? symbol : '—';
    row.sideLabel = sideLabel(text(item['side']));
    row.qty = qty(num(item['position']));
    row.mark = plainNumber(num(item['mark_price']), 2);
    row.marketValue = plainNumber(num(item['position_value']), 2);
    const cost = num(item['cost_basis']);
    row.cost = cost === null ? plainNumber(num(item['open_price']), 2) : plainNumber(cost, 2);
    const pnl = num(item['unrealized_pnl']);
    row.pnl = money(pnl);
    row.pnlKind = pnlKind(pnl);
    row.currency = text(item['currency']);
    positions.push(row);
  }
  data.positions = positions;
  if (!configured) {
    data.state = 'unconfigured';
    data.message = 'IBKR 还没有配置。这不是空仓。';
  } else if (lastError.length > 0 && positions.length === 0) {
    data.state = 'sync_failed';
    data.message = `同步失败：${lastError}`;
  } else if (lastError.length > 0) {
    data.state = 'sync_failed';
    data.message = `同步失败：${lastError}。下面是接口带回的持仓，不是一次成功的同步。`;
  } else if (positions.length === 0) {
    data.state = 'empty';
    data.message = '接口已返回，当前没有股票持仓。';
  } else {
    data.state = 'ok';
    data.message = '';
  }
  return data;
}

function readConfigured(body: ESObject, summary: ESObject | null): boolean {
  if (summary !== null && isBoolean(summary['configured'])) {
    return flag(summary['configured']);
  }
  return flag(body['configured']);
}

function isBoolean(value: ESObject): boolean {
  return typeof value === 'boolean';
}

function readLastError(body: ESObject): string {
  const sync = asObject(body['sync_status']);
  if (sync !== null) {
    const fromSync = cleanError(text(sync['last_error']));
    if (fromSync.length > 0) {
      return fromSync;
    }
  }
  return cleanError(text(body['last_error']));
}

export function parseInbox(raw: string): InboxRow[] {
  const body = parseJson(raw, '收件箱响应不是 JSON，不能当成没有消息');
  const items = asArray(body['items']);
  if (items === null) {
    const reason = errorTextFrom(body);
    if (reason.length > 0) {
      throw new Error(reason);
    }
    throw new Error('收件箱响应里没有 items，不能当成没有消息');
  }
  return rowsFromList(items, false);
}

export function parseInboxCache(raw: string): InboxRow[] {
  if (raw.length === 0) {
    return [];
  }
  try {
    const parsed: ESObject = JSON.parse(raw) as ESObject;
    const list = asArray(parsed);
    if (list === null) {
      return [];
    }
    return rowsFromList(list, true);
  } catch (ignore) {
    return [];
  }
}

export function serializeInbox(rows: InboxRow[]): string {
  const list: StoredInboxItem[] = [];
  for (let index = 0; index < rows.length; index++) {
    const row = rows[index];
    const item = new StoredInboxItem();
    item.id = row.id;
    item.title = row.title;
    item.body = row.body;
    item.group = row.group;
    item.created_at = row.createdAt;
    item.source = row.source;
    item.reminder_id = row.reminderId;
    item.local_only = row.localOnly;
    list.push(item);
  }
  return JSON.stringify(list);
}

export function mergeInbox(primary: InboxRow[], extra: InboxRow[]): InboxRow[] {
  const merged: InboxRow[] = [];
  const seen: Record<string, boolean> = {};
  appendInbox(merged, seen, primary);
  appendInbox(merged, seen, extra);
  merged.sort((left: InboxRow, right: InboxRow): number => {
    return timeValue(right.createdAt) - timeValue(left.createdAt);
  });
  if (merged.length > 200) {
    return merged.slice(0, 200);
  }
  return merged;
}

export function subtractInbox(local: InboxRow[], server: InboxRow[]): InboxRow[] {
  const seen: Record<string, boolean> = {};
  for (let index = 0; index < server.length; index++) {
    seen[server[index].id] = true;
  }
  const kept: InboxRow[] = [];
  for (let index = 0; index < local.length; index++) {
    const row = local[index];
    if (seen[row.id] === true) {
      continue;
    }
    kept.push(row);
  }
  return kept;
}

export function parseDevice(raw: string): DeviceResult {
  const result = new DeviceResult();
  if (raw.trim().length === 0) {
    result.ok = true;
    return result;
  }
  const body = parseJson(raw, '设备注册响应不是 JSON');
  result.deviceId = text(body['device_id']);
  result.ok = !isFalse(body['ok']);
  return result;
}

export function parseAccepted(raw: string): boolean {
  if (raw.trim().length === 0) {
    return true;
  }
  const body = parseJson(raw, '测试推送响应不是 JSON');
  return !isFalse(body['ok']);
}

export function inboxFromData(data: string): InboxRow | null {
  const trimmed = data.trim();
  if (trimmed.length === 0) {
    return null;
  }
  if (trimmed.startsWith('{')) {
    try {
      const body: ESObject = JSON.parse(trimmed) as ESObject;
      const objectBody = asObject(body);
      if (objectBody !== null) {
        const row = rowFromObject(objectBody, 0, true);
        if (row !== null) {
          row.localOnly = true;
          if (row.source === 'life') {
            row.source = 'local';
          }
          return row;
        }
      }
    } catch (ignore) {
    }
  }
  const row = new InboxRow();
  row.localOnly = true;
  row.source = 'local';
  row.body = trimmed;
  return finishLocalRow(row);
}

export function inboxFromWant(want: Want): InboxRow | null {
  const embedded = readWantString(want, 'data');
  if (embedded.startsWith('{')) {
    const fromData = inboxFromData(embedded);
    if (fromData !== null) {
      fillWantGaps(fromData, want);
      return fromData;
    }
  }
  const row = new InboxRow();
  row.id = readWantString(want, 'id');
  row.title = readWantString(want, 'title');
  row.body = readWantString(want, 'body');
  row.group = readWantString(want, 'group');
  row.createdAt = readWantString(want, 'created_at');
  row.source = readWantString(want, 'source');
  row.reminderId = readWantString(want, 'reminder_id');
  row.localOnly = true;
  if (row.title.length === 0 && row.body.length === 0 && row.id.length === 0) {
    return null;
  }
  return finishLocalRow(row);
}

export function wantOpensInbox(want: Want): boolean {
  if (want.action === REMINDERS_ACTION) {
    return true;
  }
  const tab = readWantString(want, 'tab');
  if (tab === 'reminders' || tab === 'inbox') {
    return true;
  }
  if (readWantString(want, 'reminder_id').length > 0) {
    return true;
  }
  if (readWantString(want, 'title').length > 0 || readWantString(want, 'body').length > 0) {
    return true;
  }
  return false;
}

export function readWantString(want: Want, key: string): string {
  const parameters = want.parameters;
  if (parameters === undefined) {
    return '';
  }
  return objectToText(parameters[key]);
}

function objectToText(value: Object | undefined | null): string {
  if (value === undefined || value === null) {
    return '';
  }
  if (typeof value === 'string') {
    return value;
  }
  if (typeof value === 'number' || typeof value === 'boolean') {
    return `${value}`;
  }
  return '';
}

function fillWantGaps(row: InboxRow, want: Want): void {
  const title = readWantString(want, 'title');
  if ((row.title.length === 0 || row.title === '推送') && title.length > 0) {
    row.title = title;
  }
  const body = readWantString(want, 'body');
  if (row.body.length === 0 && body.length > 0) {
    row.body = body;
  }
  const id = readWantString(want, 'id');
  if (row.id.length === 0 && id.length > 0) {
    row.id = id;
  }
  const group = readWantString(want, 'group');
  if (row.group.length === 0 && group.length > 0) {
    row.group = group;
  }
  const createdAt = readWantString(want, 'created_at');
  if (createdAt.length > 0) {
    row.createdAt = createdAt;
  }
  const source = readWantString(want, 'source');
  if (source.length > 0) {
    row.source = source;
  }
  const reminderId = readWantString(want, 'reminder_id');
  if (row.reminderId.length === 0 && reminderId.length > 0) {
    row.reminderId = reminderId;
  }
}

function rowsFromList(list: ESObject[], trustLocalFlag: boolean): InboxRow[] {
  const rows: InboxRow[] = [];
  for (let index = 0; index < list.length; index++) {
    const item = asObject(list[index]);
    if (item === null) {
      continue;
    }
    const row = rowFromObject(item, index, trustLocalFlag);
    if (row !== null) {
      rows.push(row);
    }
  }
  return rows;
}

function rowFromObject(body: ESObject, index: number, trustLocalFlag: boolean): InboxRow | null {
  const row = new InboxRow();
  row.id = text(body['id']);
  row.title = text(body['title']);
  row.body = text(body['body']);
  row.group = text(body['group']);
  row.createdAt = text(body['created_at']);
  row.source = text(body['source']);
  row.reminderId = text(body['reminder_id']);
  row.localOnly = trustLocalFlag && flag(body['local_only']);
  if (row.title.length === 0 && row.body.length === 0 && row.id.length === 0) {
    return null;
  }
  return finishLocalRow(row);
}

function finishLocalRow(row: InboxRow): InboxRow {
  // A missing created_at is filled in for display only. The id uses the
  // timestamp from the payload, or none, so a foreground delivery and the
  // later tap stay one row.
  const providedAt = row.createdAt;
  if (row.createdAt.length === 0) {
    row.createdAt = new Date().toISOString();
  }
  if (row.source.length === 0) {
    row.source = row.localOnly ? 'local' : 'life';
  }
  if (row.title.length === 0) {
    row.title = '推送';
  }
  if (row.id.length === 0) {
    row.id = `local:${providedAt}:${row.reminderId}:${row.group}:${row.title}:${row.body}`;
  }
  return row;
}

function appendInbox(target: InboxRow[], seen: Record<string, boolean>, rows: InboxRow[]): void {
  for (let index = 0; index < rows.length; index++) {
    const row = rows[index];
    if (row.id.length === 0 || seen[row.id] === true) {
      continue;
    }
    seen[row.id] = true;
    target.push(row);
  }
}

function timeValue(iso: string): number {
  const parsed = Date.parse(iso);
  if (Number.isNaN(parsed)) {
    return 0;
  }
  return parsed;
}

function withCurrency(value: number | null, currency: string, signed: boolean): string {
  const amount = signed ? money(value) : plainNumber(value, 2);
  if (amount === '—' || currency.length === 0) {
    return amount;
  }
  return `${amount} ${currency}`;
}

function findQuote(quotes: QuoteRow[], symbol: string): QuoteRow | null {
  const target = symbol.toUpperCase();
  for (let index = 0; index < quotes.length; index++) {
    if (quotes[index].symbol.toUpperCase() === target) {
      return quotes[index];
    }
  }
  return null;
}

function executablePrice(side: string, quote: QuoteRow | null): number | null {
  if (quote === null) {
    return null;
  }
  const upper = side.toUpperCase();
  if (upper === 'BUY' || upper === 'LONG') {
    return Number.isFinite(quote.bid) ? quote.bid : null;
  }
  if (upper === 'SELL' || upper === 'SHORT') {
    return Number.isFinite(quote.ask) ? quote.ask : null;
  }
  if (Number.isFinite(quote.bid) && Number.isFinite(quote.ask)) {
    return (quote.bid + quote.ask) / 2;
  }
  return null;
}

function priceDelta(side: string, openPrice: number | null, mark: number | null): number | null {
  if (openPrice === null || mark === null) {
    return null;
  }
  const upper = side.toUpperCase();
  if (upper === 'SELL' || upper === 'SHORT') {
    return openPrice - mark;
  }
  return mark - openPrice;
}
