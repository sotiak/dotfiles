/**
 * Progressive fold for Pi Coding Agent.
 *
 * Consecutive tool calls are folded into a single summary line. While a group is
 * running, the newest call (and any still-running calls) stays visible; older
 * calls collapse into the summary. When assistant text or a new user message
 * starts a new group, the previous group collapses completely.
 *
 * ctrl+o (the built-in tool expansion toggle) expands every group with the
 * built-in tool renderers. Clicking a summary row toggles just that group.
 */

import type {
  ExtensionAPI,
  ExtensionContext,
  ToolRenderContext,
} from "@earendil-works/pi-coding-agent";
import {
  createBashToolDefinition,
  createEditToolDefinition,
  createFindToolDefinition,
  createGrepToolDefinition,
  createLsToolDefinition,
  createReadToolDefinition,
  createWriteToolDefinition,
  formatReadLineRange,
} from "@earendil-works/pi-coding-agent";
import { Container, Spacer, Text, type Component } from "@earendil-works/pi-tui";
import { homedir } from "node:os";

type RowStatus = "pending" | "running" | "done" | "error";

interface StoredResult {
  content: Array<{ type: string; text?: string; data?: string; mimeType?: string }>;
  details?: unknown;
}

interface Row {
  id: string;
  name: string;
  args: any;
  order: number;
  groupId: number;
  status: RowStatus;
  isError: boolean;
  durationMs?: number;
  result?: StoredResult;
  executionStarted: boolean;
  argsComplete: boolean;
  invalidate?: () => void;
}

interface Group {
  id: number;
  rows: Row[];
  closed: boolean;
  detailExpanded: boolean;
}

interface BaseRenderers {
  renderCall?: (args: any, theme: any, context: ToolRenderContext) => Component;
  renderResult?: (
    result: any,
    options: { expanded: boolean; isPartial: boolean },
    theme: any,
    context: ToolRenderContext,
  ) => Component;
}

let nextGroupId = 1;
let nextOrder = 1;
const groups = new Map<number, Group>();
const rows = new Map<string, Row>();
let currentGroupId = nextGroupId++;
groups.set(currentGroupId, { id: currentGroupId, rows: [], closed: false, detailExpanded: false });

let textBarrierSeen = false;
let assistantToolCallIds: string[] = [];

const baseRenderers = new Map<string, BaseRenderers>();

const dirtyGroups = new Set<number>();
let flushScheduled = false;

function markGroupDirty(groupId: number): void {
  dirtyGroups.add(groupId);
  if (flushScheduled) return;
  flushScheduled = true;
  queueMicrotask(() => {
    flushScheduled = false;
    const ids = [...dirtyGroups];
    dirtyGroups.clear();
    for (const id of ids) invalidateGroup(id);
  });
}

function invalidateGroup(groupId: number): void {
  const group = groups.get(groupId);
  if (!group) return;
  for (const row of group.rows) {
    row.invalidate?.();
  }
}

function createGroup(): Group {
  const group: Group = { id: nextGroupId++, rows: [], closed: false, detailExpanded: false };
  groups.set(group.id, group);
  return group;
}

function currentGroup(): Group {
  let group = groups.get(currentGroupId);
  if (!group) {
    group = createGroup();
    currentGroupId = group.id;
  }
  return group;
}

function startNewGroup(): void {
  const previous = groups.get(currentGroupId);
  if (previous && previous.rows.length > 0) {
    previous.closed = true;
    markGroupDirty(previous.id);
  }
  const group = createGroup();
  currentGroupId = group.id;
}

function closeCurrentGroup(): void {
  const group = groups.get(currentGroupId);
  if (!group || group.rows.length === 0) return;
  group.closed = true;
  markGroupDirty(group.id);
}

function registerRow(id: string, name: string, args: any): Row {
  const existing = rows.get(id);
  if (existing) {
    existing.name = name;
    if (args !== undefined) existing.args = args;
    return existing;
  }

  let group = currentGroup();
  if (group.closed) {
    const created = createGroup();
    currentGroupId = created.id;
    group = created;
  }

  const row: Row = {
    id,
    name,
    args,
    order: nextOrder++,
    groupId: group.id,
    status: "pending",
    isError: false,
    executionStarted: false,
    argsComplete: false,
  };
  group.rows.push(row);
  rows.set(id, row);
  markGroupDirty(group.id);
  return row;
}

