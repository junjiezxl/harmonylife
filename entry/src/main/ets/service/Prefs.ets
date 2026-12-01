import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { DEFAULT_BASE_URL } from '../model/AppModel';

const STORE = 'life_mobile';

export class Prefs {
  baseUrl: string = DEFAULT_BASE_URL;
  sessionToken: string = '';
  rememberMe: boolean = true;
  preview: boolean = false;

  async load(context: common.UIAbilityContext): Promise<void> {
    const pref = await preferences.getPreferences(context, STORE);
    this.baseUrl = await this.readString(pref, 'baseUrl', DEFAULT_BASE_URL);
    this.sessionToken = await this.readString(pref, 'sessionToken', '');
    this.rememberMe = await this.readBool(pref, 'rememberMe', true);
    this.preview = await this.readBool(pref, 'preview', false);
  }

  async save(context: common.UIAbilityContext): Promise<void> {
    const pref = await preferences.getPreferences(context, STORE);
    await pref.put('baseUrl', this.baseUrl);
    await pref.put('sessionToken', this.sessionToken);
    await pref.put('rememberMe', this.rememberMe);
    await pref.put('preview', this.preview);
    await pref.flush();
  }

  private async readString(pref: preferences.Preferences, key: string, fallback: string): Promise<string> {
    const value = await pref.get(key, fallback);
    return typeof value === 'string' && value.length > 0 ? value : fallback;
  }

  private async readBool(pref: preferences.Preferences, key: string, fallback: boolean): Promise<boolean> {
    const value = await pref.get(key, fallback);
    return typeof value === 'boolean' ? value : fallback;
  }
}

export const prefs = new Prefs();
