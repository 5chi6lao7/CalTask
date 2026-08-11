import { http } from '@kit.NetworkKit';
import { util } from '@kit.ArkTS';
import { Context } from '@kit.AbilityKit';
import { TaskItem } from '../model/TaskModel';
import { CalDavConfig, TaskStore } from './TaskStore';

const REPORT_BODY: string = '<?xml version="1.0" encoding="utf-8"?>' +
  '<c:calendar-query xmlns:d="DAV:" xmlns:c="urn:ietf:params:xml:ns:caldav">' +
  '<d:prop><d:getetag/><c:calendar-data/></d:prop>' +
  '<c:filter><c:comp-filter name="VCALENDAR"><c:comp-filter name="VTODO"/>' +
  '</c:comp-filter></c:filter></c:calendar-query>';

interface BasicHeaders {
  Authorization: string;
  Accept: string;
}

interface ReportHeaders {
  Authorization: string;
  Accept: string;
  'Content-Type': string;
  Depth: string;
}

interface PutHeaders {
  Authorization: string;
  Accept: string;
  'Content-Type': string;
}

interface PutEtagHeaders {
  Authorization: string;
  Accept: string;
  'Content-Type': string;
  'If-Match': string;
}

export class CalDavService {
  static configured(config: CalDavConfig): boolean {
    return config.enabled && config.calendarUrl.trim().length > 0 && config.username.trim().length > 0;
  }

  static normalizeCalendarUrl(value: string): string {
    const trimmed: string = value.trim();
    return trimmed.endsWith('/') ? trimmed : `${trimmed}/`;
  }

  static taskUrl(config: CalDavConfig, uid: string): string {
    return `${CalDavService.normalizeCalendarUrl(config.calendarUrl)}${encodeURIComponent(uid)}.ics`;
  }

  private static authorization(config: CalDavConfig): string {
    const bytes: Uint8Array = new util.TextEncoder().encodeInto(`${config.username}:${config.password}`);
    return `Basic ${new util.Base64Helper().encodeToStringSync(bytes)}`;
  }

  private static async request(config: CalDavConfig, url: string, method: string, body: string = '',
    contentType: string = '', depth: string = '', etag: string = ''): Promise<http.HttpResponse> {
    const client: http.HttpRequest = http.createHttp();
    const authorization: string = CalDavService.authorization(config);
    let headers: Object = { Authorization: authorization,
      Accept: 'application/xml, text/calendar, */*' } as BasicHeaders;
    if (depth.length > 0) {
      headers = { Authorization: authorization, Accept: 'application/xml, text/calendar, */*',
        'Content-Type': contentType, Depth: depth } as ReportHeaders;
    } else if (etag.length > 0) {
      headers = { Authorization: authorization, Accept: 'application/xml, text/calendar, */*',
        'Content-Type': contentType, 'If-Match': etag } as PutEtagHeaders;
    } else if (contentType.length > 0) {
      headers = { Authorization: authorization, Accept: 'application/xml, text/calendar, */*',
        'Content-Type': contentType } as PutHeaders;
    }
    const options: http.HttpRequestOptions = {
      method: method as http.RequestMethod,
      header: headers,
      extraData: body,
      expectDataType: http.HttpDataType.STRING,
      connectTimeout: 15000,
      readTimeout: 30000,
      usingCache: false
    };
    try {
      return await client.request(url, options);
    } finally {
      client.destroy();
    }
  }

  private static responseText(response: http.HttpResponse): string {
    return typeof response.result === 'string' ? response.result : response.result.toString();
  }