function moveRowToCurrentGroup(row: Row): void {
  if (row.groupId === currentGroupId) return;
  const oldGroup = groups.get(row.groupId);
  if (oldGroup) {
    const index = oldGroup.rows.indexOf(row);
    if (index !== -1) oldGroup.rows.splice(index, 1);
    markGroupDirty(oldGroup.id);
  }
  const group = currentGroup();
  row.groupId = group.id;
  group.rows.push(row);
  markGroupDirty(group.id);
}

function resetState(): void {
  groups.clear();
  rows.clear();
  nextGroupId = 1;
  nextOrder = 1;
  currentGroupId = nextGroupId++;
  groups.set(currentGroupId, {
    id: currentGroupId,
    rows: [],
    closed: false,
    detailExpanded: false,
  });
  textBarrierSeen = false;
  assistantToolCallIds = [];
  dirtyGroups.clear();
}

function hasVisibleText(message: any): boolean {
  if (!Array.isArray(message?.content)) return false;
  return message.content.some(
    (content: any) =>
      content?.type === "text" &&
      typeof content.text === "string" &&
      content.text.trim().length > 0,
  );
}

function handleAssistantMessage(message: any): void {
  if (hasVisibleText(message) && !textBarrierSeen) {
    textBarrierSeen = true;
    const alreadyRegistered = assistantToolCallIds.slice();
    startNewGroup();
    for (const id of alreadyRegistered) {
      const row = rows.get(id);
      if (row) moveRowToCurrentGroup(row);
    }
  }

  if (!Array.isArray(message?.content)) return;
  for (const content of message.content) {
    if (content?.type === "toolCall" && typeof content.id === "string") {
      registerRow(content.id, content.name, content.arguments);
      if (!assistantToolCallIds.includes(content.id)) assistantToolCallIds.push(content.id);
    }
  }
}

function handleToolResultMessage(message: any): void {
  if (typeof message?.toolCallId !== "string") return;
  const row = registerRow(message.toolCallId, message.toolName, undefined);
  row.result = { content: message.content ?? [], details: message.details };
  row.isError = Boolean(message.isError);
  row.status = message.isError ? "error" : "done";
  markGroupDirty(row.groupId);
}

function rebuildFromSession(ctx: ExtensionContext): void {
  resetState();
  let entries: any[] = [];
  try {
    entries = ctx.sessionManager.buildContextEntries();
  } catch {
    entries = ctx.sessionManager.getBranch();
  }

  for (const entry of entries) {
    if (entry?.type !== "message") continue;
    const message = entry.message;
    if (!message) continue;

    if (message.role === "user" || message.role === "custom") {
      startNewGroup();
      continue;
    }
    if (message.role === "assistant") {
      if (hasVisibleText(message)) startNewGroup();
      if (Array.isArray(message.content)) {
        for (const content of message.content) {
          if (content?.type === "toolCall" && typeof content.id === "string") {
            registerRow(content.id, content.name, content.arguments);
          }
        }
      }
      continue;
    }
    if (message.role === "toolResult") {
      const row = rows.get(message.toolCallId);
      if (row) {
        row.result = { content: message.content ?? [], details: message.details };
        row.isError = Boolean(message.isError);
        row.status = message.isError ? "error" : "done";
      }
    }
  }

  closeCurrentGroup();
  const fresh = createGroup();
  currentGroupId = fresh.id;
}

function shortenPath(path: string): string {
  if (!path) return "";
  const home = homedir();
  if (path === home) return "~";
  if (path.startsWith(`${home}/`)) return `~${path.slice(home.length)}`;
  return path;
}

function truncate(text: string, max: number): string {
  const singleLine = text.replace(/\s+/g, " ").trim();
  return singleLine.length > max ? `${singleLine.slice(0, max - 1)}…` : singleLine;
}

