import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { DEFAULT_BASE_URL } from '../model/AppModel';

const STORE = 'life_mobile';

export class Prefs {
  baseUrl: string = DEFAULT_BASE_URL;
  apiToken: string = '';
  preview: boolean = false;
  deviceId: string = '';
  inboxServerJson: string = '';
  inboxLocalJson: string = '';

  async load(context: common.UIAbilityContext): Promise<void> {
    try {
      const pref = await preferences.getPreferences(context, STORE);
      this.baseUrl = await this.readString(pref, 'baseUrl', DEFAULT_BASE_URL);
      this.apiToken = await this.readString(pref, 'apiToken', '');
      this.preview = await this.readBool(pref, 'preview', false);
      this.deviceId = await this.readString(pref, 'deviceId', '');
      this.inboxServerJson = await this.readString(pref, 'inboxServerJson', '');
      this.inboxLocalJson = await this.readString(pref, 'inboxLocalJson', '');
      await this.deleteQuiet(pref, 'sessionToken');
      await this.deleteQuiet(pref, 'rememberMe');
      await this.deleteQuiet(pref, 'password');
      await pref.flush();
    } catch (error) {
      throw toError(error);
    }
  }

  async save(context: common.UIAbilityContext): Promise<void> {
    try {
      const pref = await preferences.getPreferences(context, STORE);
      await pref.put('baseUrl', this.baseUrl);
      await pref.put('apiToken', this.apiToken);
      await pref.put('preview', this.preview);
      await pref.put('deviceId', this.deviceId);
      await pref.put('inboxServerJson', this.inboxServerJson);
      await pref.put('inboxLocalJson', this.inboxLocalJson);
      await this.deleteQuiet(pref, 'sessionToken');
      await this.deleteQuiet(pref, 'rememberMe');
      await this.deleteQuiet(pref, 'password');
      await pref.flush();
    } catch (error) {
      throw toError(error);
    }
  }

  private async readString(pref: preferences.Preferences, key: string, fallback: string): Promise<string> {
    try {
      const value = await pref.get(key, fallback);
      return typeof value === 'string' && value.length > 0 ? value : fallback;
    } catch (error) {
      throw toError(error);
    }
  }

  private async readBool(pref: preferences.Preferences, key: string, fallback: boolean): Promise<boolean> {
    try {
      const value = await pref.get(key, fallback);
      return typeof value === 'boolean' ? value : fallback;
    } catch (error) {
      throw toError(error);
    }
  }

  private async deleteQuiet(pref: preferences.Preferences, key: string): Promise<void> {
    try {
      await pref.delete(key);
    } catch (ignore) {
      // An old key that is already gone is not a failure.
    }
  }
}

function toError(error: Object): Error {
  if (error instanceof Error) {
    return error;
  }
  return new Error('偏好设置读写失败');
}

export const prefs = new Prefs();