  private static xmlDecode(value: string): string {
    return value.replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&quot;/g, '"')
      .replace(/&apos;/g, "'").replace(/&amp;/g, '&');
  }

  private static xmlValue(block: string, name: string): string {
    const expression: RegExp = new RegExp(`<(?:[A-Za-z0-9_-]+:)?${name}\\b[^>]*>([\\s\\S]*?)<\\/(?:[A-Za-z0-9_-]+:)?${name}>`, 'i');
    const match: RegExpExecArray | null = expression.exec(block);
    return match === null ? '' : CalDavService.xmlDecode(match[1].trim());
  }

  private static absoluteHref(calendarUrl: string, href: string): string {
    if (/^https?:\/\//i.test(href)) {
      return href;
    }
    const origin: RegExpExecArray | null = /^(https?:\/\/[^/]+)/i.exec(calendarUrl);
    if (origin === null) {
      return href;
    }
    return href.startsWith('/') ? `${origin[1]}${href}` : `${CalDavService.normalizeCalendarUrl(calendarUrl)}${href}`;
  }

  private static icsValue(lines: string[], property: string): string {
    for (let index: number = 0; index < lines.length; index++) {
      const line: string = lines[index];
      const colon: number = line.indexOf(':');
      if (colon > 0 && line.substring(0, colon).split(';')[0].toUpperCase() === property) {
        return line.substring(colon + 1);
      }
    }
    return '';
  }

  private static unescapeIcs(value: string): string {
    return value.replace(/\\n/gi, ' ').replace(/\\,/g, ',').replace(/\\;/g, ';').replace(/\\\\/g, '\\');
  }

  private static displayTime(value: string): string {
    const match: RegExpExecArray | null = /T(\d{2})(\d{2})/.exec(value);
    return match === null ? '' : `${match[1]}:${match[2]}`;
  }

  private static parseTodo(calendarData: string, href: string, etag: string): TaskItem | null {
    const unfolded: string = calendarData.replace(/\r?\n[ \t]/g, '');
    const match: RegExpExecArray | null = /BEGIN:VTODO([\s\S]*?)END:VTODO/i.exec(unfolded);
    if (match === null) {
      return null;
    }
    const lines: string[] = match[1].split(/\r?\n/);
    const uid: string = CalDavService.icsValue(lines, 'UID').trim();
    const summary: string = CalDavService.unescapeIcs(CalDavService.icsValue(lines, 'SUMMARY')).trim();
    if (uid.length === 0 || summary.length === 0) {
      return null;
    }
    const status: string = CalDavService.icsValue(lines, 'STATUS').toUpperCase();
    const completed: boolean = status === 'COMPLETED' || CalDavService.icsValue(lines, 'COMPLETED').length > 0;
    const due: string = CalDavService.displayTime(CalDavService.icsValue(lines, 'DUE'));
    return new TaskItem(`caldav:${uid}`, summary, due, '', completed, '#6F7A77', href, etag, uid);
  }

  private static parseReport(xml: string, calendarUrl: string): TaskItem[] {
    const tasks: TaskItem[] = [];
    const expression: RegExp = /<(?:[A-Za-z0-9_-]+:)?response\b[\s\S]*?<\/(?:[A-Za-z0-9_-]+:)?response>/gi;
    let match: RegExpExecArray | null = expression.exec(xml);
    while (match !== null) {
      const block: string = match[0];
      const hrefValue: string = CalDavService.xmlValue(block, 'href');
      const data: string = CalDavService.xmlValue(block, 'calendar-data');
      if (hrefValue.length > 0 && data.length > 0) {
        const task: TaskItem | null = CalDavService.parseTodo(data,
          CalDavService.absoluteHref(calendarUrl, hrefValue), CalDavService.xmlValue(block, 'getetag'));
        if (task !== null) {
          tasks.push(task);
        }
      }
      match = expression.exec(xml);
    }
    return tasks;
  }

  private static two(value: number): string {
    return value < 10 ? `0${value}` : value.toString();
  }

  private static stamp(date: Date): string {
    return `${date.getUTCFullYear()}${CalDavService.two(date.getUTCMonth() + 1)}${CalDavService.two(date.getUTCDate())}` +
      `T${CalDavService.two(date.getUTCHours())}${CalDavService.two(date.getUTCMinutes())}${CalDavService.two(date.getUTCSeconds())}Z`;
  }

  private static escapeIcs(value: string): string {
    return value.replace(/\\/g, '\\\\').replace(/\r?\n/g, '\\n').replace(/,/g, '\\,').replace(/;/g, '\\;');
  }

  private static todoIcs(task: TaskItem): string {
    const now: Date = new Date();
    const uid: string = task.remoteUid.length > 0 ? task.remoteUid : task.id;
    const lines: string[] = [
      'BEGIN:VCALENDAR', 'VERSION:2.0', 'PRODID:-//CalTask//HarmonyOS//CN', 'BEGIN:VTODO',
      `UID:${CalDavService.escapeIcs(uid)}`, `DTSTAMP:${CalDavService.stamp(now)}`,
      `SUMMARY:${CalDavService.escapeIcs(task.title)}`,
      `STATUS:${task.completed ? 'COMPLETED' : 'NEEDS-ACTION'}`
    ];
    if (task.completed) {
      lines.push(`COMPLETED:${CalDavService.stamp(now)}`);
      lines.push('PERCENT-COMPLETE:100');
    } else {
      lines.push('PERCENT-COMPLETE:0');
    }
    if (/^([01]\d|2[0-3]):[0-5]\d$/.test(task.due)) {
      lines.push(`DUE:${now.getFullYear()}${CalDavService.two(now.getMonth() + 1)}${CalDavService.two(now.getDate())}` +
        `T${task.due.replace(':', '')}00`);
    }
    lines.push('END:VTODO', 'END:VCALENDAR', '');
    return lines.join('\r\n');
  }

  static async sync(context: Context): Promise<TaskItem[]> {
    const config: CalDavConfig = TaskStore.loadCalDavConfig(context);
    if (!CalDavService.configured(config)) {
      return TaskStore.load(context);
    }
    const calendarUrl: string = CalDavService.normalizeCalendarUrl(config.calendarUrl);
    const response: http.HttpResponse = await CalDavService.request(config, calendarUrl, 'REPORT', REPORT_BODY,
      'application/xml; charset=utf-8', '1');
    if (response.responseCode !== 207 && response.responseCode !== 200) {
      throw new Error(`CalDAV REPORT ${response.responseCode}`);
    }
    const remoteTasks: TaskItem[] = CalDavService.parseReport(CalDavService.responseText(response), calendarUrl);
    const localTasks: TaskItem[] = TaskStore.load(context);
    const mergedRemote: TaskItem[] = remoteTasks.map((remote: TaskItem) => {
      const tracked: TaskItem | undefined = localTasks.find((local: TaskItem) => local.remoteUid === remote.remoteUid);
      return tracked === undefined ? remote : new TaskItem(tracked.id, remote.title, remote.due, '', remote.completed,
        '#6F7A77', remote.remoteHref, remote.remoteEtag, remote.remoteUid);
    });
    const localOnly: TaskItem[] = localTasks.filter((task: TaskItem) => task.remoteHref.length === 0);
    const merged: TaskItem[] = [...localOnly, ...mergedRemote];
    TaskStore.save(context, merged);
    return merged;
  }

  static async pushTask(context: Context, task: TaskItem): Promise<void> {
    const config: CalDavConfig = TaskStore.loadCalDavConfig(context);
    if (!CalDavService.configured(config) || task.remoteHref.length === 0) {
      return;
    }
    const response: http.HttpResponse = await CalDavService.request(config, task.remoteHref, 'PUT',
      CalDavService.todoIcs(task), 'text/calendar; charset=utf-8', '', task.remoteEtag);
    if (response.responseCode < 200 || response.responseCode >= 300) {
      throw new Error(`CalDAV PUT ${response.responseCode}`);
    }
  }

  static async deleteTask(context: Context, task: TaskItem): Promise<void> {
    const config: CalDavConfig = TaskStore.loadCalDavConfig(context);
    if (!CalDavService.configured(config) || task.remoteHref.length === 0) {
      return;
    }
    const response: http.HttpResponse = await CalDavService.request(config, task.remoteHref, 'DELETE');
    if (response.responseCode !== 404 && (response.responseCode < 200 || response.responseCode >= 300)) {
      throw new Error(`CalDAV DELETE ${response.responseCode}`);
    }
  }
}
