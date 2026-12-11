import type { ReactNode } from 'react';

type AvatarProps = {
  label: string;
  from: string;
  to: string;
  size?: number;
};

export function Avatar({ label, from, to, size = 30 }: AvatarProps) {
  const initials = label
    .split(/\s+/)
    .filter(Boolean)
    .slice(0, 2)
    .map((part) => part[0]?.toUpperCase())
    .join('');

  return (
    <div
      role="img"
      aria-label={label}
      title={label}
      className="flex shrink-0 items-center justify-center rounded-full text-[11px] font-bold text-ink/70"
      style={{ width: size, height: size, background: `linear-gradient(135deg, ${from}, ${to})` }}
    >
      {initials}
    </div>
  );
}

type LogoMarkProps = {
  label: string;
  children: ReactNode;
  size?: number;
};

export function LogoMark({ label, children, size = 34 }: LogoMarkProps) {
  return (
    <div
      role="img"
      aria-label={label}
      title={label}
      className="flex shrink-0 items-center justify-center rounded-[10px] bg-gradient-to-br from-mint-from to-mint-to shadow-[0_1px_1px_rgba(23,21,34,0.03),0_10px_24px_-10px_rgba(23,21,34,0.18)]"
      style={{ width: size, height: size }}
    >
      {children}
    </div>
  );
}
