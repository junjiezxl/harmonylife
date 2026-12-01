import { common, Want } from '@kit.AbilityKit';
import { deviceInfo } from '@kit.BasicServicesKit';
import { cleanToken, maskSecret, trimUrl } from '../common/Format';
import { DEFAULT_BASE_URL, InboxRow, TAB_INBOX, getApp } from '../model/AppModel';
import { LifeError, lifeClient } from './LifeClient';
import {
  inboxFromData,
  inboxFromWant,
  mergeInbox,
  parseAccepted,
  parseDevice,
  parseGold,
  parseInbox,
  parseInboxCache,
  parseStock,
  serializeInbox,
  subtractInbox,
  wantOpensInbox
} from './ParseLife';
import { prefs } from './Prefs';
import { PushEvents, pushHub } from './PushHub';
import { showPreview } from './PreviewData';

interface DevicePayload {
  push_token: string;
  device_name: string;
}

export class Controller implements PushEvents {
  private context: common.UIAbilityContext | null = null;
  private lastRegistered: string = '';

  setContext(context: common.UIAbilityContext): void {
    this.context = context;
  }

  async boot(): Promise<void> {
    const app = getApp();
    try {
      if (this.context !== null) {
        await prefs.load(this.context);
      }
    } catch (error) {
      app.phase = 'pair';
      app.pairError = this.errorText(error);
      pushHub.setHandler(this);
      return;
    }
    app.baseUrl = prefs.baseUrl.length > 0 ? prefs.baseUrl : DEFAULT_BASE_URL;
    app.baseUrlDraft = app.baseUrl;
    app.preview = prefs.preview;
    app.tokenHint = maskSecret(prefs.apiToken);
    app.deviceId = prefs.deviceId;
    lifeClient.baseUrl = app.baseUrl;
    lifeClient.apiToken = prefs.apiToken;
    app.inbox = mergeInbox(parseInboxCache(prefs.inboxServerJson), parseInboxCache(prefs.inboxLocalJson));
    pushHub.setHandler(this);
    if (app.preview && prefs.preview) {
      showPreview();
      app.phase = 'main';
      return;
    }
    if (prefs.apiToken.length === 0) {
      app.phase = 'pair';
      return;
    }
    app.phase = 'main';
    await this.refreshAll();
    const token = pushHub.currentToken();
    if (token.length > 0) {
      await this.registerDevice(token);
    }
  }

  async pair(): Promise<void> {
    const app = getApp();
    const token = cleanToken(app.tokenDraft);
    const base = trimUrl(app.baseUrlDraft);
    if (!base.startsWith('http://') && !base.startsWith('https://')) {
      app.pairError = '地址需要以 http:// 或 https:// 开头';
      return;
    }
    if (token.length === 0) {
      app.pairError = '请粘贴 life 设置里的鸿蒙 App 令牌';
      return;
    }
    app.busy = true;
    app.pairError = '';
    app.notice = '';
    app.baseUrl = base;
    app.baseUrlDraft = base;
    lifeClient.baseUrl = base;
    lifeClient.apiToken = token;
    prefs.baseUrl = base;
    prefs.apiToken = token;
    prefs.preview = false;
    app.preview = false;
    app.tokenHint = maskSecret(token);
    try {
      await this.persist();
    } catch (error) {
      lifeClient.apiToken = '';
      prefs.apiToken = '';
      app.tokenHint = maskSecret('');
      app.pairError = this.errorText(error);
      app.busy = false;
      return;
    }
    app.tokenDraft = '';
    app.phase = 'main';
    app.showSettings = false;
    await this.refreshAll();
    if (app.phase !== 'main') {
      app.busy = false;
      return;
    }
    const pushToken = pushHub.currentToken();
    if (pushToken.length > 0) {
      await this.registerDevice(pushToken);
    } else if (!app.pushFailed) {
      app.pushStatus = '已配对。推送令牌还没有拿到，拿到后会自动上报。';
    }
    app.busy = false;
  }

  async unpair(): Promise<void> {
    const app = getApp();
    lifeClient.apiToken = '';
    prefs.apiToken = '';
    prefs.preview = false;
    prefs.deviceId = '';
    prefs.inboxServerJson = '';
    prefs.inboxLocalJson = '';
    this.lastRegistered = '';
    app.preview = false;
    app.tokenDraft = '';
    app.tokenHint = maskSecret('');
    app.deviceId = '';
    app.inbox = [];
    app.inboxEmpty = false;
    app.inboxError = '';
    app.phase = 'pair';
    app.showSettings = false;
    app.notice = '';
    app.pairError = '';
    app.pushFailed = false;
    app.pushStatus = '已解除配对。life 里轮换令牌后，服务器上的设备记录才会失效。';
    await this.persist();
  }