function getResultText(result: StoredResult | undefined): string {
  if (!result || !Array.isArray(result.content)) return "";
  return result.content
    .filter((c) => c.type === "text")
    .map((c) => c.text ?? "")
    .join("\n");
}

function formatDuration(ms: number): string {
  const seconds = ms / 1000;
  if (seconds < 60) return `${seconds.toFixed(1)}s`;
  const total = Math.floor(seconds);
  const minutes = Math.floor(total / 60);
  const remainder = total % 60;
  if (minutes < 60) return `${minutes}m ${remainder}s`;
  const hours = Math.floor(minutes / 60);
  return `${hours}h ${minutes % 60}m`;
}

function diffStats(row: Row): { added: number; removed: number } | undefined {
  const details = row.result?.details as { diff?: unknown } | undefined;
  const diff = typeof details?.diff === "string" ? details.diff : undefined;
  if (!diff) return undefined;
  let added = 0;
  let removed = 0;
  for (const line of diff.split("\n")) {
    if (line.startsWith("+++") || line.startsWith("---")) continue;
    if (line.startsWith("+")) added++;
    else if (line.startsWith("-")) removed++;
  }
  return { added, removed };
}

function statusSuffix(row: Row, theme: any): string {
  if (row.status === "running" || row.status === "pending") return theme.fg("muted", " …");
  if (row.isError || row.status === "error") return theme.fg("error", " ✗");
  return "";
}

function formatCompactCall(row: Row, theme: any): string {
  const args = row.args ?? {};
  const title = (text: string) => theme.fg("toolTitle", theme.bold(text));
  const accent = (text: string) => theme.fg("accent", text);
  const muted = (text: string) => theme.fg("muted", text);
  const str = (value: unknown): string =>
    typeof value === "string" ? value : value == null ? "" : String(value);

  let text: string;
  switch (row.name) {
    case "read": {
      const path = shortenPath(str(args.path ?? args.file_path));
      let line = `${title("read")} ${path ? accent(path) : muted("...")}`;
      const range = formatReadLineRange(args.offset, args.limit);
      if (range) line += theme.fg("warning", range);
      text = line;
      break;
    }
    case "edit": {
      const path = shortenPath(str(args.path ?? args.file_path));
      let line = `${title("edit")} ${path ? accent(path) : muted("...")}`;
      const stats = diffStats(row);
      if (stats) {
        line += theme.fg("success", ` +${stats.added}`) + theme.fg("error", ` -${stats.removed}`);
      }
      text = line;
      break;
    }
    case "write": {
      const path = shortenPath(str(args.path ?? args.file_path));
      const content = str(args.content);
      const lines = content ? content.split("\n").length : 0;
      text = `${title("write")} ${path ? accent(path) : muted("...")}${lines > 0 ? muted(` (${lines} lines)`) : ""}`;
      break;
    }
    case "bash":
    case "powershell": {
      const command = truncate(str(args.command), 110) || "...";
      const prompt = row.name === "powershell" ? "PS>" : "$";
      const timeout = typeof args.timeout === "number" ? muted(` (timeout ${args.timeout}s)`) : "";
      text = `${title(`${prompt} ${command}`)}${timeout}`;
      break;
    }
    case "grep": {
      const pattern = str(args.pattern);
      const path = shortenPath(str(args.path) || ".");
      let line = `${title("grep")} ${accent(`/${pattern}/`)} ${muted(`in ${path}`)}`;
      if (args.glob) line += muted(` (${str(args.glob)})`);
      if (args.limit !== undefined) line += muted(` limit ${args.limit}`);
      text = line;
      break;
    }
    case "find": {
      const pattern = str(args.pattern);
      const path = shortenPath(str(args.path) || ".");
      let line = `${title("find")} ${accent(pattern)} ${muted(`in ${path}`)}`;
      if (args.limit !== undefined) line += muted(` (limit ${args.limit})`);
      text = line;
      break;
    }
    case "ls": {
      const path = shortenPath(str(args.path) || ".");
      let line = `${title("ls")} ${accent(path)}`;
      if (args.limit !== undefined) line += muted(` (limit ${args.limit})`);
      text = line;
      break;
    }
    case "web_search": {
      const query = truncate(str(args.query), 100);
      text = `${title("web_search")} ${accent(query)}`;
      break;
    }
    case "fetch_content": {
      const url = truncate(
        str(args.url) || (Array.isArray(args.urls) ? args.urls.join(", ") : ""),
        100,
      );
      text = `${title("fetch_content")} ${accent(url)}`;
      break;
    }
    default: {
      let preview = "";
      try {
        preview =
          args == null ? "" : typeof args === "object" ? JSON.stringify(args) : String(args);
      } catch {
        preview = "";
      }
      text = `${title(row.name)}${preview ? ` ${muted(truncate(preview, 100))}` : ""}`;
      break;
    }
  }

  return text + statusSuffix(row, theme);
}

