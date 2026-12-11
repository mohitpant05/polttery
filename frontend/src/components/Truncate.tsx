type TruncateProps = {
  text: string;
  max?: number;
  className?: string;
};

export const TRUNCATE_DEFAULT_MAX = 15;

export function truncateLabel(text: string, max: number = TRUNCATE_DEFAULT_MAX): string {
  return text.length > max ? `${text.slice(0, max).trimEnd()}...` : text;
}

export function Truncate({ text, max = TRUNCATE_DEFAULT_MAX, className }: TruncateProps) {
  const isTruncated = text.length > max;
  return (
    <span className={className} title={isTruncated ? text : undefined}>
      {truncateLabel(text, max)}
    </span>
  );
}
