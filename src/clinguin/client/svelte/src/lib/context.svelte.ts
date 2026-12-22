/**
 * App-wide state and server communication for Clinguin.
 *
 * This file defines the AppContext class, which holds the global state of the app and methods for connecting to the backend, fetching the UI, and handling operations.
 * It uses Svelte's $state for reactivity and is instantiated as a singleton exported as appContext.
 */

import { parseUpdateOperation, toWebSocketUrl, aspArgumentSplitter, toAspTerm } from '$lib/utils';
import type { AppError } from '$lib/types';
import { tick } from 'svelte';
import { toast } from 'svelte-sonner';

// Vite dev runs on 5173 and still needs the backend on 8000.
// When the bundled app is served by client.py, default to same-origin so one public URL is enough.
const DEFAULT_SERVER_URL = typeof window !== 'undefined' && window.location.port !== '5173'
  ? window.location.origin
  : 'http://127.0.0.1:8000';
import type { ClinguinNode, ClinguinWhen, InfoResponse, ContextItem } from '$lib/types';

class AppContext {
  serverUrl = $state(import.meta.env.VITE_SERVER_URL || DEFAULT_SERVER_URL);
  sessionId = $state('');
  version = $state(1);
  cssVersion = $state(0);
  connectionPromise = $state<Promise<void> | null>(null);
  loading = $state(false);
  ui = $state<ClinguinNode | null>(null);
  ds = $state<unknown>(null);
  context = $state<ContextItem[]>([]);
  files = $state<Record<string, string>>({});
  connected = $state(false);
  inspectorEnabled = $state(false);
  //fieldErrors = $state<Record<string, string>>({});

  /** Adds a key-value pair to the context. If the key already exists, its value is updated. */
  addContext = (key: string, value: string) => {
    const item = this.context.find((c) => c.key === key);
    if (item) item.value = value;
    else this.context.push({ key, value });
  };

  /** Clears all key-value pairs from the context. */
  clearContext = (): void => {
    this.context.length = 0;
  };


  drops: ClinguinWhen[] = [];

  handleDrag = async (e: DragEvent): Promise<void> => {
	for (let el = e.target as Element | null; el; el = el.parentElement) {
		const whens = this.drops.filter((w) => w.event === `drop(${el.id})`);
		if (!whens.length) continue;
		e.preventDefault();
		if (e.type === 'drop') for (const w of whens) await this.handleWhen(w);
		return;
	}
  };


  addFormContext = async (
    form: HTMLFormElement,
    submitter?: HTMLElement | null
  ): Promise<void> => {
    for (const [key, value] of new FormData(form, submitter)) {
      if (typeof value === 'string') {
        const input = form.elements.namedItem(key);
        const type =
          input instanceof RadioNodeList
            ? 'radio'
            : (input as HTMLInputElement | null)?.type;

        this.addContext(key, toAspTerm(value, type));
      } else if (value.name) {
        this.addContext(key, JSON.stringify(value.name));
        this.files[value.name] = await value.text();
      }
    }
  };

  private ws: WebSocket | null = null;
  private _dispatchingUiReady = false;

  error = $state<AppError | null>(null);

  private _errorMessage = (err: unknown): string =>
    err instanceof Error ? err.message : 'Unknown error.';


  connect = () => {
    this.connectionPromise = this._connect();
    return this.connectionPromise;
  };

  /** Opens the WebSocket then fetches the initial UI. Throws on any failure. */
  private _connect = async (): Promise<void> => {
    await this._openWebSocket();
    const data = await this._doFetchInfo();
    this.version = data.version;
    this.inspectorEnabled = data.features?.inspector ?? false;
    this.ui = data.ui ?? null;
    this.ds = data.ds ?? null;
    this.connected = true;  // set once, never reset
    await this._dispatchUiReady();
  };

  private _extractErrorMessage = async (response: Response): Promise<string> => {
    try {
      const body = await response.json();
      if (typeof body.detail === 'string') return body.detail;
    } catch { /* not JSON */ }
    return 'The server rejected the request. Please try again.';
  };


  /**
   * Opens a WebSocket connection to /ws.
   * Resolves once the server sends the session_id.
   * Also handles version_update messages from the server — triggered when
   * another client performs an operation in single-backend mode.
   */
  private _openWebSocket = (): Promise<void> => {
    return new Promise((resolve, reject) => {
      const wsUrl = `${toWebSocketUrl(this.serverUrl)}/ws`;
      this.ws = new WebSocket(wsUrl);

      this.ws.onmessage = async (event) => {
        const data = JSON.parse(event.data);
        if (data.session_id) {
          this.sessionId = data.session_id;
          resolve();
          return;
        }
        if (data.type === 'version_update') {
          this.version = data.new_version;
          await this.fetchInfo();
        }
      };

      this.ws.onerror = () => reject(new Error('WebSocket connection failed.'));
      this.ws.onclose = () => { this.ws = null; };
    });
  };

  /**
   * Core HTTP fetch for GET /info.
   * Throws on failure — callers decide how to handle the error.
   * Requires sessionId to be set before calling.
   */
  private _doFetchInfo = async (): Promise<InfoResponse> => {
    if (!this.sessionId) throw new Error('Missing session ID.');
    const response = await fetch(`${this.serverUrl}/info`, {
      method: 'GET',
      headers: { 'session-id': this.sessionId }
    });
    if (!response.ok) throw new Error(await this._extractErrorMessage(response));
    return response.json();
  };

