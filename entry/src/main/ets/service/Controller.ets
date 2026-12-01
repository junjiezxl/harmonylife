import { common } from '@kit.AbilityKit';
import { trimUrl } from '../common/Format';
import { DEFAULT_BASE_URL, getApp } from '../model/AppModel';
import { LifeError, lifeClient } from './LifeClient';
import {
  parseAuthStatus,
  parseDeals,
  parseLogin,
  parseMarket,
  parseReminderSummary,
  parseReminders,
  parseStock
} from './ParseLife';
import { prefs } from './Prefs';
import { showPreview } from './PreviewData';

interface LoginPayload {
  username: string;
  password: string;
  remember_me: boolean;
}

export class Controller {
  private context: common.UIAbilityContext | null = null;
  private memoryToken: string = '';

  setContext(context: common.UIAbilityContext): void {
    this.context = context;
  }

  async boot(): Promise<void> {
    const app = getApp();
    if (this.context !== null) {
      await prefs.load(this.context);
    }
    app.baseUrl = prefs.baseUrl.length > 0 ? prefs.baseUrl : DEFAULT_BASE_URL;
    app.baseUrlDraft = app.baseUrl;
    app.rememberMe = prefs.rememberMe;
    app.preview = prefs.preview;
    lifeClient.baseUrl = app.baseUrl;
    this.memoryToken = prefs.sessionToken;
    lifeClient.sessionToken = this.memoryToken;
    if (prefs.preview) {
      showPreview();
      app.phase = 'main';
      return;
    }
    if (this.memoryToken.length === 0) {
      app.phase = 'login';
      return;
    }
    try {
      const status = parseAuthStatus(await lifeClient.get('/api/auth/status'));
      app.setupRequired = status.setupRequired;
      if (status.authenticated) {
        app.username = status.username;
        app.phase = 'main';
        await this.refreshAll();
      } else {
        app.phase = 'login';
      }
    } catch (error) {
      app.phase = 'login';
      app.loginError = this.errorText(error);
    }
  }

  async login(): Promise<void> {
    const app = getApp();
    const username = app.usernameDraft.trim();
    const password = app.passwordDraft;
    if (username.length === 0 || password.length === 0) {
      app.loginError = '请填写用户名和密码';
      return;
    }
    const base = trimUrl(app.baseUrlDraft);
    if (!base.startsWith('http://') && !base.startsWith('https://')) {
      app.loginError = '地址需要以 http:// 或 https:// 开头';
      return;
    }
    app.busy = true;
    app.loginError = '';
    app.baseUrl = base;
    lifeClient.baseUrl = base;
    lifeClient.sessionToken = '';
    try {
      const payload: LoginPayload = {
        username: username,
        password: password,
        remember_me: app.rememberMe
      };
      const body = JSON.stringify(payload);
      const response = await lifeClient.post('/api/auth/login', body);
      if (response.sessionToken.length === 0) {
        app.loginError = '登录成功，但没有拿到 lifehub_session。请确认站点返回了会话 Cookie。';
        app.busy = false;
        return;
      }
      const login = parseLogin(response.text);
      this.memoryToken = response.sessionToken;
      lifeClient.sessionToken = response.sessionToken;
      prefs.baseUrl = base;
      prefs.rememberMe = app.rememberMe;
      prefs.preview = false;
      prefs.sessionToken = app.rememberMe ? response.sessionToken : '';
      app.preview = false;
      app.username = login.username.length > 0 ? login.username : username;
      app.passwordDraft = '';
      app.phase = 'main';
      app.showSettings = false;
      await this.persist();
      await this.refreshAll();
    } catch (error) {
      app.loginError = this.errorText(error);
    }
    app.busy = false;
  }

  async logout(): Promise<void> {
    const app = getApp();
    try {
      if (!app.preview && lifeClient.sessionToken.length > 0) {
        await lifeClient.post('/api/auth/logout', '');
      }
    } catch (ignore) {
      // 本地会话仍然清除。
    }
    this.memoryToken = '';
    lifeClient.sessionToken = '';
    prefs.sessionToken = '';
    prefs.preview = false;
    app.preview = false;
    app.username = '';
    app.passwordDraft = '';
    app.phase = 'login';
    app.showSettings = false;
    app.loginError = '';
    await this.persist();
  }

