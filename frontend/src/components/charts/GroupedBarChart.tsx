import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { useChartTooltip } from '../../lib/chartTooltip';

type Props = {
  labels: string[];
  seriesNames: string[];
  series: number[][];
  colors: string[];
  width?: number;
  height?: number;
};

const PAD = { t: 10, r: 10, b: 24, l: 30 };

export function GroupedBarChart({ labels, seriesNames, series, colors, width = 400, height = 190 }: Props) {
  const { t } = useTranslation();
  const tooltip = useChartTooltip();
  const [tableView, setTableView] = useState(false);
  const plotW = width - PAD.l - PAD.r;
  const plotH = height - PAD.t - PAD.b;
  const max = Math.max(...series.flat()) * 1.15;
  const groupW = plotW / labels.length;
  const barGap = 2;
  const barW = (groupW - 10 - barGap * (series.length - 1)) / series.length;

  return (
    <div>
      <div className="mb-2 flex flex-wrap items-center justify-between gap-2">
        <div className="flex flex-wrap gap-3.5">
          {seriesNames.map((name, i) => (
            <span key={name} className="flex items-center gap-1.5 text-[11.5px] text-chart-text-2">
              <span className="size-2.5 rounded-[3px]" style={{ background: colors[i] }} />
              {name}
            </span>
          ))}
        </div>
        <button type="button" onClick={() => setTableView((v) => !v)} className="text-[11.8px] font-bold text-accent">
          {tableView ? t('charts.chartView') : t('charts.tableView')}
        </button>
      </div>

      {tableView ? (
        <div className="overflow-x-auto">
          <table className="w-full border-collapse text-[12px]">
            <thead>
              <tr>
                <th className="py-1.5 pr-2 text-left text-[11px] font-semibold text-chart-muted">{t('charts.month')}</th>
                {seriesNames.map((name) => (
                  <th key={name} className="border-b border-chart-grid py-1.5 pl-2 text-right text-[11px] font-semibold text-chart-muted">
                    {name}
                  </th>
                ))}
              </tr>
            </thead>
            <tbody>
              {labels.map((label, gi) => (
                <tr key={label}>
                  <td className="py-1.5 pr-2 text-left">{label}</td>
                  {series.map((s, si) => (
                    <td key={si} className="border-b border-chart-grid py-1.5 pl-2 text-right tabular-nums">
                      {s[gi].toLocaleString('en-IN')}
                    </td>
                  ))}
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      ) : (
        <svg viewBox={`0 0 ${width} ${height}`} width="100%" height={height}>
          {[0, 1, 2, 3].map((s) => (
            <line
              key={s}
              x1={PAD.l}
              y1={PAD.t + (plotH / 3) * s}
              x2={width - PAD.r}
              y2={PAD.t + (plotH / 3) * s}
              stroke="var(--color-chart-grid)"
              strokeWidth={1}
            />
          ))}
          {labels.map((label, gi) => {
            const gx = PAD.l + gi * groupW + 5;
            return (
              <g key={label}>
                {series.map((s, si) => {
                  const v = s[gi];
                  const h = (v / max) * plotH;
                  const bx = gx + si * (barW + barGap);
                  const by = PAD.t + plotH - h;
                  const showTooltip = (e: React.MouseEvent) =>
                    tooltip.show(
                      e.clientX,
                      e.clientY,
                      <>
                        <strong>
                          {label} · {seriesNames[si]}
                        </strong>
                        <br />
                        {v.toLocaleString('en-IN')}
                      </>,
                    );
                  return (
                    <rect
                      key={si}
                      x={bx}
                      y={by}
                      width={barW}
                      height={h}
                      rx={3}
                      fill={colors[si]}
                      onMouseEnter={showTooltip}
                      onMouseMove={showTooltip}
                      onMouseLeave={() => tooltip.hide()}
                    />
                  );
                })}
                <text x={gx + groupW / 2 - 5} y={height - 6} fontSize={9.3} fill="var(--color-chart-text-2)" textAnchor="middle">
                  {label}
                </text>
              </g>
            );
          })}
        </svg>
      )}
    </div>
  );
}