function errorPreview(row: Row, theme: any, maxLines = 2): string {
  if (!row.isError && row.status !== "error") return "";
  const text = getResultText(row.result).trim();
  if (!text) return "";
  const lines = text.split("\n").slice(0, maxLines);
  return lines.map((line) => `\n${theme.fg("error", `  ${line}`)}`).join("");
}

function summarizeRows(folded: Row[]): string {
  const names: string[] = [];
  for (const row of folded) {
    if (!names.includes(row.name)) names.push(row.name);
  }
  let summary = names.join(", ");
  if (folded.length > 1) summary += ` (${folded.length})`;
  return summary;
}

function tailStartIndex(group: Group): number {
  if (group.closed || group.id !== currentGroupId) return group.rows.length;
  if (group.rows.length === 0) return 0;
  let start = group.rows.length - 1;
  for (let i = 0; i < group.rows.length; i++) {
    const status = group.rows[i].status;
    if (status === "running" || status === "pending") {
      start = Math.min(start, i);
      break;
    }
  }
  return Math.max(0, start);
}

function emptyComponent(): Component {
  return new Container();
}

function renderExpandedGroup(group: Group, theme: any, context: ToolRenderContext): Component {
  const container = new Container();
  for (let index = 0; index < group.rows.length; index++) {
    const row = group.rows[index];
    if (index > 0) container.addChild(new Spacer(1));

    const base = baseRenderers.get(row.name);
    if (base) {
      const state: any = {};
      const common = {
        args: row.args,
        toolCallId: row.id,
        invalidate: () => {},
        state,
        cwd: context.cwd,
        executionStarted: row.executionStarted || true,
        argsComplete: false,
        isPartial: row.status === "running" || row.status === "pending",
        expanded: true,
        showImages: context.showImages,
        isError: row.isError,
        durationMs: row.durationMs,
        outputPad: context.outputPad,
        keyText: context.keyText,
        keyHint: context.keyHint,
      };
      try {
        if (base.renderCall) {
          container.addChild(
            base.renderCall(row.args, theme, { ...common, lastComponent: undefined } as any),
          );
        }
        if (row.result) {
          if (base.renderResult) {
            container.addChild(
              base.renderResult(
                { content: row.result.content, details: row.result.details },
                { expanded: true, isPartial: false },
                theme,
                { ...common, lastComponent: undefined } as any,
              ),
            );
          } else {
            const output = getResultText(row.result);
            if (output) {
              container.addChild(
                new Text(
                  output
                    .split("\n")
                    .map((line) => theme.fg("toolOutput", line))
                    .join("\n"),
                  context.outputPad,
                  0,
                ),
              );
            }
          }
        } else {
          container.addChild(new Text(theme.fg("muted", "実行中…"), context.outputPad, 0));
        }
      } catch {
        container.addChild(new Text(formatCompactCall(row, theme), context.outputPad, 0));
        const output = getResultText(row.result);
        if (output) {
          container.addChild(
            new Text(
              output
                .split("\n")
                .map((line) => theme.fg("toolOutput", line))
                .join("\n"),
              context.outputPad,
              0,
            ),
          );
        }
      }
    } else {
      container.addChild(new Text(formatCompactCall(row, theme), context.outputPad, 0));
      if (row.result) {
        const output = getResultText(row.result);
        if (output) {
          container.addChild(
            new Text(
              output
                .split("\n")
                .map((line) => theme.fg("toolOutput", line))
                .join("\n"),
              context.outputPad,
              0,
            ),
          );
        }
      } else if (row.status === "running" || row.status === "pending") {
        container.addChild(new Text(theme.fg("muted", "実行中…"), context.outputPad, 0));
      }
    }
  }
  return container;
}

