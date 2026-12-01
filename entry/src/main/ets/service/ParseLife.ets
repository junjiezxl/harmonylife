import {
  categoryLabel,
  clock,
  dueTone,
  lots,
  marketStatusLabel,
  money,
  plainNumber,
  pnlKind,
  priorityLabel,
  qty,
  sideLabel,
  sourceLabel
} from '../common/Format';
import { PositionRow, QuoteRow, ReminderRow, TradeRow } from '../model/AppModel';

export class AuthStatusView {
  authenticated: boolean = false;
  setupRequired: boolean = false;
  username: string = '';
}

export class LoginResult {
  username: string = '';
  expiresAt: string = '';
}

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

export class ReminderSummary {
  pendingCount: string = '—';
  dueTodayCount: string = '—';
  overdueCount: string = '—';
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

export function parseAuthStatus(raw: string): AuthStatusView {
  const body: ESObject = JSON.parse(raw) as ESObject;
  const view = new AuthStatusView();
  view.authenticated = flag(body['authenticated']);
  view.setupRequired = flag(body['setup_required']);
  view.username = text(body['username']);
  return view;
}

export function parseLogin(raw: string): LoginResult {
  const body: ESObject = JSON.parse(raw) as ESObject;
  const result = new LoginResult();
  result.username = text(body['username']);
  result.expiresAt = text(body['expires_at']);
  return result;
}

export function parseMarket(raw: string): GoldViewData {
  const body: ESObject = JSON.parse(raw) as ESObject;
  const data = new GoldViewData();
  const status = text(body['status']);
  data.marketLabel = marketStatusLabel(status);
  const account = text(body['account_id']);
  const environment = text(body['environment']);
  const lastError = text(body['last_error']);
  const connected = flag(body['connected']);
  const parts: string[] = [];
  if (environment.length > 0) {
    parts.push(environment);
  }
  if (account.length > 0) {
    parts.push(account);
  }
  parts.push(connected ? '已连接' : '未连接');
  if (lastError.length > 0 && lastError !== 'null') {
    parts.push(lastError);
  }
  data.marketDetail = parts.join(' · ');
  const quotesObj: ESObject = body['quotes'];
  if (quotesObj) {
    const quotesRecord: Record<string, ESObject> = quotesObj as Record<string, ESObject>;
    const keys: string[] = Object.keys(quotesRecord);
    keys.sort();
    for (let index = 0; index < keys.length; index++) {
      const found: ESObject | undefined = quotesRecord[keys[index]];
      if (found === undefined) {
        continue;
      }
      const item: ESObject = found as ESObject;
      if (!item) {
        continue;
      }
      const row = new QuoteRow();
      row.symbol = text(item['symbol']).length > 0 ? text(item['symbol']) : keys[index];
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

export function parseDeals(raw: string, quotes: QuoteRow[]): GoldViewData {
  const body: ESObject = JSON.parse(raw) as ESObject;
  const data = new GoldViewData();
  const stats: ESObject = body['stats'];
  if (stats) {
    const openTrades = num(stats['open_trades']);
    const net = num(stats['total_net_profit']);
    const openText = openTrades === null ? '—' : `${openTrades}`;
    data.summary = `未平 ${openText} · 已平净盈亏 ${money(net)}`;
  }
  const tradesObj: ESObject = body['trades'];
  if (!Array.isArray(tradesObj)) {
    throw new Error('成交响应里没有 trades，不能当成空仓');
  }
  const list: ESObject[] = tradesObj as ESObject[];
  for (let index = 0; index < list.length; index++) {
    const item: ESObject = list[index];
    const status = text(item['status']);
    const openVolume = num(item['open_volume']);
    const isOpen = status === 'open' || (openVolume !== null && openVolume > 0);
    if (!isOpen) {
      continue;
    }
    const row = new TradeRow();
    row.key = text(item['trade_key']).length > 0 ? text(item['trade_key']) : `${index}`;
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
    row.floatText = delta === null ? (quote === null ? '暂无对应报价' : '—') : `${money(delta)} 价格`;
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
  const body: ESObject = JSON.parse(raw) as ESObject;
  const data = new StockViewData();
  const summary: ESObject = body['summary'];
  const sync: ESObject = body['sync_status'];
  const configured = summary ? flag(summary['configured']) : false;
  const lastError = sync ? text(sync['last_error']) : '';
  const currency = summary ? text(summary['base_currency']) : '';
  if (summary) {
    data.navText = withCurrency(num(summary['total_nav']), currency, false);
    data.cashText = withCurrency(num(summary['total_cash']), currency, false);
    data.stockValueText = withCurrency(num(summary['stock_value']), currency, false);
    const day = num(summary['day_change']);
    const dayPct = num(summary['day_change_pct']);
    data.dayKind = pnlKind(day);
    data.dayChangeText = `${money(day)}${dayPct === null ? '' : ` (${money(dayPct)}%)`}`;
    const unrealized = num(summary['unrealized_pnl']);
    data.unrealizedKind = pnlKind(unrealized);
    data.unrealizedText = withCurrency(unrealized, currency, true);
  }
  const positionsObj: ESObject = body['positions'];
  if (!Array.isArray(positionsObj)) {
    throw new Error('股票响应里没有 positions，不能当成空仓');
  }
  const positions: PositionRow[] = [];
  if (Array.isArray(positionsObj)) {
    const list: ESObject[] = positionsObj as ESObject[];
    for (let index = 0; index < list.length; index++) {
      const item: ESObject = list[index];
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
  }
  data.positions = positions;
  if (!configured) {
    data.state = 'unconfigured';
    data.message = 'IBKR 还没有配置。这不是空仓。';
  } else if (lastError.length > 0 && lastError !== 'null' && positions.length === 0) {
    data.state = 'sync_failed';
    data.message = `同步失败：${lastError}`;
  } else if (positions.length === 0) {
    data.state = 'empty';
    data.message = '接口已返回，当前没有股票持仓。';
  } else {
    data.state = 'ok';
    data.message = '';
  }
  return data;
}

export function parseReminderSummary(raw: string): ReminderSummary {
  const body: ESObject = JSON.parse(raw) as ESObject;
  const summary: ESObject = body['reminders_summary'];
  const view = new ReminderSummary();
  if (!summary) {
    return view;
  }
  view.pendingCount = countText(num(summary['pending_count']));
  view.dueTodayCount = countText(num(summary['due_today_count']));
  view.overdueCount = countText(num(summary['overdue_count']));
  return view;
}

export function parseReminders(raw: string): ReminderRow[] {
  const parsed: ESObject = JSON.parse(raw) as ESObject;
  if (!Array.isArray(parsed)) {
    throw new Error('提醒响应不是列表，不能当成没有提醒');
  }
  const list: ESObject[] = parsed as ESObject[];
  const rows: ReminderRow[] = [];
  for (let index = 0; index < list.length; index++) {
    const item: ESObject = list[index];
    const row = new ReminderRow();
    const id = num(item['id']);
    row.id = id === null ? index : id;
    row.title = text(item['title']);
    row.description = text(item['description']);
    const due = text(item['due_at']);
    const status = text(item['status']);
    row.dueText = due.length > 0 ? clock(due) : '无到期时间';
    row.tone = dueTone(due, status.length > 0 ? status : 'pending');
    row.priority = priorityLabel(text(item['priority']));
    row.category = categoryLabel(text(item['category']));
    row.source = sourceLabel(text(item['source_type']));
    rows.push(row);
  }
  return rows;
}

function countText(value: number | null): string {
  return value === null ? '—' : `${value}`;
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
