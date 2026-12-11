import { useId, useMemo, useRef } from 'react';
import { useChartTooltip } from '../../lib/chartTooltip';

type Props = {
  labels: string[];
  values: number[];
  color: string;
  unit?: string;
  width?: number;
  height?: number;
};

const PAD = { t: 10, r: 8, b: 10, l: 8 };

export function Sparkline({ labels, values, color, unit = '', width = 280, height = 90 }: Props) {
  const svgRef = useRef<SVGSVGElement>(null);
  const tooltip = useChartTooltip();
  const plotW = width - PAD.l - PAD.r;
  const plotH = height - PAD.t - PAD.b;

  const points = useMemo(() => {
    const max = Math.max(...values) * 1.08;
    const min = Math.min(...values) * 0.92;
    const x = (i: number) => PAD.l + (i / (values.length - 1)) * plotW;
    const y = (v: number) => PAD.t + plotH - ((v - min) / (max - min)) * plotH;
    return values.map((v, i) => [x(i), y(v)] as const);
  }, [values, plotW, plotH]);

  const linePath = points.map((p, i) => `${i === 0 ? 'M' : 'L'}${p[0].toFixed(1)},${p[1].toFixed(1)}`).join(' ');
  const last = points.at(-1)!;
  const areaPath = `${linePath} L ${last[0].toFixed(1)},${(PAD.t + plotH).toFixed(1)} L ${points[0][0].toFixed(1)},${(PAD.t + plotH).toFixed(1)} Z`;
  const gradId = `spark-${useId().replace(/:/g, '')}`;

  function handleMove(e: React.MouseEvent<SVGRectElement>) {
    const rect = svgRef.current!.getBoundingClientRect();
    const mx = ((e.clientX - rect.left) * width) / rect.width;
    const idx = Math.max(0, Math.min(values.length - 1, Math.round(((mx - PAD.l) / plotW) * (values.length - 1))));
    tooltip.show(
      e.clientX,
      e.clientY,
      <>
        <strong>{labels[idx]}</strong>
        <br />
        {unit}
        {values[idx]}
      </>,
    );
  }

  return (
    <svg ref={svgRef} viewBox={`0 0 ${width} ${height}`} width="100%" height={height}>
      <defs>
        <linearGradient id={gradId} x1="0" y1="0" x2="0" y2="1">
          <stop offset="0%" stopColor={color} stopOpacity={0.3} />
          <stop offset="100%" stopColor={color} stopOpacity={0} />
        </linearGradient>
      </defs>
      <path d={areaPath} fill={`url(#${gradId})`} />
      <path d={linePath} fill="none" stroke={color} strokeWidth={2} strokeLinecap="round" strokeLinejoin="round" />
      <circle cx={last[0]} cy={last[1]} r={3.5} fill={color} />
      <rect
        x={PAD.l}
        y={0}
        width={plotW}
        height={height}
        fill="transparent"
        onMouseMove={handleMove}
        onMouseLeave={() => tooltip.hide()}
      />
    </svg>
  );
}
