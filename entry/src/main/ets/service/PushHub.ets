import { common, UIAbility, Want } from '@kit.AbilityKit';
import { BusinessError, deviceInfo } from '@kit.BasicServicesKit';
import { notificationManager } from '@kit.NotificationKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { pushCommon, pushService } from '@kit.PushKit';
import { getApp } from '../model/AppModel';

const DOMAIN = 0x0000;
const TAG = 'HoldingsPush';

export interface PushEvents {
  onToken(token: string): void;
  onForegroundData(data: string): void;
  onWant(want: Want): void;
}

function onTokenUpdate(token: string): void {
  pushHub.acceptToken(token);
}

function onForegroundMessage(payload: pushCommon.PushPayload): void {
  pushHub.acceptForeground(payloadText(payload));
}

function payloadText(payload: pushCommon.PushPayload): string {
  const data = payload.data;
  if (typeof data === 'string') {
    return data;
  }
  return '';
}

// Push Kit registration. getToken runs on API 12. tokenUpdate is registered when
// the device SDK supports it (phones document it from 6.1.0 / API 23; the API
// itself is marked since API 18). Notification clicks are delivered through Want.
export class PushHub {
  private context: common.UIAbilityContext | null = null;
  private handler: PushEvents | null = null;
  private pendingWant: Want | null = null;
  private pushToken: string = '';
  private listening: boolean = false;

  attach(ability: UIAbility): void {
    this.context = ability.context;
    if (!this.listening) {
      this.listening = true;
      this.listen(ability);
    }
    this.fetchToken();
  }

  detach(): void {
    if (deviceInfo.sdkApiVersion >= 18) {
      try {
        pushService.off('tokenUpdate', onTokenUpdate);
      } catch (err) {
        this.logError('tokenUpdate off failed', err);
      }
    }
    this.handler = null;
    this.listening = false;
  }

  setHandler(handler: PushEvents): void {
    this.handler = handler;
    if (this.pendingWant !== null) {
      const want = this.pendingWant;
      this.pendingWant = null;
      handler.onWant(want);
    }
    if (this.pushToken.length > 0) {
      handler.onToken(this.pushToken);
    }
  }

  consumeWant(want: Want): void {
    if (this.handler !== null) {
      this.handler.onWant(want);
      return;
    }
    this.pendingWant = want;
  }

  currentToken(): string {
    return this.pushToken;
  }

  acceptToken(token: string): void {
    if (token.length === 0) {
      return;
    }
    this.pushToken = token;
    if (this.handler !== null) {
      this.handler.onToken(token);
      return;
    }
    const app = getApp();
    if (!app.pushFailed) {
      app.pushStatus = '已获取华为推送令牌，配对后会上报';
    }
  }

  acceptForeground(data: string): void {
    if (this.handler !== null) {
      this.handler.onForegroundData(data);
    }
  }

  requestNotificationPermission(): void {
    const context = this.context;
    if (context === null) {
      return;
    }
    getApp().notificationStatus = '正在请求通知权限…';
    notificationManager.requestEnableNotification(context).then(() => {
      getApp().notificationStatus = '通知已允许';
      this.fetchToken();
    }).catch((err: BusinessError) => {
      this.logError('requestEnableNotification failed', err);
      const message = typeof err.message === 'string' ? err.message : '';
      if (message.length > 0) {
        getApp().notificationStatus = `通知权限未开启：${message}`;
      } else {
        getApp().notificationStatus = '通知权限未开启';
      }
    });
  }

  private listen(ability: UIAbility): void {
    if (deviceInfo.sdkApiVersion >= 18) {
      try {
        pushService.on('tokenUpdate', ability, onTokenUpdate);
        hilog.info(DOMAIN, TAG, 'tokenUpdate listener registered');
      } catch (err) {
        this.logError('tokenUpdate on failed', err);
      }
    } else {
      hilog.info(DOMAIN, TAG, 'tokenUpdate is unavailable on this system; getToken still runs at launch');
    }
    if (deviceInfo.sdkApiVersion >= 14) {
      try {
        pushService.receiveMessage('DEFAULT', ability, onForegroundMessage);
        hilog.info(DOMAIN, TAG, 'foreground notification listener registered');
      } catch (err) {
        this.logError('receiveMessage failed', err);
      }
    }
  }

  private fetchToken(): void {
    try {
      pushService.getToken().then((token: string) => {
        this.acceptToken(token);
      }).catch((err: BusinessError) => {
        this.failToken(err);
      });
    } catch (err) {
      this.failToken(err as BusinessError);
    }
  }

  private failToken(err: Object): void {
    if (this.pushToken.length > 0) {
      return;
    }
    this.logError('getToken failed', err);
    const known = err as BusinessError;
    const code = typeof known.code === 'number' ? known.code : 0;
    const message = typeof known.message === 'string' ? known.message : '';
    const app = getApp();
    app.pushFailed = true;
    app.pushStatus = `没有拿到华为推送令牌（${code}）。请在 AppGallery Connect 开通 Push Kit，用 DevEco 签名安装，并把 client_id 占位符换成你的 Client ID。`;
    if (message.length > 0) {
      app.pushStatus = `${app.pushStatus} ${message}`;
    }
  }

  private logError(label: string, err: Object): void {
    const known = err as BusinessError;
    const code = typeof known.code === 'number' ? known.code : 0;
    const message = typeof known.message === 'string' ? known.message : '';
    hilog.error(DOMAIN, TAG, '%{public}s: %{public}d %{public}s', label, code, message);
  }
}

export const pushHub = new PushHub();