  async saveConnection(): Promise<void> {
    const app = getApp();
    const base = trimUrl(app.baseUrlDraft);
    if (!base.startsWith('http://') && !base.startsWith('https://')) {
      app.pairError = '地址需要以 http:// 或 https:// 开头';
      app.notice = '';
      return;
    }
    const replacement = cleanToken(app.tokenDraft);
    if (replacement.length > 0) {
      prefs.apiToken = replacement;
      lifeClient.apiToken = replacement;
      app.tokenHint = maskSecret(replacement);
      app.tokenDraft = '';
      this.lastRegistered = '';
    }
    if (lifeClient.apiToken.length === 0) {
      app.pairError = '还没有鸿蒙 App 令牌';
      app.notice = '';
      return;
    }
    app.baseUrl = base;
    app.baseUrlDraft = base;
    prefs.baseUrl = base;
    lifeClient.baseUrl = base;
    prefs.preview = false;
    app.preview = false;
    app.pairError = '';
    await this.persist();
    app.notice = '已保存';
    if (app.phase === 'main') {
      await this.refreshAll();
      if (app.phase !== 'main') {
        return;
      }
      const token = pushHub.currentToken();
      if (token.length > 0) {
        await this.registerDevice(token);
      }
    }
  }

  async setPreview(enabled: boolean): Promise<void> {
    const app = getApp();
    prefs.preview = enabled;
    app.preview = enabled;
    app.notice = '';
    await this.persist();
    if (enabled) {
      showPreview();
      app.phase = 'main';
      app.showSettings = false;
      app.pairError = '';
      return;
    }
    if (lifeClient.apiToken.length > 0) {
      app.phase = 'main';
      await this.refreshAll();
      const token = pushHub.currentToken();
      if (token.length > 0) {
        await this.registerDevice(token);
      }
      return;
    }
    app.phase = 'pair';
  }

  async testPush(): Promise<void> {
    const app = getApp();
    if (app.preview || lifeClient.apiToken.length === 0) {
      app.pairError = '预览或未配对时不会发送测试推送';
      app.notice = '';
      return;
    }
    app.busy = true;
    app.pairError = '';
    app.notice = '';
    try {
      const response = await lifeClient.post('/api/app/test-push', '{}');
      if (!parseAccepted(response.text)) {
        app.pairError = '测试推送接口没有返回成功';
      } else {
        app.notice = '已请求测试推送。请看通知栏和提醒页。';
      }
    } catch (error) {
      const unauthorized = await this.handleAuth(error);
      if (!unauthorized) {
        app.pairError = this.errorText(error);
      }
    }
    app.busy = false;
  }

  async refreshAll(): Promise<void> {
    await this.refreshGold();
    await this.refreshStock();
    await this.refreshInbox();
  }

  async refreshGold(): Promise<void> {
    const app = getApp();
    if (app.preview) {
      return;
    }
    app.goldLoading = true;
    try {
      const view = parseGold(await lifeClient.get('/api/app/gold'));
      app.marketLabel = view.marketLabel;
      app.marketDetail = view.marketDetail;
      app.quotes = view.quotes;
      app.trades = view.trades;
      app.goldSummary = view.summary;
      app.goldEmpty = view.trades.length === 0;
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
      const view = parseStock(await lifeClient.get('/api/app/stocks'));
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
      app.stockState = 'error';
      app.stockMessage = '';
    }
    app.stockLoading = false;
  }

  async refreshInbox(): Promise<void> {
    const app = getApp();
    if (app.preview) {
      return;
    }
    app.inboxLoading = true;
    try {
      const serverRows = parseInbox(await lifeClient.get('/api/app/inbox?limit=100'));
      const local = parseInboxCache(prefs.inboxLocalJson);
      const kept = subtractInbox(local, serverRows);
      prefs.inboxServerJson = serializeInbox(serverRows);
      prefs.inboxLocalJson = serializeInbox(kept);
      app.inbox = mergeInbox(serverRows, kept);
      app.inboxEmpty = app.inbox.length === 0;
      app.inboxError = '';
      await this.persist();
    } catch (error) {
      if (await this.handleAuth(error)) {
        app.inboxLoading = false;
        return;
      }
      app.inboxError = this.errorText(error);
      app.inboxEmpty = false;
    }
    app.inboxLoading = false;
  }

  onToken(token: string): void {
    if (token.length === 0) {
      return;
    }
    const app = getApp();
    if (app.phase === 'main' && !app.preview && lifeClient.apiToken.length > 0) {
      this.registerDevice(token);
      return;
    }
    if (!app.pushFailed && lifeClient.apiToken.length === 0) {
      app.pushStatus = '已获取华为推送令牌，配对后会上报';
    }
  }

