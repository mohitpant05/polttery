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
      <select className={`${CONTROL} ${className}`} {...rest}>
        {children}
      </select>
    </Label>
  );
}
