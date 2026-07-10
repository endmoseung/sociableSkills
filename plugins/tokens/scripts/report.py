#!/usr/bin/env python3
"""
tokenreport — Build a self-contained HTML report of Claude Code token usage.

Two data sources, joined by date:
  1. ccusage `daily --json`  -> cost / tokens per day, per model
  2. ~/.claude/projects/*.jsonl logs -> which repo/folder sessions ran in per day
     (metadata only: timestamp, cwd, sessionId, gitBranch — never message bodies)

Usage:
  python3 report.py <YYYYMM> <ccusage_json_path> <out_html_path>

  <YYYYMM>            e.g. 202606  (the month to report)
  <ccusage_json_path> path to a file containing the output of
                      `npx ccusage@latest daily --since <YYYYMM01> --json`
  <out_html_path>     where to write the HTML

Prints the resolved out path on success.
"""
import json, glob, os, sys, html
from collections import defaultdict


def load_ccusage(path):
    with open(path) as f:
        data = json.load(f)
    rows = data.get("daily", [])
    days = {}
    for r in rows:
        date = r.get("period") or r.get("date")
        if not date:
            continue
        models = {}
        for mb in r.get("modelBreakdowns", []):
            models[mb["modelName"]] = {
                "cost": mb.get("cost", 0),
                "total": (
                    mb.get("inputTokens", 0)
                    + mb.get("outputTokens", 0)
                    + mb.get("cacheCreationTokens", 0)
                    + mb.get("cacheReadTokens", 0)
                ),
            }
        days[date] = {
            "cost": r.get("totalCost", 0),
            "total": r.get("totalTokens", 0),
            "input": r.get("inputTokens", 0),
            "output": r.get("outputTokens", 0),
            "cacheCreate": r.get("cacheCreationTokens", 0),
            "cacheRead": r.get("cacheReadTokens", 0),
            "models": models,
        }
    return days


def load_projects(yyyymm):
    """date -> {proj: set(sessionId)} and date -> set(branch), from JSONL log metadata."""
    ym = f"{yyyymm[:4]}-{yyyymm[4:6]}"
    day_proj = defaultdict(lambda: defaultdict(set))
    day_branch = defaultdict(set)
    for f in glob.glob(os.path.expanduser("~/.claude/projects/*/*.jsonl")):
        try:
            with open(f) as fh:
                for line in fh:
                    try:
                        d = json.loads(line)
                    except Exception:
                        continue
                    ts = d.get("timestamp")
                    cwd = d.get("cwd")
                    sid = d.get("sessionId")
                    if not (ts and cwd and sid):
                        continue
                    if not ts.startswith(ym):
                        continue
                    date = ts[:10]
                    proj = os.path.basename(cwd.rstrip("/")) or cwd
                    day_proj[date][proj].add(sid)
                    br = d.get("gitBranch")
                    if br:
                        day_branch[date].add(br)
        except Exception:
            continue
    return day_proj, day_branch


def fmt_tokens(n):
    if n >= 1_000_000_000:
        return f"{n/1_000_000_000:.2f}B"
    if n >= 1_000_000:
        return f"{n/1_000_000:.1f}M"
    if n >= 1_000:
        return f"{n/1_000:.0f}K"
    return str(n)


