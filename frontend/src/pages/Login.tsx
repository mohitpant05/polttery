import { useState } from 'react';
import type { FormEvent } from 'react';
import { useTranslation } from 'react-i18next';
import { LanguageSwitcher } from '../components/LanguageSwitcher';
import { ConnectError } from '../lib/api';
import { useAuth } from '../lib/auth';

const DEMO_ACCOUNTS = [
  { labelKey: 'auth.login.demo.owner', email: 'pranav.mittal@demo.sundarpoultry.test' },
  { labelKey: 'auth.login.demo.manager', email: 'asha.rao@demo.sundarpoultry.test' },
  { labelKey: 'auth.login.demo.supervisor', email: 'vikram.shah@demo.sundarpoultry.test' },
  { labelKey: 'auth.login.demo.worker', email: 'ramesh.kumar@demo.sundarpoultry.test' },
] as const;
const DEMO_PASSWORD = 'Demo12345!';

const FIELD = 'min-h-12 w-full rounded-[12px] border border-border bg-white px-3 text-base text-ink';

export function Login() {
  const { t } = useTranslation();
  const { login } = useAuth();
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);

  async function doLogin(e: string, p: string) {
    setBusy(true);
    setError(null);
    try {
      await login(e, p);
    } catch (err) {
      setError(err instanceof ConnectError ? err.message : t('common.unreachable'));
    } finally {
      setBusy(false);
    }
  }

  function onSubmit(e: FormEvent) {
    e.preventDefault();
    void doLogin(email, password);
  }

  return (
    <div className="flex min-h-dvh items-center justify-center p-4">
      <div className="w-full max-w-sm rounded-[22px] border border-border bg-surface p-5 shadow-[0_1px_2px_rgba(23,21,34,0.04),0_12px_32px_-12px_rgba(23,21,34,0.14)]">
        <div className="mb-5 text-center">
          <div className="mx-auto mb-2 flex size-11 items-center justify-center rounded-[12px] bg-gradient-to-br from-mint-from to-mint-to">
            <svg viewBox="0 0 24 24" fill="none" stroke="#0f5132" strokeWidth={2} className="size-5">
              <path d="M4 12l4-7 4 7-4 7-4-7z" />
              <path d="M12 12l4-7 4 7-4 7-4-7z" />
            </svg>
          </div>
          <h1 className="text-[17px] font-extrabold">Sundar Poultry Group</h1>
          <p className="text-[12px] text-ink-muted">{t('app.name')}</p>
        </div>

        <form onSubmit={onSubmit} noValidate className="flex flex-col gap-3">
          <label className="flex flex-col gap-1 text-[12.5px] font-semibold">
            {t('auth.login.email')}
            <input
              type="email"
              autoComplete="username"
              required
              value={email}
              onChange={(e) => setEmail(e.target.value)}
              className={FIELD}
            />
          </label>
          <label className="flex flex-col gap-1 text-[12.5px] font-semibold">
            {t('auth.login.password')}
            <input
              type="password"
              autoComplete="current-password"
              required
              value={password}
              onChange={(e) => setPassword(e.target.value)}
              className={FIELD}
            />
          </label>
          {error && (
            <p role="alert" className="text-[12.5px] font-semibold text-[#b4231f]">
              {error}
            </p>
          )}
          <button
            type="submit"
            disabled={busy}
            className="min-h-12 rounded-[12px] bg-gradient-to-br from-accent to-accent-2 px-4 text-[14.5px] font-extrabold text-white disabled:opacity-60"
          >
            {busy ? t('auth.login.signingIn') : t('auth.login.signIn')}
          </button>
        </form>

        <div className="mt-5 border-t border-border pt-4">
          <p className="mb-2 text-[11px] font-semibold uppercase tracking-wide text-ink-muted">
            {t('auth.login.demoAccounts', { password: DEMO_PASSWORD })}
          </p>
          <div className="grid grid-cols-2 gap-2">
            {DEMO_ACCOUNTS.map((a) => (
              <button
                key={a.email}
                type="button"
                disabled={busy}
                onClick={() => void doLogin(a.email, DEMO_PASSWORD)}
                className="min-h-11 rounded-[10px] border border-border bg-white px-2 text-[12.5px] font-semibold text-ink-2 disabled:opacity-60"
              >
                {t(a.labelKey)}
              </button>
            ))}
          </div>
        </div>
        <div className="mt-4 flex justify-center">
          <LanguageSwitcher />
        </div>
      </div>
    </div>
  );
}