function renderExpandedSingleRow(row: Row, theme: any, context: ToolRenderContext): Component {
  const group: Group = { id: -1, rows: [row], closed: true, detailExpanded: true };
  return renderExpandedGroup(group, theme, context);
}

function renderRowCall(row: Row, theme: any, context: ToolRenderContext): Component {
  const group = groups.get(row.groupId);
  if (!group) return new Text(formatCompactCall(row, theme), context.outputPad, 0);

  const index = group.rows.indexOf(row);
  const isSummaryRow = index === 0;

  if (isSummaryRow) {
    const wasDetailExpanded = group.detailExpanded;
    group.detailExpanded = context.expanded;
    if (wasDetailExpanded !== group.detailExpanded) {
      markGroupDirty(group.id);
    }

    if (context.expanded) {
      const container = new Container();
      if (group.rows.length > 1) {
        container.addChild(
          new Text(
            `${theme.fg("accent", "▼")} ${theme.fg("muted", summarizeRows(group.rows))}`,
            context.outputPad,
            0,
          ),
        );
        container.addChild(new Spacer(1));
      }
      container.addChild(renderExpandedGroup(group, theme, context));
      return container;
    }

    const start = tailStartIndex(group);
    const folded = group.rows.slice(0, start);
    if (folded.length === 0) {
      return new Text(
        formatCompactCall(row, theme) + errorPreview(row, theme),
        context.outputPad,
        0,
      );
    }
    if (folded.length === 1) {
      const only = folded[0];
      return new Text(
        formatCompactCall(only, theme) + errorPreview(only, theme),
        context.outputPad,
        0,
      );
    }

    let text = `${theme.fg("accent", "▶")} ${theme.fg("muted", summarizeRows(folded))}`;
    for (const foldedRow of folded) {
      if (!foldedRow.isError && foldedRow.status !== "error") continue;
      const errorText = getResultText(foldedRow.result).trim().split("\n")[0];
      const label = errorText || `${foldedRow.name} failed`;
      text += `\n${theme.fg("error", `  ✗ ${truncate(label, 120)}`)}`;
    }
    return new Text(text, context.outputPad, 0);
  }

  if (group.detailExpanded) return emptyComponent();

  if (context.expanded) {
    return renderExpandedSingleRow(row, theme, context);
  }

  const start = tailStartIndex(group);
  if (index >= start) {
    return new Text(formatCompactCall(row, theme) + errorPreview(row, theme), context.outputPad, 0);
  }

  return emptyComponent();
}

function makeRenderers(toolName: string, base?: BaseRenderers) {
  return {
    renderShell: "self" as const,
    renderCall(args: any, theme: any, context: ToolRenderContext): Component {
      const row = registerRow(context.toolCallId, toolName, args);
      row.args = args ?? row.args;
      row.executionStarted = row.executionStarted || context.executionStarted;
      row.argsComplete = row.argsComplete || context.argsComplete;
      row.invalidate = context.invalidate;
      if (row.status === "pending" && context.executionStarted) row.status = "running";
      return renderRowCall(row, theme, context);
    },
    renderResult(
      result: any,
      options: { expanded: boolean; isPartial: boolean },
      theme: any,
      context: ToolRenderContext,
    ): Component {
      const row = registerRow(context.toolCallId, toolName, context.args);
      const previousResult = row.result;
      const previousStatus = row.status;
      const previousIsError = row.isError;
      const previousDuration = row.durationMs;

      row.args = context.args ?? row.args;
      row.invalidate = context.invalidate;
      const content = result?.content ?? [];
      const details = result?.details;
      if (previousResult?.content !== content || previousResult?.details !== details) {
        row.result = { content, details };
      }
      row.isError = Boolean(context.isError);
      if (context.durationMs !== undefined) row.durationMs = context.durationMs;
      if (options.isPartial) {
        row.status = "running";
      } else {
        row.status = row.isError ? "error" : "done";
      }

      const changed =
        previousResult !== row.result ||
        previousStatus !== row.status ||
        previousIsError !== row.isError ||
        previousDuration !== row.durationMs;
      if (changed) markGroupDirty(row.groupId);
      return emptyComponent();
    },
  };
}

