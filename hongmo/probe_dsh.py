import urllib.request, json

def rpc(port, method, payload=None):
    if payload is None:
        payload = {}
    req = urllib.request.Request(
        'http://127.0.0.1:{}/api/{}'.format(port, method),
        data=json.dumps({'type': 'client-request', 'rpcId': 'probe-1', 'method': method, 'payload': payload}).encode(),
        headers={'content-type': 'application/json'})
    try:
        with urllib.request.urlopen(req, timeout=10) as r:
            return json.loads(r.read().decode())
    except Exception as e:
        return {'probe_error': str(e)}

def mask(val):
    if not isinstance(val, str):
        return val
    if len(val) <= 8:
        return '*' * len(val)
    return val[:4] + '...' + val[-4:]

for port in (3080, 19387):
    d = rpc(port, 'settings.describe')
    if 'probe_error' in d:
        print('PORT {}: ERROR {}'.format(port, d['probe_error']))
        continue
    res = d.get('result', {})
    print('PORT {}: result.ok={}'.format(port, res.get('ok')))
    value = res.get('value', {})
    namespaces = value.get('namespaces', [])
    print('  namespaces:', [n.get('ns') for n in namespaces])
    for n in namespaces:
        if n.get('ns') == 'llm-pi-ai':
            print('  llm-pi-ai revision:', n.get('revision'))
            val = n.get('value', {})
            provs = val.get('providers', {})
            print('  providers:', list(provs.keys()))
            for pid, route in provs.items():
                models = route.get('models') or []
                print('  [{}] keys={} models_count={}'.format(pid, list(route.keys()), len(models)))
                print('      baseUrl={} apiKeyIn={} apiKeyFromEnv={}'.format(
                    route.get('baseUrl'),
                    'apiKey' in route,
                    route.get('apiKeyFromEnv')))
                for m in models[:3]:
                    red = {}
                    for k, v in m.items():
                        red[k] = mask(v) if k in ('apiKey', 'api_key') else v
                    print('      model_sample:', json.dumps(red, ensure_ascii=False))
            # user overrides shape
            user = n.get('user', {}) or {}
            print('  user.providers:', list(user.get('providers', {}).keys()) if user else None)