"""Synthetic, loopback-only Citri agent benchmark. Never executes model output."""
import argparse
import http.client
import json
import statistics
import time

CLOCK = time.perf_counter
PATH = 'src/Cache.cs'
SOURCE = '''class Cache {
  static ConcurrentDictionary<string,Task<string>> cache = new();
  Task<string> Get(string key, CancellationToken ct) =>
    cache.GetOrAdd(key, k => FetchAsync(k, ct));
}'''
TASKS = {
    'review': 'Review the cancellation and concurrency risks. Give a concrete race and explain the consequences.',
    'patch': 'Implement the fix in C#. Include code for retry after failure and caller cancellation.',
    'tests': 'Write deterministic xUnit regression tests for the concurrency and cancellation bugs. No sleeps.',
    'debug': 'A customer reports intermittent cancellations long after a timeout. Explain how to diagnose this from traces, and how to verify the fix.'
}
TOOL = dict(type='function', function=dict(name='read_file', description='Read one file.',
    parameters=dict(type='object', properties={'path': {'type': 'string'}}, required=['path'])))


def rates(n, start, first, last, end):
    decode = (n - 1) / (last - first) if n > 1 and last > first else 0
    return decode, n / (end - start), first - start


def tool_ok(calls):
    if len(calls) != 1:
        return False
    try:
        f = calls[0]['function']
        return f['name'] == 'read_file' and json.loads(f['arguments']) == {'path': PATH}
    except (ValueError, KeyError, TypeError):
        return False


def request(port, body, stream):
    conn = http.client.HTTPConnection('127.0.0.1', port, timeout=120)
    try:
        start = CLOCK()
        conn.request('POST', '/v1/chat/completions', json.dumps(body), {'Content-Type': 'application/json'})
        res = conn.getresponse()
        if res.status != 200:
            raise RuntimeError((res.status, res.read(500)))
        if not stream:
            return json.load(res)
        first = last = stats = None
        for line in res:
            if not line.startswith(b'data: '):
                continue
            if line.strip() == b'data: [DONE]':
                break
            event = json.loads(line[6:])
            delta = (event.get('choices') or [{}])[0].get('delta', {})
            if any(delta.get(k) for k in ('reasoning_content', 'content', 'tool_calls')):
                last = CLOCK()
                first = first or last
            stats = event.get('timings') or stats
        else:
            raise RuntimeError('incomplete stream')
        end = CLOCK()
        if not stats or first is None:
            raise RuntimeError('missing timings or generated output')
        n = stats['predicted_n']
        decode, overall, ttft = rates(n, start, first, last, end)
        return dict(tokens=n, seconds=end-start, first=ttft, stream_tps=decode, total_tps=overall,
                    engine_tps=stats['predicted_per_second'], cached=stats['cache_n'], prompt=stats['prompt_n'],
                    proposed=stats.get('draft_n', 0), accepted=stats.get('draft_n_accepted', 0))
    finally:
        conn.close()


def run(port, seeds, lines):
    # Check tool selection separately. Replay the same fixture regardless of selection.
    system = dict(role='system', content='You are a coding agent. Use read_file for requested files. Never assume a file is missing. Wait for the result. After receiving it, answer directly.')
    user = dict(role='user', content='Read src/Cache.cs with read_file now. No explanation.')
    common = dict(model='qwen4', temperature=1, top_k=20, top_p=0.95, tools=[TOOL], cache_prompt=True)
    checks = []
    for seed in seeds:
        answer = request(port, dict(common, messages=[system, user], reasoning_effort='none', max_tokens=128, seed=seed), False)
        checks.append(tool_ok(answer['choices'][0]['message'].get('tool_calls') or []))
    notes = ''.join(f'Project{i}: service ready; health check passed.\n' for i in range(lines))
    call = dict(id='call_cache', type='function', function=dict(name='read_file', arguments=json.dumps({'path': PATH})))
    prefix = [system, dict(role='user', content='Build log for context:\n'+notes+'\n'+user['content']),
              dict(role='assistant', content='', tool_calls=[call]), dict(role='tool', tool_call_id=call['id'], content=SOURCE)]
    rows = []
    for seed in seeds:
        for task, text in TASKS.items():
            body = dict(common, messages=prefix+[dict(role='user', content=text)], seed=seed,
                        reasoning_effort='high', max_tokens=512, stream=True, stream_options={'include_usage': True})
            rows.append(dict(task=task, seed=seed, **request(port, body, True)))
    warm = [r for r in rows if r['cached'] > 0.9 * (r['cached'] + r['prompt'])]
    return dict(tool_success=sum(checks), tool_trials=len(checks), warm_count=len(warm),
                warm_tps=sum(r['tokens'] for r in warm)/sum(r['seconds'] for r in warm) if warm else None,
                median_stream=statistics.median(r['stream_tps'] for r in rows), rows=rows)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--port', type=int, default=7072)
    parser.add_argument('--lines', type=int, default=3000)
    parser.add_argument('--seeds', type=int, nargs='+', default=[42, 314, 610])
    args = parser.parse_args()
    print(json.dumps(run(args.port, args.seeds, args.lines), indent=2))