export default function (pi: ExtensionAPI) {
  const cwd = process.cwd();
  const builtInTools: Record<string, any> = {
    read: createReadToolDefinition(cwd),
    bash: createBashToolDefinition(cwd),
    edit: createEditToolDefinition(cwd),
    write: createWriteToolDefinition(cwd),
    find: createFindToolDefinition(cwd),
    grep: createGrepToolDefinition(cwd),
    ls: createLsToolDefinition(cwd),
  };

  const overridden = new Set<string>();
  for (const [name, definition] of Object.entries(builtInTools)) {
    baseRenderers.set(name, {
      renderCall: definition.renderCall,
      renderResult: definition.renderResult,
    });
    const renderers = makeRenderers(name, baseRenderers.get(name));
    pi.registerTool({
      ...definition,
      renderShell: "self",
      renderCall: renderers.renderCall,
      renderResult: renderers.renderResult,
    });
    overridden.add(name);
  }

  pi.registerToolRenderer((toolName, next) => {
    if (overridden.has(toolName)) return next();
    const base = next();
    const existing = baseRenderers.get(toolName);
    if (!existing && base) {
      baseRenderers.set(toolName, {
        renderCall: base.renderCall,
        renderResult: base.renderResult,
      });
    }
    return makeRenderers(toolName, baseRenderers.get(toolName));
  });

  pi.on("session_start", async (_event, ctx) => {
    rebuildFromSession(ctx);
    // An empty hidden label removes collapsed thinking rows entirely; ctrl+t still shows the thinking content.
    ctx.ui.setHiddenThinkingLabel("");
  });

  pi.on("session_tree", async (_event, ctx) => {
    rebuildFromSession(ctx);
  });

  pi.on("message_start", async (event) => {
    const message: any = event.message;
    if (message?.role === "user" || message?.role === "custom") {
      startNewGroup();
      return;
    }
    if (message?.role === "assistant") {
      textBarrierSeen = false;
      assistantToolCallIds = [];
      handleAssistantMessage(message);
      return;
    }
    if (message?.role === "toolResult") {
      handleToolResultMessage(message);
    }
  });

  pi.on("message_update", async (event) => {
    const message: any = event.message;
    if (message?.role === "assistant") handleAssistantMessage(message);
  });

  pi.on("message_end", async (event) => {
    const message: any = event.message;
    if (message?.role === "assistant") {
      handleAssistantMessage(message);
      if (message.stopReason === "error" || message.stopReason === "aborted") closeCurrentGroup();
      return;
    }
    if (message?.role === "toolResult") {
      handleToolResultMessage(message);
    }
  });

  pi.on("tool_execution_start", async (event: any) => {
    if (event.parentToolCallId) return;
    const row = registerRow(event.toolCallId, event.toolName, event.args);
    row.executionStarted = true;
    if (row.status === "pending") row.status = "running";
    markGroupDirty(row.groupId);
  });

  pi.on("tool_execution_end", async (event: any) => {
    if (event.parentToolCallId) return;
    const row = registerRow(event.toolCallId, event.toolName, undefined);
    row.isError = Boolean(event.isError);
    row.status = event.isError ? "error" : "done";
    if (typeof event.durationMs === "number") row.durationMs = event.durationMs;
    if (event.result && typeof event.result === "object") {
      const result: any = event.result;
      row.result = { content: result.content ?? [], details: result.details };
    }
    markGroupDirty(row.groupId);
  });

  pi.on("agent_end", async () => {
    closeCurrentGroup();
  });

  pi.on("agent_settled", async () => {
    closeCurrentGroup();
  });
}