def build_html(yyyymm, cc, day_proj, day_branch):
    dates = sorted(cc.keys())
    if not dates:
        dates = sorted(day_proj.keys())
    total_cost = sum(cc[d]["cost"] for d in dates if d in cc)
    total_tokens = sum(cc[d]["total"] for d in dates if d in cc)
    n_days = len([d for d in dates if d in cc and cc[d]["cost"] > 0])
    max_cost = max((cc[d]["cost"] for d in dates if d in cc), default=1) or 1

    # TOP 3 spend days
    top = sorted(
        [d for d in dates if d in cc], key=lambda d: -cc[d]["cost"]
    )[:3]

    ym_label = f"{yyyymm[:4]}-{yyyymm[4:6]}"

    bars = []
    for d in dates:
        if d not in cc:
            continue
        c = cc[d]["cost"]
        pct = (c / max_cost) * 100
        is_top = d in top
        proj_top = sorted(
            day_proj.get(d, {}).items(), key=lambda x: -len(x[1])
        )[:3]
        proj_str = ", ".join(f"{p} ({len(s)})" for p, s in proj_top) or "—"
        # model breakdown for the day
        mods = cc[d].get("models", {})
        mod_str = ", ".join(
            f"{m.split('claude-')[-1]} ${v['cost']:.0f}"
            for m, v in sorted(mods.items(), key=lambda x: -x[1]["cost"])
        )
        bars.append(
            f"""
        <div class="row {'top' if is_top else ''}">
          <div class="date">{d[5:]}{' 🔥' if is_top else ''}</div>
          <div class="barwrap"><div class="bar" style="width:{pct:.1f}%"></div></div>
          <div class="cost">${c:.1f}</div>
          <div class="tok">{fmt_tokens(cc[d]['total'])}</div>
          <div class="proj">{html.escape(proj_str)}</div>
          <div class="mod">{html.escape(mod_str)}</div>
        </div>"""
        )

    # Why-spiked cards for TOP days
    cards = []
    for d in top:
        if d not in cc:
            continue
        proj_top = sorted(
            day_proj.get(d, {}).items(), key=lambda x: -len(x[1])
        )[:5]
        branches = sorted(day_branch.get(d, []))[:6]
        proj_li = "".join(
            f"<li><b>{html.escape(p)}</b> — {len(s)} sessions</li>"
            for p, s in proj_top
        )
        mods = cc[d].get("models", {})
        total_m = sum(v["cost"] for v in mods.values()) or 1
        mod_li = "".join(
            f"<li>{html.escape(m.split('claude-')[-1])} — "
            f"${v['cost']:.1f} ({v['cost']/total_m*100:.0f}%)</li>"
            for m, v in sorted(mods.items(), key=lambda x: -x[1]["cost"])
        )
        br_str = (
            ", ".join(html.escape(b) for b in branches) if branches else "—"
        )
        cards.append(
            f"""
        <div class="card">
          <h3>{d} — ${cc[d]['cost']:.1f} <span class="muted">({fmt_tokens(cc[d]['total'])} tokens)</span></h3>
          <div class="card-cols">
            <div><h4>어디서 썼나</h4><ul>{proj_li}</ul></div>
            <div><h4>모델 비중</h4><ul>{mod_li}</ul></div>
          </div>
          <div class="branches"><b>브랜치:</b> {br_str}</div>
        </div>"""
        )

    return f"""<!doctype html>
<html lang="ko"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Claude Code Token Report — {ym_label}</title>
<style>
  :root {{ --bg:#0f1117; --card:#1a1d27; --line:#2a2e3a; --txt:#e6e8ee;
           --muted:#8b91a3; --accent:#d97757; --top:#e8a87c; }}
  * {{ box-sizing:border-box; }}
  body {{ margin:0; background:var(--bg); color:var(--txt);
          font:14px/1.5 -apple-system,BlinkMacSystemFont,"Segoe UI",sans-serif; padding:32px; }}
  .wrap {{ max-width:1000px; margin:0 auto; }}
  h1 {{ font-size:24px; margin:0 0 4px; }}
  .sub {{ color:var(--muted); margin-bottom:24px; }}
  .stats {{ display:flex; gap:16px; margin-bottom:28px; flex-wrap:wrap; }}
  .stat {{ background:var(--card); border:1px solid var(--line); border-radius:12px;
           padding:16px 20px; flex:1; min-width:140px; }}
  .stat .v {{ font-size:26px; font-weight:700; }}
  .stat .k {{ color:var(--muted); font-size:12px; margin-top:4px; }}
  .chart {{ background:var(--card); border:1px solid var(--line); border-radius:12px;
            padding:8px 16px; margin-bottom:28px; overflow-x:auto; }}
  .row {{ display:grid; grid-template-columns:54px 1fr 64px 56px 2fr 1.4fr;
          gap:10px; align-items:center; padding:7px 0; border-bottom:1px solid var(--line);
          font-size:12px; }}
  .row:last-child {{ border-bottom:none; }}
  .row.top {{ background:rgba(232,168,124,.07); }}
  .date {{ font-variant-numeric:tabular-nums; color:var(--muted); }}
  .row.top .date {{ color:var(--top); font-weight:600; }}
  .barwrap {{ background:#23262f; border-radius:5px; height:14px; overflow:hidden; }}
  .bar {{ height:100%; background:var(--accent); border-radius:5px; }}
  .row.top .bar {{ background:var(--top); }}
  .cost {{ text-align:right; font-weight:600; font-variant-numeric:tabular-nums; }}
  .tok {{ text-align:right; color:var(--muted); font-variant-numeric:tabular-nums; }}
  .proj,.mod {{ color:var(--muted); white-space:nowrap; overflow:hidden; text-overflow:ellipsis; }}
  .head {{ font-weight:700; color:var(--txt) !important; border-bottom:2px solid var(--line); }}
  .head .proj,.head .mod,.head .date {{ color:var(--txt); }}
  h2 {{ font-size:18px; margin:0 0 12px; }}
  .card {{ background:var(--card); border:1px solid var(--line); border-radius:12px;
           padding:18px 22px; margin-bottom:16px; }}
  .card h3 {{ margin:0 0 14px; font-size:16px; }}
  .muted {{ color:var(--muted); font-weight:400; font-size:13px; }}
  .card-cols {{ display:flex; gap:32px; flex-wrap:wrap; }}
  .card-cols > div {{ flex:1; min-width:220px; }}
  .card h4 {{ margin:0 0 6px; font-size:12px; color:var(--muted); text-transform:uppercase;
              letter-spacing:.04em; }}
  .card ul {{ margin:0; padding-left:18px; }}
  .card li {{ margin:2px 0; }}
  .branches {{ margin-top:12px; padding-top:12px; border-top:1px solid var(--line);
               color:var(--muted); font-size:12px; }}
  .foot {{ color:var(--muted); font-size:11px; margin-top:24px; text-align:center; }}
</style></head>
<body><div class="wrap">
  <h1>Claude Code Token Report</h1>
  <div class="sub">{ym_label} · 일별 사용량 + 많이 쓴 날 분석</div>

  <div class="stats">
    <div class="stat"><div class="v">${total_cost:,.0f}</div><div class="k">총 비용 (USD)</div></div>
    <div class="stat"><div class="v">{fmt_tokens(total_tokens)}</div><div class="k">총 토큰</div></div>
    <div class="stat"><div class="v">{n_days}</div><div class="k">사용한 날</div></div>
    <div class="stat"><div class="v">${total_cost/n_days if n_days else 0:,.0f}</div><div class="k">하루 평균</div></div>
  </div>

  <h2>일별 사용량</h2>
  <div class="chart">
    <div class="row head">
      <div class="date">날짜</div><div>비용 그래프</div><div class="cost">비용</div>
      <div class="tok">토큰</div><div class="proj">주요 프로젝트 (세션수)</div><div class="mod">모델</div>
    </div>
    {''.join(bars)}
  </div>

  <h2>🔥 많이 쓴 날 — 왜?</h2>
  {''.join(cards)}

  <div class="foot">ccusage daily + ~/.claude/projects 로그 메타데이터(타임스탬프·cwd·세션ID) 기반.
  대화 내용은 읽지 않음 — "어디서 썼는지"는 정확, "무슨 작업인지"는 프로젝트명 기반 추정.</div>
</div></body></html>"""


def main():
    if len(sys.argv) != 4:
        print(__doc__)
        sys.exit(1)
    yyyymm, cc_path, out_path = sys.argv[1], sys.argv[2], sys.argv[3]
    cc = load_ccusage(cc_path)
    day_proj, day_branch = load_projects(yyyymm)
    html_out = build_html(yyyymm, cc, day_proj, day_branch)
    with open(out_path, "w") as f:
        f.write(html_out)
    print(out_path)


if __name__ == "__main__":
    main()
