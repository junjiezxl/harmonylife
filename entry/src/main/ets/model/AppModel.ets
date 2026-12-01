export const DEFAULT_BASE_URL = 'https://life.36xt.com:88';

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
export class ReminderRow {
  id: number = 0;
  title: string = '';
  description: string = '';
  dueText: string = '';
  tone: string = 'normal';
  priority: string = '';
  category: string = '';
  source: string = '';
}

@Observed
export class AppModel {
  phase: string = 'boot';
  showSettings: boolean = false;
  tab: number = 0;
  baseUrl: string = DEFAULT_BASE_URL;
  baseUrlDraft: string = DEFAULT_BASE_URL;
  usernameDraft: string = '';
  passwordDraft: string = '';
  rememberMe: boolean = true;
  preview: boolean = false;
  username: string = '';
  loginError: string = '';
  setupRequired: boolean = false;
  busy: boolean = false;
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
  reminderLoading: boolean = false;
  reminderError: string = '';
  reminderFilter: string = 'pending';
  pendingCount: string = '—';
  dueTodayCount: string = '—';
  overdueCount: string = '—';
  reminders: ReminderRow[] = [];
  remindersEmpty: boolean = false;
}

let singleton: AppModel | null = null;

export function getApp(): AppModel {
  if (singleton === null) {
    singleton = new AppModel();
    AppStorage.setOrCreate('app', singleton);
  }
  return singleton;
}
