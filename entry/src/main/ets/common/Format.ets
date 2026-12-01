export function trimUrl(value: string): string {
  let text = value.trim();
  while (text.endsWith('/')) {
    text = text.substring(0, text.length - 1);
  }
  return text;
}

export function cleanToken(value: string): string {
  let token = value.trim();
  const prefix = 'bearer ';
  if (token.length >= prefix.length && token.substring(0, prefix.length).toLowerCase() === prefix) {
    token = token.substring(prefix.length).trim();
  }
  return token;
}

export function maskSecret(value: string): string {
  if (value.length === 0) {
    return '未保存';
  }
  if (value.length <= 8) {
    return '已保存';
  }
  return `${value.substring(0, 4)}…${value.substring(value.length - 4)}`;
}

export function inboxSourceLabel(source: string): string {
  if (source === 'sample') {
    return '示例';
  }
  if (source === 'local') {
    return '本机收到';
  }
  if (source === 'huawei' || source === 'push') {
    return '华为推送';
  }
  if (source === 'bark') {
    return 'Bark';
  }
  if (source === 'life' || source.length === 0) {
    return 'life';
  }
  return source;
}

export function money(value: number | null, digits: number = 2): string {
  if (value === null || !Number.isFinite(value)) {
    return '—';
  }
  const sign = value > 0 ? '+' : '';
  return `${sign}${value.toFixed(digits)}`;
}

export function plainNumber(value: number | null, digits: number): string {
  if (value === null || !Number.isFinite(value)) {
    return '—';
  }
  return value.toFixed(digits);
}

export function lots(value: number | null): string {
  if (value === null || !Number.isFinite(value)) {
    return '—';
  }
  let text = value.toFixed(4);
  while (text.indexOf('.') >= 0 && text.endsWith('0')) {
    text = text.substring(0, text.length - 1);
  }
  if (text.endsWith('.')) {
    text = text.substring(0, text.length - 1);
  }
  return `${text} 手`;
}

export function qty(value: number | null): string {
  if (value === null || !Number.isFinite(value)) {
    return '—';
  }
  let text = value.toFixed(4);
  while (text.indexOf('.') >= 0 && text.endsWith('0')) {
    text = text.substring(0, text.length - 1);
  }
  if (text.endsWith('.')) {
    text = text.substring(0, text.length - 1);
  }
  return text;
}

export function clock(iso: string): string {
  if (iso.length === 0) {
    return '';
  }
  const date = new Date(iso);
  if (Number.isNaN(date.getTime())) {
    return iso.replace('T', ' ');
  }
  const month = `${date.getMonth() + 1}`.padStart(2, '0');
  const day = `${date.getDate()}`.padStart(2, '0');
  const hour = `${date.getHours()}`.padStart(2, '0');
  const minute = `${date.getMinutes()}`.padStart(2, '0');
  return `${month}-${day} ${hour}:${minute}`;
}

export function pnlKind(value: number | null): string {
  if (value === null || !Number.isFinite(value) || Math.abs(value) < 0.0000001) {
    return 'flat';
  }
  return value > 0 ? 'up' : 'down';
}

export function sideLabel(side: string): string {
  const upper = side.toUpperCase();
  if (upper === 'BUY' || upper === 'LONG') {
    return '买入';
  }
  if (upper === 'SELL' || upper === 'SHORT') {
    return '卖出';
  }
  if (side.length === 0) {
    return '—';
  }
  return side;
}

export function marketStatusLabel(status: string): string {
  if (status === 'streaming') {
    return '实时推送中';
  }
  if (status === 'connecting') {
    return '连接中';
  }
  if (status === 'reconnecting') {
    return '断线重连中';
  }
  if (status === 'unconfigured') {
    return '未配置凭据';
  }
  if (status === 'stopped') {
    return '已停止';
  }
  if (status.length === 0) {
    return '状态未知';
  }
  return status;
}

