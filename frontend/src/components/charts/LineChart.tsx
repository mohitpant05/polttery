import { useId, useMemo, useRef, useState } from 'react';
import { useChartTooltip } from '../../lib/chartTooltip';

type Props = {
  labels: string[];
  values: number[];
  color: string;
  unit?: string;
  formatValue?: (n: number) => string;
  width?: number;
  height?: number;
};

const PAD = { t: 16, r: 14, b: 26, l: 38 };

export function LineChart({ labels, values, color, unit = '', formatValue, width = 540, height = 220 }: Props) {
  const svgRef = useRef<SVGSVGElement>(null);
  const tooltip = useChartTooltip();
  const [hoverIndex, setHoverIndex] = useState<number | null>(null);
  const fmt = formatValue ?? ((n: number) => n.toLocaleString('en-IN'));

  const plotW = width - PAD.l - PAD.r;
  const plotH = height - PAD.t - PAD.b;

  const { points, max, min } = useMemo(() => {
    const max = Math.max(...values) * 1.1;
    const min = Math.min(...values) * 0.9;
    const x = (i: number) => PAD.l + (i / (values.length - 1)) * plotW;
    const y = (v: number) => PAD.t + plotH - ((v - min) / (max - min)) * plotH;
    return { points: values.map((v, i) => [x(i), y(v)] as const), max, min };
  }, [values, plotW, plotH]);

  const linePath = points.map((p, i) => `${i === 0 ? 'M' : 'L'}${p[0].toFixed(1)},${p[1].toFixed(1)}`).join(' ');
  const last = points.at(-1)!;
  const areaPath = `${linePath} L ${last[0].toFixed(1)},${(PAD.t + plotH).toFixed(1)} L ${points[0][0].toFixed(1)},${(PAD.t + plotH).toFixed(1)} Z`;
  const gradId = `grad-${useId().replace(/:/g, '')}`;

  function handleMove(e: React.MouseEvent<SVGRectElement>) {
    const rect = svgRef.current!.getBoundingClientRect();
    const mx = ((e.clientX - rect.left) * width) / rect.width;
    const idx = Math.max(0, Math.min(values.length - 1, Math.round(((mx - PAD.l) / plotW) * (values.length - 1))));
    setHoverIndex(idx);
    tooltip.show(
      e.clientX,
      e.clientY,
      <>
        <strong>{labels[idx]}</strong>
        <br />
        {unit}
        {fmt(values[idx])}
      </>,
    );
  }

  return (
    <svg ref={svgRef} viewBox={`0 0 ${width} ${height}`} width="100%" height={height}>
      <defs>
        <linearGradient id={gradId} x1="0" y1="0" x2="0" y2="1">
          <stop offset="0%" stopColor={color} stopOpacity={0.32} />
          <stop offset="100%" stopColor={color} stopOpacity={0} />
        </linearGradient>
      </defs>
      {[0, 1, 2, 3].map((s) => {
        const gy = PAD.t + (plotH / 3) * s;
        const val = max - ((max - min) / 3) * s;
        return (
          <g key={s}>
            <line x1={PAD.l} y1={gy} x2={width - PAD.r} y2={gy} stroke="var(--color-chart-grid)" strokeWidth={1} />
            <text x={PAD.l - 6} y={gy + 3.5} fontSize={9.5} fill="var(--color-chart-text-2)" textAnchor="end">
              {Math.round(val)}
            </text>
          </g>
        );
      })}
      <path d={areaPath} fill={`url(#${gradId})`} />
      <path d={linePath} fill="none" stroke={color} strokeWidth={2} strokeLinecap="round" strokeLinejoin="round" />
      <circle cx={last[0]} cy={last[1]} r={4} fill={color} />
      <text x={last[0] - 6} y={last[1] - 10} fontSize={11.5} fontWeight={700} fill="var(--color-chart-text)" textAnchor="end">
        {unit}
        {fmt(values.at(-1)!)}
      </text>
      {labels.map((l, i) => {
        if (i % 2 !== 0 && i !== labels.length - 1) return null;
        return (
          <text key={l} x={points[i][0]} y={height - 6} fontSize={9.5} fill="var(--color-chart-text-2)" textAnchor="middle">
            {l}
          </text>
        );
      })}
      {hoverIndex !== null && (
        <line
          x1={points[hoverIndex][0]}
          x2={points[hoverIndex][0]}
          y1={PAD.t}
          y2={PAD.t + plotH}
          stroke="var(--color-chart-axis)"
          strokeWidth={1}
          strokeDasharray="2,3"
        />
      )}
      <rect
        x={PAD.l}
        y={PAD.t}
        width={plotW}
        height={plotH}
        fill="transparent"
        onMouseMove={handleMove}
        onMouseLeave={() => {
          setHoverIndex(null);
          tooltip.hide();
        }}
      />
    </svg>
  );
}
