export function trimUrl(value: string): string {
  let text = value.trim();
  while (text.endsWith('/')) {
    text = text.substring(0, text.length - 1);
  }
  return text;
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

export function priorityLabel(priority: string): string {
  if (priority === 'high') {
    return '高';
  }
  if (priority === 'medium') {
    return '中';
  }
  if (priority === 'low') {
    return '低';
  }
  return priority;
}

export function categoryLabel(category: string): string {
  if (category === 'work') {
    return '工作';
  }
  if (category === 'life') {
    return '生活';
  }
  if (category === 'finance') {
    return '财务';
  }
  if (category === 'health') {
    return '健康';
  }
  if (category === 'study') {
    return '学习';
  }
  return category;
}

export function sourceLabel(source: string): string {
  if (source === 'manual') {
    return '手动';
  }
  if (source === 'ai_chat') {
    return '对话';
  }
  if (source === 'siyuan_note') {
    return '思源笔记';
  }
  if (source === 'recurring_bill') {
    return '周期账单';
  }
  if (source === 'email') {
    return '邮件';
  }
  if (source === 'phone_sim') {
    return '手机号';
  }
  return source;
}

export function dueTone(dueAt: string, status: string): string {
  if (status !== 'pending' || dueAt.length === 0) {
    return 'normal';
  }
  const due = new Date(dueAt);
  if (Number.isNaN(due.getTime())) {
    return 'normal';
  }
  const now = new Date();
  if (due.getTime() < now.getTime()) {
    return 'overdue';
  }
  if (due.getFullYear() === now.getFullYear() && due.getMonth() === now.getMonth() && due.getDate() === now.getDate()) {
    return 'today';
  }
  return 'normal';
}
