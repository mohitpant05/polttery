import { useTranslation } from 'react-i18next';
import { useChartTooltip } from '../../lib/chartTooltip';
import { Truncate } from '../Truncate';

type Props = {
  labels: string[];
  values: number[];
  ramp: string[];
  unit?: string;
  width?: number;
  height?: number;
};

const PAD = { t: 10, r: 40, b: 10, l: 112 };

export function RankBar({ labels, values, ramp, unit = '%', width = 320, height = 190 }: Props) {
  const { t } = useTranslation();
  const tooltip = useChartTooltip();
  const plotW = width - PAD.l - PAD.r;
  const plotH = height - PAD.t - PAD.b;
  const rowH = plotH / labels.length;
  const max = Math.max(...values) * 1.05;
  const sorted = values.map((v, i) => ({ v, i })).sort((a, b) => b.v - a.v);

  return (
    <svg viewBox={`0 0 ${width} ${height}`} width="100%" height={height}>
      {sorted.map((d, rank) => {
        const y = PAD.t + rank * rowH + rowH * 0.22;
        const h = rowH * 0.56;
        const w = (d.v / max) * plotW;
        const color = ramp[Math.min(ramp.length - 1, Math.floor((1 - rank / labels.length) * (ramp.length - 1)))];
        const showTooltip = (e: React.MouseEvent) =>
          tooltip.show(
            e.clientX,
            e.clientY,
            <>
              <strong>{labels[d.i]}</strong>
              <br />
              {t('charts.rankBar.tooltip', { value: d.v.toFixed(1), unit })}
            </>,
          );
        return (
          <g key={labels[d.i]}>
            <foreignObject x={0} y={y - 2} width={PAD.l - 10} height={h + 4}>
              <div className="flex h-full items-center justify-end text-right text-[11px] text-chart-text-2">
                <Truncate text={labels[d.i]} />
              </div>
            </foreignObject>
            <rect
              x={PAD.l}
              y={y}
              width={w}
              height={h}
              rx={5}
              fill={color}
              onMouseEnter={showTooltip}
              onMouseMove={showTooltip}
              onMouseLeave={() => tooltip.hide()}
            />
            <text x={PAD.l + w + 8} y={y + h / 2 + 3.5} fontSize={11} fontWeight={700} fill="var(--color-chart-text)">
              {d.v.toFixed(1)}
              {unit}
            </text>
          </g>
        );
      })}
    </svg>
  );
}
