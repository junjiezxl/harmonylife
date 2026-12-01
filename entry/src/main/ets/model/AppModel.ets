export const DEFAULT_BASE_URL = 'https://life.36xt.com:88';
export const LAN_BASE_URL = 'http://10.0.0.3:88';
// Keep this action in sync with the skill in entry/src/main/module.json5.
export const REMINDERS_ACTION = 'com.holdings.harmony.REMINDERS';
export const CLIENT_ID_PLACEHOLDER = 'REPLACE_WITH_AGC_OAUTH_CLIENT_ID';
export const TAB_GOLD = 0;
export const TAB_STOCK = 1;
export const TAB_INBOX = 2;

@Observed
export class QuoteRow {
  symbol: string = '';
  bidText: string = '—';
  askText: string = '—';
  spreadText: string = '—';
  timeText: string = '';
  bid: number = Number.NaN;
  ask: number = Number.NaN;
}

@Observed
export class TradeRow {
  key: string = '';
  symbol: string = '';
  sideLabel: string = '';
  lots: string = '—';
  openPrice: string = '—';
  currentPrice: string = '—';
  floatText: string = '—';
  floatKind: string = 'flat';
  label: string = '';
  openedAt: string = '';
  statusLabel: string = '';
}

@Observed
export class PositionRow {
  key: string = '';
  symbol: string = '';
  sideLabel: string = '';
  qty: string = '—';
  mark: string = '—';
  marketValue: string = '—';
  cost: string = '—';
  pnl: string = '—';
  pnlKind: string = 'flat';
  currency: string = '';
}

@Observed
export class InboxRow {
  id: string = '';
  title: string = '';
  body: string = '';
  group: string = '';
  createdAt: string = '';
  source: string = '';
  reminderId: string = '';
  localOnly: boolean = false;
}

@Observed
export class AppModel {
  phase: string = 'boot';
  showSettings: boolean = false;
  tab: number = TAB_GOLD;
  baseUrl: string = DEFAULT_BASE_URL;
  baseUrlDraft: string = DEFAULT_BASE_URL;
  tokenDraft: string = '';
  tokenHint: string = '';
  preview: boolean = false;
  pairError: string = '';
  notice: string = '';
  busy: boolean = false;
  pushStatus: string = '正在获取华为推送令牌…';
  pushFailed: boolean = false;
  notificationStatus: string = '';
  deviceId: string = '';
  goldLoading: boolean = false;
  goldError: string = '';
  marketLabel: string = '';
  marketDetail: string = '';
  quotes: QuoteRow[] = [];
  trades: TradeRow[] = [];
  goldSummary: string = '';
  goldEmpty: boolean = false;
  stockLoading: boolean = false;
  stockError: string = '';
  stockState: string = '';
  stockMessage: string = '';
  navText: string = '—';
  cashText: string = '—';
  stockValueText: string = '—';
  dayChangeText: string = '—';
  dayKind: string = 'flat';
  unrealizedText: string = '—';
  unrealizedKind: string = 'flat';
  positions: PositionRow[] = [];
  inboxLoading: boolean = false;
  inboxError: string = '';
  inbox: InboxRow[] = [];
  inboxEmpty: boolean = false;
}

let singleton: AppModel | null = null;

export function getApp(): AppModel {
  if (singleton === null) {
    singleton = new AppModel();
    AppStorage.setOrCreate('app', singleton);
  }
  return singleton;
}