  onForegroundData(data: string): void {
    const row = inboxFromData(data);
    if (row === null) {
      return;
    }
    this.rememberLocal(row);
  }

  onWant(want: Want): void {
    const row = inboxFromWant(want);
    const opens = wantOpensInbox(want);
    if (!opens && row === null) {
      return;
    }
    const app = getApp();
    const wasPreview = app.preview;
    if (wasPreview) {
      app.preview = false;
      prefs.preview = false;
    }
    if (row !== null) {
      this.rememberLocal(row);
    } else if (wasPreview) {
      this.persistSafe();
    }
    app.tab = TAB_INBOX;
    app.showSettings = false;
    bumpInboxNav();
    if (app.phase === 'main' && lifeClient.apiToken.length > 0) {
      if (wasPreview) {
        this.refreshAll();
      } else {
        this.refreshInbox();
      }
    }
  }

  async registerDevice(pushToken: string): Promise<void> {
    const app = getApp();
    if (pushToken.length === 0 || app.preview || app.phase !== 'main' || lifeClient.apiToken.length === 0) {
      return;
    }
    if (pushToken === this.lastRegistered && app.deviceId.length > 0) {
      app.pushFailed = false;
      app.pushStatus = `推送令牌已上报（${app.deviceId}）`;
      return;
    }
    const payload: DevicePayload = {
      push_token: pushToken,
      device_name: deviceLabel()
    };
    try {
      const response = await lifeClient.post('/api/app/device', JSON.stringify(payload));
      const result = parseDevice(response.text);
      if (!result.ok) {
        app.pushFailed = true;
        app.pushStatus = '设备注册没有返回成功，推送可能还没配对。';
        return;
      }
      this.lastRegistered = pushToken;
      app.deviceId = result.deviceId;
      prefs.deviceId = result.deviceId;
      app.pushFailed = false;
      app.pushStatus = result.deviceId.length > 0 ? `推送令牌已上报（${result.deviceId}）` : '推送令牌已上报';
      await this.persist();
    } catch (error) {
      if (await this.handleAuth(error)) {
        return;
      }
      app.pushFailed = true;
      app.pushStatus = `推送令牌上报失败：${this.errorText(error)}`;
    }
  }

  private rememberLocal(row: InboxRow): void {
    const local = parseInboxCache(prefs.inboxLocalJson);
    const server = parseInboxCache(prefs.inboxServerJson);
    const nextLocal = mergeInbox([row], local);
    prefs.inboxLocalJson = serializeInbox(nextLocal);
    const app = getApp();
    app.inbox = mergeInbox(server, nextLocal);
    app.inboxEmpty = false;
    this.persistSafe();
  }

  private async handleAuth(error: Object): Promise<boolean> {
    if (!(error instanceof LifeError) || !error.unauthorized) {
      return false;
    }
    lifeClient.apiToken = '';
    prefs.apiToken = '';
    this.lastRegistered = '';
    const app = getApp();
    app.phase = 'pair';
    app.showSettings = false;
    app.preview = false;
    prefs.preview = false;
    app.tokenHint = maskSecret('');
    app.tokenDraft = '';
    app.pairError = error.message;
    app.notice = '';
    app.deviceId = '';
    prefs.deviceId = '';
    app.pushFailed = false;
    app.pushStatus = '应用令牌已失效。推送令牌还在，重新配对后会再上报。';
    try {
      await this.persist();
    } catch (persistError) {
      app.pairError = `${error.message} ${this.errorText(persistError)}`;
    }
    return true;
  }

  private errorText(error: Object): string {
    if (error instanceof Error && error.message.length > 0) {
      return error.message;
    }
    return '请求失败';
  }

  private async persist(): Promise<void> {
    if (this.context === null) {
      return;
    }
    await prefs.save(this.context);
  }

  private persistSafe(): void {
    this.persist().then(() => {
    }).catch((error: Object) => {
      getApp().pairError = this.errorText(error);
    });
  }
}

function deviceLabel(): string {
  const market = deviceInfo.marketName;
  if (typeof market === 'string' && market.length > 0) {
    return market;
  }
  const model = deviceInfo.productModel;
  if (typeof model === 'string' && model.length > 0) {
    return model;
  }
  return 'HarmonyOS';
}

function bumpInboxNav(): void {
  const current: number | undefined = AppStorage.get<number>('navSerial');
  let base = 0;
  if (typeof current === 'number') {
    base = current;
  }
  AppStorage.setOrCreate('navSerial', base + 1);
}

export const controller = new Controller();