  /**
   * Public wrapper around _doFetchInfo.
   * Sets loading/error state — used after version_update and after callOperation.
   */
  fetchInfo = async (): Promise<void> => {
    this.loading = true;
    try {
      const data = await this._doFetchInfo();
      this.version = data.version;
      this.cssVersion = data.css_version ?? this.cssVersion;
      this.inspectorEnabled = data.features?.inspector ?? false;
      this.ui = data.ui ?? null;
      this.ds = data.ds ?? null;
      this.clearContext();
	  this.drops = [];
      this.files = {};
      if (this.ui === null) {
        this.error = { code: 500, title: 'Server error', message: 'Unexpected response format. Expected ui field.' };
      } else {
        await this._dispatchUiReady();
      }
    } catch (err) {
      this.error = { code: 500, title: 'Server Error', message: this._errorMessage(err) };
    } finally {
      this.loading = false;
    }
  };

  private _dispatchUiReady = async (): Promise<void> => {
    if (!this.ui || this._dispatchingUiReady) return;

    this._dispatchingUiReady = true;
    try {
      await tick();

      const dispatch = async (node: ClinguinNode): Promise<void> => {
        for (const when of node.when ?? []) {
          if (when.event === 'update') {
            await this.handleWhen(when);
          }
        }
        for (const child of node.children ?? []) {
          await dispatch(child);
        }
      };

      await dispatch(this.ui);
    } finally {
      this._dispatchingUiReady = false;
    }
  };

  /**
   * Routes a when/4 action to the appropriate handler.
   */
  handleWhen = async (when: ClinguinWhen, event?: Event, value?: unknown): Promise<void> => {
    if (!when) return;
    switch (when.action) {
      case 'call': {
        if (!when.operation) return;
        const form =
          event?.type === 'submit' && event.target instanceof HTMLFormElement
            ? event.target
            : undefined;
        await this.callOperation(when.operation, form);
        return;
      }
      case 'update':
        if (!when.operation) return;
        const parsed = parseUpdateOperation(when.operation);
        if (!parsed) {
          console.warn('update: invalid operation:', when.operation);
          return;
        }
        this._applyUpdate(parsed.id, parsed.key, parsed.value);
        return;
      case 'context': {
        const op = when.operation?.trim() ?? '';
        const parts = op.startsWith('(') ? aspArgumentSplitter(op.slice(1, -1)) : [];
        if (parts.length !== 2) {
          console.warn('context: expected (Key, Value), got', when.operation);
          return;
        }
        const [key, raw] = parts;
        const target = event?.target as HTMLInputElement | null;
        const term = value !== undefined ? String(value) : toAspTerm(target?.value ?? '', target?.type);
        const resolved = raw === '_value' ? term : raw;
        this.addContext(key, resolved);
        return;
      }
      default:
        console.warn('Unsupported action:', when);
    }
  };

  /**
   * Sends a POST /operation request to the backend.
   * Includes the current version for conflict detection.
   * On 409 (version conflict), syncs with the latest UI before rethrowing.
   * On success, fetches the updated UI.
   */
  private _clearFormInvalid = (form?: HTMLFormElement): void => {
    if (!form) return;
    console.log("Clearing form invalid state for form: ", form);
    for (const element of Array.from(form.elements)) {
      element.removeAttribute('aria-invalid');
    }
  };

  private _markFormInvalid = (form: HTMLFormElement | undefined, message: string): void => {
    this._clearFormInvalid(form);
    if (!form) return;

    const prefixes = ['Missing required value for ', 'Invalid value for '];
    const prefix = prefixes.find((candidate) => message.startsWith(candidate));
    const fieldName = prefix ? message.slice(prefix.length) : '';
    if (!fieldName) return;

    const matchingControls = form.elements.namedItem(fieldName);
    const controls =
      matchingControls instanceof RadioNodeList
        ? Array.from(matchingControls)
        : matchingControls
          ? [matchingControls]
          : [];
    for (const control of controls) {
      control.setAttribute('aria-invalid', 'true');
    }
  };

  callOperation = async (operation: string, form?: HTMLFormElement): Promise<void> => {
    this.loading = true;
    this._clearFormInvalid(form);

    try {
      const context = $state.snapshot(this.context);

      const files = $state.snapshot(this.files);

      const response = await fetch(`${this.serverUrl}/operation`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json', 'session-id': this.sessionId },
        body: JSON.stringify({ operation, client_version: this.version, context, files }),
      });

      if (response.status === 409) {
        await this.fetchInfo();
        toast.info('The view was updated in the meantime. Please try again.');
        return;
      }

      if (!response.ok) {
        const message = await this._extractErrorMessage(response);
        if (response.status === 400) {
          this._markFormInvalid(form, message);
          toast.warning(message);
          return;
        }
        this.error = { code: response.status, title: response.statusText, message };
        return;
      }

      this.clearContext();
      this.files = {};

      const data = await response.json();
      this.version = data.version ?? this.version;
      await this.fetchInfo();
    } catch (err) {
      // Only network-level failures reach here (fetch itself threw)
      this.error = { code: 503, title: 'Network Error', message: this._errorMessage(err) };
    } finally {
      this.loading = false;
    }
  };


  /** Applies an "update" operation locally without refetching the UI. */
  private _applyUpdate = (id: string, key: string, value: string): void => {
    if (!this.ui) return;

    const findAndUpdate = (node: ClinguinNode): boolean => {
      if (node.id === id) {
        const existing = (node.attributes ?? []).find((a) => a.key === key);
        if (existing) {
          existing.value = value;
        } else {
          (node.attributes ??= []).push({ id, key, value });
        }
        return true;
      }
      return (node.children ?? []).some(findAndUpdate);
    };

    findAndUpdate(this.ui);
  };

}

export const appContext = new AppContext();
