#!/usr/bin/env python3
"""Offline structural and reference consistency checks; not a CLIPS interpreter."""
import csv
import re
from collections import Counter, defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parent
CORE = ['headers.clp','MAIN-rules.clp','PERCEPT-MANAGER.clp','DRIVER-AGENT.clp','initials.clp','maneuverValidityASK.clp']
SCENARIOS = {'s1':35, 's2':35, 's3':35, 'tests/extended':18}


def parse(text):
    """Parse the S-expression subset used by this project, preserving strings."""
    tokens = re.findall(r'"(?:\\.|[^"\\])*"|;[^\n]*|[()]|[^\s();]+', text)
    stack = [[]]
    for tok in tokens:
        if tok.startswith(';'):
            continue
        if tok == '(':
            x=[]
            stack[-1].append(x)
            stack.append(x)
        elif tok == ')':
            if len(stack)==1:
                raise AssertionError('Unmatched closing parenthesis')
            stack.pop()
        else:
            stack[-1].append(tok)
    assert len(stack)==1, 'Unclosed parenthesis'
    return stack[0]


def has_head(expr, head):
    return isinstance(expr, list) and (bool(expr) and expr[0]==head or any(has_head(x,head) for x in expr if isinstance(x,list)))


def offline_policy(facts):
    """Independent policy check for fixture consistency, not a CLIPS result."""
    if any(len(v)!=1 for v in facts.values()):
        return 'STOP','invalid-or-incomplete'
    get=lambda o,k: next(iter(facts.get((o,k),set())),None)
    required={('ev1','isa'):'event',('road1','isa'):'road',('road1','partof'):'ev1',('lane1','isa'):'lane',('lane1','partof'):'road1',('car1','isa'):'car',('car1','partof'):'lane1',('crosswalk1','isa'):'crosswalk',('crosswalk1','partof'):'road1'}
    if any(get(*k)!=v for k,v in required.items()):
        return 'STOP','invalid-or-incomplete'
    try:
        d=float(get('crosswalk1','distance_to_car1'));v=float(get('car1','speed'))
    except (ValueError,TypeError):
        return 'STOP','invalid-or-incomplete'
    p=get('crosswalk1','pedestrian_state'); signalized=get('crosswalk1','signalized')
    if not (0<=d<=100 and 0<=v<=70) or p not in {'clear','approaching','on_crosswalk','unknown'}:
        return 'STOP','invalid-or-incomplete'
    if signalized=='no': c='none'
    elif signalized=='yes' and get('traffic_light1','isa')=='traffic_light' and get('traffic_light1','partof')=='crosswalk1':
        c=get('traffic_light1','color')
    else: c=None
    if c not in {'none','red','yellow','green','unknown'}:
        return 'STOP','invalid-or-incomplete'
    for (obj,k), values in facts.items():
        if k=='isa' and 'pedestrian' in values and get(obj,'associated_crosswalk')=='crosswalk1':
            pos=get(obj,'position')
            if p=='clear' and pos in {'on_crosswalk','approaching'} or p=='approaching' and pos=='on_crosswalk':
                return 'STOP','invalid-or-incomplete'
    # Priority order explicitly defined by the project policy.
    if p=='on_crosswalk':return 'STOP','pedestrian-crossing'
    if c=='red':return 'STOP','red-light'
    if p=='unknown' or c=='unknown':return 'STOP','unknown-observation'
    threshold=max(35.0, v/3.6 + (v/3.6)**2/6+2)
    if p=='approaching':return ('STOP','approaching-near') if d<=threshold else ('SLOW','approaching-far')
    if c=='yellow':return ('STOP','yellow-near') if d<=threshold else ('SLOW','yellow-far')
    return 'CONTINUE','clear-crosswalk'


def main():
    constructs=[]
    for file in CORE:
        constructs.extend(parse((ROOT/file).read_text()))
    rules=[x for x in constructs if x and x[0]=='defrule']
    assert len({r[1] for r in rules})==len(rules), 'Duplicate rule name'
    for rule in rules:
        assert rule.count('=>')==1, rule[1]
        rhs=rule[rule.index('=>')+1:]
        assert not any(has_head(x,'if') for x in rhs), f'IF in RHS: {rule[1]}'
    for file in ['load_project','go','go_s1','go_s2','go_s3','go_extended','demo']:
        parse((ROOT/file).read_text())
    with (ROOT/'expected.csv').open(newline='') as f:
        rows=list(csv.DictReader(f));refs={(r['scenario'],int(r['frame'])):r for r in rows}
    assert len(rows)==len(refs)==sum(SCENARIOS.values())
    counts=Counter()
    for s,n in SCENARIOS.items():
        assert {p.name for p in (ROOT/s).glob('*.clp')}=={f't{i}.clp' for i in range(1,n+1)},s
        for i in range(1,n+1):
            frame=parse((ROOT/s/f't{i}.clp').read_text())
            facts=defaultdict(set)
            for fact in frame:
                assert fact[0]=='ag_percept' and len(fact)==4,(s,i,fact)
                slots={x[0]:x[1] for x in fact[1:]}
                assert set(slots)=={'percept_pobj','percept_pname','percept_pval'},(s,i,fact)
                facts[(slots['percept_pobj'],slots['percept_pname'])].add(slots['percept_pval'])
            got=offline_policy(facts)
            ref=refs[(s,i)]
            assert got==(ref['decision'],ref['reason']),(s,i,got,ref)
            assert ref['validity']==('allowed' if got[0]=='CONTINUE' else 'prohibited')
            counts[(s,got[0])]+=1
    print(f'Structural checks: {len(rules)} CLIPS rules, no IF in RHS; S-expressions balanced.')
    print('Fixture/reference consistency: 123/123 (105 main + 18 extension).')
    for s in SCENARIOS:
        print(s, {a:counts[(s,a)] for a in ('CONTINUE','SLOW','STOP')})
    print('CLIPS engine execution NOT performed by this checker.')

if __name__=='__main__': main()
