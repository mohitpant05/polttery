import { useCallback, useEffect, useState } from 'react';
import { ConnectError } from './api';

export type LoadState<T> =
  | { status: 'loading' }
  | { status: 'error'; message: string }
  | { status: 'ready'; data: T };

/** Message for a failed call: the server's own message when it sent one, else null (caller shows the translated fallback). */
export function serverMessage(err: unknown): string | null {
  return err instanceof ConnectError ? err.message : null;
}

/**
 * Loads once on mount and again on reload(). A superseded or unmounted
 * request never writes state. `fallbackMessage` is the (translated) text used
 * when the failure did not come from the server.
 */
export function useLoad<T>(load: () => Promise<T>, fallbackMessage: string, enabled = true) {
  const [state, setState] = useState<LoadState<T>>({ status: 'loading' });
  const [reloadKey, setReloadKey] = useState(0);

  useEffect(() => {
    if (!enabled) return;
    let cancelled = false;
    load()
      .then((data) => {
        if (!cancelled) setState({ status: 'ready', data });
      })
      .catch((err: unknown) => {
        if (!cancelled) setState({ status: 'error', message: serverMessage(err) ?? fallbackMessage });
      });
    return () => {
      cancelled = true;
    };
    // `load` is a stable module function and `fallbackMessage` is only read
    // when a request fails, so neither should re-trigger a fetch.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [reloadKey, enabled]);

  const reload = useCallback(() => {
    // Keep showing the current list while it refreshes (no skeleton flash
    // or scroll jump after an action); only a failed/initial state resets.
    setState((s) => (s.status === 'ready' ? s : { status: 'loading' }));
    setReloadKey((k) => k + 1);
  }, []);

  return { state, reload };
}
