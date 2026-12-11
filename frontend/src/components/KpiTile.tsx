import type { ReactNode } from 'react';

type Tone = 'mint' | 'lav' | 'blush' | 'peach';

const TONE_GRADIENT: Record<Tone, string> = {
  mint: 'from-mint-from to-mint-to',
  lav: 'from-lav-from to-lav-to',
  blush: 'from-blush-from to-blush-to',
  peach: 'from-peach-from to-peach-to',
};

type Props = {
  label: string;
  value: string;
  delta?: string;
  deltaTone?: 'up' | 'down' | 'flat';
  tone: Tone;
  icon: ReactNode;
  onClick?: () => void;
};

const DELTA_COLOR: Record<NonNullable<Props['deltaTone']>, string> = {
  up: 'text-[#0a7a2f]',
  down: 'text-[#b4231f]',
  flat: 'text-ink-muted',
};

export function KpiTile({ label, value, delta, deltaTone = 'flat', tone, icon, onClick }: Props) {
  const cls = `relative overflow-hidden rounded-[22px] border border-white/60 bg-gradient-to-br p-4 pb-3.5 shadow-[0_1px_1px_rgba(23,21,34,0.03),0_10px_24px_-10px_rgba(23,21,34,0.18)] ${TONE_GRADIENT[tone]}${onClick ? ' cursor-pointer transition-transform active:scale-[0.97]' : ''}`;
  return (
    <div className={cls} onClick={onClick} role={onClick ? 'button' : undefined} tabIndex={onClick ? 0 : undefined} onKeyDown={onClick ? (e) => { if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); onClick(); } } : undefined}>
      <div className="mb-2.5 flex items-center justify-between">
        <span className="text-[11.5px] font-semibold text-ink/65">{label}</span>
        <div className="flex size-[30px] items-center justify-center rounded-[9px] bg-white/55">{icon}</div>
      </div>
      <div className="text-[23px] font-extrabold tracking-tight tabular-nums">{value}</div>
      {delta && <div className={`mt-1 text-[11.3px] font-bold tabular-nums ${DELTA_COLOR[deltaTone]}`}>{delta}</div>}
    </div>
  );
}
