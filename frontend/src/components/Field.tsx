import type { InputHTMLAttributes, ReactNode, SelectHTMLAttributes } from 'react';

// 16px text (text-base) keeps iOS from zooming on focus; min-h-12 is a touch target.
const CONTROL = 'min-h-12 w-full rounded-[12px] border border-border bg-white px-3 text-base text-ink';

function Label({ label, children }: { label: string; children: ReactNode }) {
  return (
    <label className="flex min-w-0 flex-col gap-1 text-[12.5px] font-semibold">
      {label}
      {children}
    </label>
  );
}

type TextFieldProps = InputHTMLAttributes<HTMLInputElement> & { label: string };

export function TextField({ label, className = '', ...rest }: TextFieldProps) {
  return (
    <Label label={label}>
      <input className={`${CONTROL} ${className}`} {...rest} />
    </Label>
  );
}

type SelectFieldProps = SelectHTMLAttributes<HTMLSelectElement> & { label: string };

export function SelectField({ label, className = '', children, ...rest }: SelectFieldProps) {
  return (
    <Label label={label}>
      <div className="relative">
        <select className={`${CONTROL} appearance-none pr-10 ${className}`} {...rest}>
          {children}
        </select>
        <svg className="pointer-events-none absolute right-3.5 top-1/2 size-4 -translate-y-1/2 text-ink/50" viewBox="0 0 20 20" fill="currentColor" aria-hidden="true">
          <path fillRule="evenodd" d="M5.22 8.22a.75.75 0 0 1 1.06 0L10 11.94l3.72-3.72a.75.75 0 1 1 1.06 1.06l-4.25 4.25a.75.75 0 0 1-1.06 0L5.22 9.28a.75.75 0 0 1 0-1.06Z" clipRule="evenodd" />
        </svg>
      </div>
    </Label>
  );
}