  async saveBaseUrl(): Promise<void> {
    const app = getApp();
    const base = trimUrl(app.baseUrlDraft);
    if (!base.startsWith('http://') && !base.startsWith('https://')) {
      app.loginError = '地址需要以 http:// 或 https:// 开头';
      return;
    }
    app.baseUrl = base;
    app.loginError = '';
    lifeClient.baseUrl = base;
    prefs.baseUrl = base;
    await this.persist();
    if (app.phase === 'main' && !app.preview) {
      await this.refreshAll();
    }
  }

  async setPreview(enabled: boolean): Promise<void> {
    const app = getApp();
    prefs.preview = enabled;
    app.preview = enabled;
    await this.persist();
    if (enabled) {
      showPreview();
      app.phase = 'main';
      app.showSettings = false;
      app.loginError = '';
      return;
    }
    if (lifeClient.sessionToken.length > 0) {
      app.phase = 'main';
      await this.refreshAll();
      return;
    }
    app.phase = 'login';
  }

  async refreshAll(): Promise<void> {
    await this.refreshGold();
    await this.refreshStock();
    await this.refreshReminders();
  }

  async refreshGold(): Promise<void> {
    const app = getApp();
    if (app.preview) {
      return;
    }
    app.goldLoading = true;
    try {
      const marketRaw = await lifeClient.get('/api/ctrader/market/status');
      const market = parseMarket(marketRaw);
      app.marketLabel = market.marketLabel;
      app.marketDetail = market.marketDetail;
      app.quotes = market.quotes;
      const dealsRaw = await lifeClient.get('/api/ctrader/deals?limit=5000');
      const deals = parseDeals(dealsRaw, app.quotes);
      app.trades = deals.trades;
      app.goldSummary = deals.summary;
      app.goldEmpty = deals.trades.length === 0;
      app.goldError = '';
    } catch (error) {
      if (await this.handleAuth(error)) {
        app.goldLoading = false;
        return;
      }
      app.goldError = this.errorText(error);
      app.goldEmpty = false;
    }
    app.goldLoading = false;
  }

  async refreshStock(): Promise<void> {
    const app = getApp();
    if (app.preview) {
      return;
    }
    app.stockLoading = true;
    try {
      const view = parseStock(await lifeClient.get('/api/ibkr/overview'));
      app.stockState = view.state;
      app.stockMessage = view.message;
      app.navText = view.navText;
      app.cashText = view.cashText;
      app.stockValueText = view.stockValueText;
      app.dayChangeText = view.dayChangeText;
      app.dayKind = view.dayKind;
      app.unrealizedText = view.unrealizedText;
      app.unrealizedKind = view.unrealizedKind;
      app.positions = view.positions;
      app.stockError = '';
    } catch (error) {
      if (await this.handleAuth(error)) {
        app.stockLoading = false;
        return;
      }
      app.stockError = this.errorText(error);
      app.stockState = '';
    }
    app.stockLoading = false;
  }

  async refreshReminders(): Promise<void> {
    const app = getApp();
    if (app.preview) {
      return;
    }
    app.reminderLoading = true;
    try {
      const summary = parseReminderSummary(await lifeClient.get('/api/dashboard'));
      app.pendingCount = summary.pendingCount;
      app.dueTodayCount = summary.dueTodayCount;
      app.overdueCount = summary.overdueCount;
      const filter = app.reminderFilter;
      const path = filter === 'all' ? '/api/reminders' : `/api/reminders?status=${filter}`;
      const rows = parseReminders(await lifeClient.get(path));
      app.reminders = rows;
      app.remindersEmpty = rows.length === 0;
      app.reminderError = '';
    } catch (error) {
      if (await this.handleAuth(error)) {
        app.reminderLoading = false;
        return;
      }
      app.reminderError = this.errorText(error);
      app.remindersEmpty = false;
    }
    app.reminderLoading = false;
  }

  async setReminderFilter(filter: string): Promise<void> {
    getApp().reminderFilter = filter;
    await this.refreshReminders();
  }

  private async handleAuth(error: Object): Promise<boolean> {
    const lifeError = error as LifeError;
    if (!lifeError.unauthorized) {
      return false;
    }
    this.memoryToken = '';
    lifeClient.sessionToken = '';
    prefs.sessionToken = '';
    const app = getApp();
    app.phase = 'login';
    app.showSettings = false;
    app.loginError = lifeError.message;
    await this.persist();
    return true;
  }

  private errorText(error: Object): string {
    const lifeError = error as LifeError;
    if (lifeError.message !== undefined && `${lifeError.message}`.length > 0) {
      return `${lifeError.message}`;
    }
    return '请求失败';
  }

  private async persist(): Promise<void> {
    if (this.context === null) {
      return;
    }
    await prefs.save(this.context);
  }
}

export const controller = new Controller();
