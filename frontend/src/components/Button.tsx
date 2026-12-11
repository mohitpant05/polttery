import type { ButtonHTMLAttributes } from 'react';

type Variant = 'primary' | 'secondary' | 'danger' | 'success';

// Same visual language as the existing hand-styled buttons (Login, ApprovalQueue,
// WorkerEntry), collected here so new pages do not add one-off button styles.
const VARIANT: Record<Variant, string> = {
  primary: 'bg-accent text-white',
  secondary: 'border border-border bg-white text-ink-2',
  danger: 'bg-critical text-white',
  success: 'bg-good text-white',
};

type Props = ButtonHTMLAttributes<HTMLButtonElement> & { variant?: Variant };

export function Button({ variant = 'primary', className = '', type = 'button', ...rest }: Props) {
  return (
    <button
      type={type}
      className={`min-h-11 rounded-[10px] px-4 text-[12.5px] font-bold disabled:opacity-60 ${VARIANT[variant]} ${className}`}
      {...rest}
    />
  );
}
