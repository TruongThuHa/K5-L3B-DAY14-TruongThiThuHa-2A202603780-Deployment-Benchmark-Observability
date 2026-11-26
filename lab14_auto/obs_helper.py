"""Trợ giúp CP8: đọc Prometheus / Jaeger qua HTTP API (chỉ dùng thư viện chuẩn)."""
import json
import sys
import time
import urllib.parse
import urllib.request

PROM = "http://localhost:9090"
JAEGER = "http://localhost:16686"


def get(url):
    with urllib.request.urlopen(url, timeout=10) as r:
        return json.loads(r.read().decode())


def alerts():
    """{tên alert: trạng thái} cho các alert đang pending/firing."""
    try:
        data = get(PROM + "/api/v1/alerts")["data"]["alerts"]
    except Exception:
        return {}
    out = {}
    for a in data:
        name, state = a["labels"]["alertname"], a["state"]
        if out.get(name) != "firing":
            out[name] = state
    return out


def wait_alerts(names, timeout, started):
    """Chờ tới khi MỌI alert trong names cùng firing. In thời gian từ `started`."""
    names = names.split(",")
    first_firing = {}
    while time.time() - started < timeout:
        now = alerts()
        for n in names:
            if now.get(n) == "firing" and n not in first_firing:
                first_firing[n] = round(time.time() - started)
                print(f"  🔥 {n} FIRING sau {first_firing[n]} giây", flush=True)
        if all(now.get(n) == "firing" for n in names):
            print(json.dumps({"firing": names, "seconds_from_change": first_firing}, ensure_ascii=False))
            return 0
        print(f"  … {round(time.time() - started)}s: {now or 'chưa có alert'}", flush=True)
        time.sleep(10)
    print(json.dumps({"timeout_s": timeout, "first_firing": first_firing, "last": alerts()}, ensure_ascii=False))
    return 1


def watch_none(seconds):
    """Thí nghiệm E: theo dõi `seconds` giây, ghi lại có alert nào firing không."""
    seen = {}
    end = time.time() + seconds
    while time.time() < end:
        for n, s in alerts().items():
            seen[n] = s if seen.get(n) != "firing" else "firing"
        time.sleep(10)
    print(json.dumps({"watched_s": seconds, "alerts_seen": seen}, ensure_ascii=False))


def q(expr):
    url = PROM + "/api/v1/query?" + urllib.parse.urlencode({"query": expr})
    return get(url)["data"]["result"]


def golden():
    """Số liệu cho Exercise 7.4 (đọc từ Prometheus, giống panel Grafana)."""
    exprs = {
        "p95_ms": 'histogram_quantile(0.95, sum by (le) (rate(http_request_duration_seconds_bucket{job="agent",route="/ask"}[1m]))) * 1000',
        "p99_ms": 'histogram_quantile(0.99, sum by (le) (rate(http_request_duration_seconds_bucket{job="agent",route="/ask"}[1m]))) * 1000',
        "avg_ms": 'sum(rate(http_request_duration_seconds_sum{job="agent",route="/ask"}[1m])) / sum(rate(http_request_duration_seconds_count{job="agent",route="/ask"}[1m])) * 1000',
        "rps_total": 'sum(rate(http_requests_total{job="agent",route="/ask"}[1m]))',
        "error_rate": 'sum(rate(http_requests_total{job="agent",route="/ask",status=~"5.."}[1m])) / sum(rate(http_requests_total{job="agent",route="/ask"}[1m]))',
        "rps_by_instance": 'sum by (instance) (rate(http_requests_total{job="agent",route="/ask"}[1m]))',
        "tokens_per_s_by_type": 'sum by (type) (rate(llm_tokens_total[1m]))',
        "cost_usd_per_hour": 'sum(rate(llm_cost_usd_total[5m])) * 3600',
    }
    out = {}
    for k, e in exprs.items():
        res = q(e)
        if len(res) == 1 and not res[0]["metric"]:
            out[k] = round(float(res[0]["value"][1]), 4)
        else:
            out[k] = {",".join(f"{a}={b}" for a, b in r["metric"].items()): round(float(r["value"][1]), 4) for r in res}
    print(json.dumps(out, ensure_ascii=False, indent=2))


def traces():
    """Trace chậm nhất và 1 trace lỗi của service observable-agent."""
    base = JAEGER + "/api/traces?service=observable-agent&lookback=1h&limit=1500"
    def summarize(t):
        spans = sorted(t["spans"], key=lambda s: s["startTime"])
        root = min(spans, key=lambda s: s["startTime"])
        total = root["duration"] / 1000
        rows = [{"span": s["operationName"], "ms": round(s["duration"] / 1000, 1),
                 "pct": round(s["duration"] / root["duration"] * 100, 1)} for s in spans]
        child = [r for r in rows if r["span"] != root["operationName"] and r["span"] != "agent.run"]
        slowest = max(child or rows, key=lambda r: r["ms"])
        return {"trace_id": t["traceID"], "total_ms": round(total, 1), "slowest_span": slowest, "spans": rows}
    all_t = get(base)["data"]
    slow = max(all_t, key=lambda t: max(s["duration"] for s in t["spans"]))
    err = get(base + "&tags=" + urllib.parse.quote('{"error":"true"}'))["data"]
    print(json.dumps({"slow": summarize(slow), "error": summarize(err[0]) if err else None}, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    cmd = sys.argv[1]
    if cmd == "wait":
        sys.exit(wait_alerts(sys.argv[2], int(sys.argv[3]), float(sys.argv[4])))
    elif cmd == "none":
        watch_none(int(sys.argv[2]))
    elif cmd == "golden":
        golden()
    elif cmd == "traces":
        traces()
    elif cmd == "alerts":
        print(json.dumps(alerts(), ensure_ascii=False))
