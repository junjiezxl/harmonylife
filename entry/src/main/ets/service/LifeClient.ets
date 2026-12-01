import { http } from '@kit.NetworkKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { trimUrl } from '../common/Format';

export class LifeError extends Error {
  statusCode: number;
  unauthorized: boolean;

  constructor(message: string, statusCode: number, unauthorized: boolean) {
    super(message);
    this.statusCode = statusCode;
    this.unauthorized = unauthorized;
  }
}

export class LifeResponse {
  statusCode: number = 0;
  text: string = '';
  sessionToken: string = '';
}

export class LifeClient {
  baseUrl: string = '';
  sessionToken: string = '';

  async get(path: string): Promise<string> {
    const response = await this.send('GET', path, '');
    return response.text;
  }

  async post(path: string, body: string): Promise<LifeResponse> {
    return this.send('POST', path, body);
  }

  private async send(method: string, path: string, body: string): Promise<LifeResponse> {
    const client = http.createHttp();
    const url = `${trimUrl(this.baseUrl)}${path}`;
    const requestMethod = method === 'POST' ? http.RequestMethod.POST : http.RequestMethod.GET;
    try {
      const response = this.sessionToken.length > 0
        ? await client.request(url, {
          method: requestMethod,
          header: {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
            'Cookie': `lifehub_session=${this.sessionToken}`,
            'Authorization': `Bearer ${this.sessionToken}`
          },
          extraData: body.length > 0 ? body : undefined,
          expectDataType: http.HttpDataType.STRING,
          connectTimeout: 12000,
          readTimeout: 30000,
          usingCache: false
        })
        : await client.request(url, {
          method: requestMethod,
          header: {
            'Accept': 'application/json',
            'Content-Type': 'application/json'
          },
          extraData: body.length > 0 ? body : undefined,
          expectDataType: http.HttpDataType.STRING,
          connectTimeout: 12000,
          readTimeout: 30000,
          usingCache: false
        });
      const raw = new LifeResponse();
      raw.statusCode = response.responseCode;
      raw.text = `${response.result ?? ''}`;
      raw.sessionToken = readSessionToken(`${response.cookies ?? ''}`, response.header);
      if (raw.statusCode === 401 && !path.startsWith('/api/auth/')) {
        throw new LifeError(messageFromBody(raw.text, '登录已失效，请重新登录'), 401, true);
      }
      if (raw.statusCode < 200 || raw.statusCode >= 300) {
        throw new LifeError(messageFromBody(raw.text, `请求失败 (${raw.statusCode})`), raw.statusCode, false);
      }
      return raw;
    } catch (error) {
      if (error instanceof LifeError) {
        throw error;
      }
      const known = error as BusinessError;
      const message = known.message !== undefined && `${known.message}`.length > 0
        ? `${known.message}`
        : '连不上 life。请检查地址、网络，以及手机是否信任该站点证书。';
      throw new LifeError(message, 0, false);
    } finally {
      client.destroy();
    }
  }
}

function messageFromBody(text: string, fallback: string): string {
  if (text.length === 0) {
    return fallback;
  }
  try {
    const body: ESObject = JSON.parse(text) as ESObject;
    const detail = bodyString(body['detail']);
    if (detail.length > 0) {
      return detail;
    }
    const message = bodyString(body['message']);
    if (message.length > 0) {
      return message;
    }
  } catch (ignore) {
    return fallback;
  }
  return fallback;
}

function bodyString(value: ESObject): string {
  if (typeof value === 'string') {
    return value;
  }
  return '';
}

function readSessionToken(cookies: string, header: Object): string {
  const fromCookie = cookieValue(cookies, 'lifehub_session');
  if (fromCookie.length > 0) {
    return fromCookie;
  }
  let headerText = '';
  try {
    headerText = JSON.stringify(header);
  } catch (ignore) {
    headerText = '';
  }
  return cookieValue(headerText, 'lifehub_session');
}

function cookieValue(text: string, name: string): string {
  const needle = `${name}=`;
  const start = text.indexOf(needle);
  if (start < 0) {
    return '';
  }
  let end = start + needle.length;
  const valueStart = end;
  while (end < text.length) {
    const ch = text.charAt(end);
    if (ch === ';' || ch === ',' || ch === '"' || ch === ' ' || ch === '}') {
      break;
    }
    end++;
  }
  return text.substring(valueStart, end);
}

export const lifeClient = new LifeClient();
