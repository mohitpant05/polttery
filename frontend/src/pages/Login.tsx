import { useState } from 'react';
import type { FormEvent } from 'react';
import { useTranslation } from 'react-i18next';
import { LanguageSwitcher } from '../components/LanguageSwitcher';
import { ConnectError } from '../lib/api';
import { useAuth } from '../lib/auth';

const DEMO_ACCOUNTS = [
  { labelKey: 'auth.login.demo.owner', email: 'aryan@patel.poltry' },
  { labelKey: 'auth.login.demo.manager', email: 'aryan+manager@patel.poltry' },
  { labelKey: 'auth.login.demo.supervisor', email: 'aryan+supervisor@patel.poltry' },
  { labelKey: 'auth.login.demo.worker', email: 'aryan+worker@patel.poltry' },
] as const;
const DEMO_PASSWORD = 'Demo12345!';

const FIELD =
  'h-[46px] w-full rounded-lg border border-[#d0d5dd] bg-white px-3 text-[15px] text-ink placeholder:text-[#98a2b3] focus:border-[#2563eb] focus:outline-none focus:ring-1 focus:ring-[#2563eb]';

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
    <div className="min-h-dvh bg-[#eef0f8]">
      <div className="sticky top-0 z-0 flex flex-col items-center bg-[#0a0a0a] px-10 pb-16 pt-10">
        <h1 className="mb-3 text-center text-[22px] font-extrabold italic tracking-tight text-white">
          Patel Poultry Farm
        </h1>
        <img src="/logo-white.png" alt="Patel Poultry Farm" className="h-[120px] w-auto object-contain" />
        <p className="mt-2 text-center text-[15px] font-light italic text-white/90">Since 1978</p>
        <p className="mt-2 text-center text-[10px] font-semibold uppercase tracking-[0.15em] text-white/50">
          Cracking good eggs for 50 years — fresh from our nest to yours
        </p>
      </div>

      <div className="relative z-10 mx-auto -mt-6 w-full max-w-[460px] rounded-2xl bg-white px-10 py-10 shadow-[0_4px_24px_rgba(0,0,0,0.12)]">

        {/* Third-party sign-in — built but hidden until ready */}
        <div className="hidden">
          <div className="flex justify-center gap-4">
            {(['Google', 'Microsoft', 'Apple', 'Salesforce', 'ChatGPT'] as const).map(
              (provider) => (
                <button
                  key={provider}
                  type="button"
                  className="flex flex-col items-center gap-1.5 rounded-lg border border-[#d0d5dd] px-4 py-3 text-[12px] text-[#6b7280] hover:bg-[#f9fafb]"
                >
                  <span className="text-lg">{provider[0]}</span>
                  {provider}
                </button>
              ),
            )}
          </div>
          <div className="my-5 flex items-center gap-3">
            <div className="h-px flex-1 bg-[#e5e7eb]" />
            <span className="text-[13px] text-[#9ca3af]">OR</span>
            <div className="h-px flex-1 bg-[#e5e7eb]" />
          </div>
        </div>

        <form onSubmit={onSubmit} noValidate className="flex flex-col gap-4">
          <label className="flex flex-col gap-1.5">
            <span className="text-[14px] font-bold text-ink">
              {t('auth.login.email')}
            </span>
            <input
              type="email"
              autoComplete="username"
              required
              placeholder={t('auth.login.emailPlaceholder', 'Enter your email address or username')}
              value={email}
              onChange={(e) => setEmail(e.target.value)}
              className={FIELD}
            />
          </label>

          <div className="flex flex-col gap-1.5">
            <label className="flex flex-col gap-1.5">
              <span className="text-[14px] font-bold text-ink">
                {t('auth.login.password')}
              </span>
              <input
                type="password"
                autoComplete="current-password"
                required
                placeholder={t('auth.login.passwordPlaceholder', 'Enter your password')}
                value={password}
                onChange={(e) => setPassword(e.target.value)}
                className={FIELD}
              />
            </label>
            <div className="text-right">
              <button type="button" className="text-[13px] text-[#2563eb] hover:underline">
                {t('auth.login.forgotPassword', 'Forgot password?')}
              </button>
            </div>
          </div>

          {error && (
            <p role="alert" className="text-[13px] font-semibold text-[#b4231f]">
              {error}
            </p>
          )}

          <button
            type="submit"
            disabled={busy}
            className="h-[46px] w-full rounded-lg bg-[#2563eb] text-[15px] font-bold text-white hover:bg-[#1d4ed8] disabled:opacity-60"
          >
            {busy ? t('auth.login.signingIn') : t('auth.login.logIn', 'Log in')}
          </button>
        </form>

        {/* Sign-up link — hidden until ready */}
        <p className="mt-5 hidden text-center text-[14px] text-[#6b7280]">
          Don&apos;t have an account?{' '}
          <button type="button" className="font-semibold text-[#2563eb] hover:underline">
            Sign up
          </button>
        </p>

        <div className="mt-6 border-t border-[#e5e7eb] pt-4">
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
                className="h-10 rounded-lg border border-[#d0d5dd] bg-white px-2 text-[12.5px] font-semibold text-ink-2 hover:bg-[#f9fafb] disabled:opacity-60"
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
      <div className="h-16" aria-hidden="true" />
    </div>
  );
}
