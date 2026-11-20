"""Palette research for Pantry Plan: WCAG contrast, colour-vision simulation (Machado 2009),
and identical Plan / Shop / Cook mock screens rendered per palette. Research only; app untouched."""
import json, math, os, subprocess, sys

OUT = os.path.dirname(os.path.abspath(__file__)) + "/palette-study"
os.makedirs(OUT, exist_ok=True)

# ---------- colour maths ----------
def rgb(h): h = h.lstrip('#'); return [int(h[i:i+2], 16) for i in (0, 2, 4)]
def hexs(c): return '%02X%02X%02X' % tuple(max(0, min(255, round(v))) for v in c)
def s2l(v): v /= 255; return v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4
def l2s(v): v = max(0.0, min(1.0, v)); return 255 * (12.92 * v if v <= 0.0031308 else 1.055 * v ** (1 / 2.4) - 0.055)
def lum(h): r, g, b = (s2l(v) for v in rgb(h)); return 0.2126 * r + 0.7152 * g + 0.0722 * b
def cr(a, b, glare=0.0):
    la, lb = lum(a) + glare, lum(b) + glare
    hi, lo = max(la, lb), min(la, lb)
    return (hi + 0.05) / (lo + 0.05)
def blend(fg, alpha, bg):
    f, b = rgb(fg), rgb(bg)
    return hexs([f[i] * alpha + b[i] * (1 - alpha) for i in range(3)])

# Machado, Oliveira & Fernandes 2009, severity 1.0 (dichromat-equivalent), applied in linear RGB.
CVD = {
    'protan': [[0.152286, 1.052583, -0.204868], [0.114503, 0.786281, 0.099216], [-0.003882, -0.048116, 1.051998]],
    'deutan': [[0.367322, 0.860646, -0.227968], [0.280085, 0.672501, 0.047413], [-0.011820, 0.042940, 0.968881]],
    'tritan': [[1.255528, -0.076749, -0.178779], [-0.078411, 0.930809, 0.147602], [0.004733, 0.691367, 0.303900]],
}
def sim(h, kind):
    if kind == 'normal': return h
    l = [s2l(v) for v in rgb(h)]
    m = CVD[kind]
    return hexs([l2s(sum(m[r][c] * l[c] for c in range(3))) for r in range(3)])
def lab(h):
    r, g, b = (s2l(v) for v in rgb(h))
    x = (0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.95047
    y = 0.2126 * r + 0.7152 * g + 0.0722 * b
    z = (0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.08883
    f = lambda t: t ** (1 / 3) if t > 0.008856 else 7.787 * t + 16 / 116
    return 116 * f(y) - 16, 500 * (f(x) - f(y)), 200 * (f(y) - f(z))
def dE(a, b): return math.dist(lab(a), lab(b))  # CIE76

# ---------- palettes ----------
def derive(t):
    t.setdefault('featInk2', blend(t['featInk'], 0.8, t['featBg']))
    t.setdefault('track', blend(t['featInk'], 0.25, t['featBg']))
    t.setdefault('stepBack', blend(t['stepInk'], 0.12, t['stepBg']))
    t.setdefault('stepDot', blend(t['stepInk2'], 0.35, t['stepBg']))
    t.setdefault('shopTrack', t['hairline'])
    t.setdefault('shopMeter', t['act'])
    t.setdefault('check', t['act'])
    t.setdefault('onCheck', '#FFFFFF')
    t['ingTones'] = [blend(x, 0.55, t['canvas']) for x in t['tones']]
    return t

def variant(base, **over):
    t = {k: v for k, v in base.items() if k not in ('featInk2', 'track', 'stepBack', 'stepDot', 'ingTones', 'shopTrack', 'shopMeter', 'check')}
    t.update(over)
    return derive(t)

P = {}

# Current: Paper and Persimmon (from Theme.swift and KitchenStyle.swift, v3)
cl = derive(dict(canvas='FBF7F0', surface='F1EADF', hairline='DDD3C4', edge='8A7F70', ink='1C1712', ink2='5F5549',
    act='B13B0E', actFill='B13B0E', onAct='FFFFFF', danger='B3261E', caution='8A5100',
    featBg='1C1712', featInk='FBF7F0', meter='F2C35F',
    stepBg='1A1512', stepInk='FFF3E3', stepInk2='D9C9B4', stepAcc='FF9B66', onStepAcc='1A1512',
    tones=['F6D27A', 'F2B097', 'D9C2E6', 'BFD8F0', 'F4C2CF']))
cd = derive(dict(canvas='14110F', surface='231F1B', hairline='3D3630', edge='8F8578', ink='F7F0E6', ink2='C2B8AA',
    act='FF9B66', actFill='B8461A', onAct='FFFFFF', danger='FF8F85', caution='F2C35F',
    featBg='F7F0E6', featInk='14110F', meter='8A5100',
    stepBg='0B0908', stepInk='FFF3E3', stepInk2='D9C9B4', stepAcc='FF9B66', onStepAcc='0B0908',
    tones=['4A3A12', '4D2A1D', '37284A', '1F3349', '4A2330']))
P['current'] = dict(name='Current · Paper and Persimmon', light=cl, dark=cd,
    icl=variant(cl, ink='000000', ink2='3D352C', act='8F2E08', actFill='8F2E08', hairline='8A7F70', edge='5F5549'),
    icd=variant(cd, ink='FFFFFF', ink2='E6DED2', act='FFB48A', actFill='8F3510', hairline='9A9083', edge='C2B8AA'))

# A: Market Blue: cobalt for every tappable thing, warm food tones, light cost card, navy cook panel
al = derive(dict(canvas='FFFFFF', surface='F2F2EF', hairline='DCDBD6', edge='76767A', ink='15171C', ink2='4E525B',
    act='1E54C8', actFill='1E54C8', onAct='FFFFFF', danger='B42318', caution='7A4A00',
    featBg='EAF0FB', featInk='15171C', featInk2='3D4A63', meter='9A5B00', track='C3D0E8',
    stepBg='12223F', stepInk='FFFFFF', stepInk2='C9D5EA', stepAcc='9DBEFF', onStepAcc='0B1730',
    tones=['FBE19C', 'F8C6B2', 'EAD2EC', 'F3D8BC', 'F2C9D2']))
ad = derive(dict(canvas='0F1012', surface='1C1D21', hairline='34363C', edge='878A92', ink='F2F3F5', ink2='B6BAC3',
    act='9DBEFF', actFill='2B63D9', onAct='FFFFFF', danger='FF8A80', caution='F2C35F',
    featBg='172338', featInk='F2F3F5', featInk2='B9C6DD', meter='F2C35F', track='33415C',
    stepBg='0B1730', stepInk='FFFFFF', stepInk2='C9D5EA', stepAcc='9DBEFF', onStepAcc='0B1730',
    tones=['5A4614', '5C3020', '4B3155', '54391F', '572838']))
P['blue'] = dict(name='A · Market Blue', light=al, dark=ad,
    icl=variant(al, ink='000000', ink2='33373F', act='123E9C', actFill='123E9C', hairline='8A8A86', edge='55555A'),
    icd=variant(ad, ink='FFFFFF', ink2='DDE1E8', act='BDD3FF', actFill='1E4FB8', hairline='8F9199', edge='C0C3CA'))

# B: Ink and Saffron: black-ink actions (white in light mode), saffron highlight, light cook card
bl = derive(dict(canvas='FFFDF8', surface='F4F1EA', hairline='DEDAD0', edge='75706A', ink='1B1A17', ink2='55514A',
    act='1B1A17', actFill='1B1A17', onAct='FFFFFF', danger='C0261A', caution='7A4A00',
    featBg='FFE596', featInk='1B1A17', featInk2='4A3F22', meter='1B1A17', track='E8CB72',
    stepBg='FFF3CC', stepInk='1B1A17', stepInk2='5A4A1E', stepAcc='1B1A17', onStepAcc='FFFFFF',
    stepBack='F2E3B4', stepDot='E3CF95', shopMeter='1B1A17', shopTrack='E4E0D7', check='1B1A17',
    tones=['F9D77E', 'F6BFA8', 'DCCDEA', 'F2D2B0', 'F2C3CC']))
bd = derive(dict(canvas='121110', surface='1F1D1A', hairline='3A3732', edge='8C877F', ink='F5F2EC', ink2='BEB8AD',
    act='F5F2EC', actFill='F5F2EC', onAct='121110', danger='FF8A80', caution='FFD36B',
    featBg='2B2410', featInk='FFF4D6', featInk2='D8C79A', meter='FFC83D', track='4F4425',
    stepBg='1F1D1A', stepInk='F5F2EC', stepInk2='BEB8AD', stepAcc='F5F2EC', onStepAcc='121110',
    shopMeter='FFC83D', shopTrack='3A3732', check='F5F2EC', onCheck='121110',
    tones=['5A4614', '5C3020', '4B3155', '54391F', '572838']))
P['ink'] = dict(name='B · Ink and Saffron', light=bl, dark=bd,
    icl=variant(bl, ink='000000', ink2='3A3630', act='000000', actFill='000000', hairline='8A857C', edge='4F4B45',
                stepBack='F2E3B4', stepDot='C9B26E', shopMeter='000000', shopTrack='E4E0D7', check='000000', meter='000000', track='D9B95A'),
    icd=variant(bd, ink='FFFFFF', ink2='E2DDD4', act='FFFFFF', actFill='FFFFFF', hairline='9A958C', edge='C8C2B8',
                stepAcc='FFFFFF', shopMeter='FFD666', shopTrack='3A3732', check='FFFFFF', onCheck='121110'))

# C: Aubergine: deep plum actions, plum cost panel, dark cook panel
cl2 = derive(dict(canvas='FCFBFA', surface='F3EFF2', hairline='DDD6DB', edge='7A7279', ink='1E1720', ink2='564C57',
    act='6B2D7B', actFill='6B2D7B', onAct='FFFFFF', danger='B42318', caution='7A4A00',
    featBg='2A1730', featInk='FFF7FF', meter='F2C35F',
    stepBg='1E1022', stepInk='FFF7FF', stepInk2='D9C8DD', stepAcc='D7A6E8', onStepAcc='1E0F24',
    tones=['F9D77E', 'F6BFA8', 'F2D2B0', 'F3C6CF', 'D6E3F1']))
cd2 = derive(dict(canvas='131014', surface='211C23', hairline='3B333E', edge='8E8592', ink='F6F1F7', ink2='C1B6C4',
    act='D7A6E8', actFill='7D3A8F', onAct='FFFFFF', danger='FF8A80', caution='F2C35F',
    featBg='2E1A35', featInk='F6F1F7', meter='F2C35F',
    stepBg='0E0A10', stepInk='FFF7FF', stepInk2='D9C8DD', stepAcc='D7A6E8', onStepAcc='1E0F24',
    tones=['5A4614', '5C3020', '54391F', '572838', '24384F']))
P['plum'] = dict(name='C · Aubergine', light=cl2, dark=cd2,
    icl=variant(cl2, ink='000000', ink2='3B323C', act='531F61', actFill='531F61', hairline='8C838B', edge='554D55'),
    icd=variant(cd2, ink='FFFFFF', ink2='E3DAE5', act='E6C3F2', actFill='67287A', hairline='9C93A0', edge='C6BCC9'))

# ---------- measurements ----------
CHECKS = [  # (label, fg, bg, kind, minimum)
    ('Primary button label', 'onAct', 'actFill', 'text-large', 4.5),
    ('Selected tab / route vs its bar', 'actFill', 'surface', 'nontext', 3.0),
    ('Chip and link text on page', 'act', 'canvas', 'text', 4.5),
    ('Link text on dinner card', 'act', 'surface', 'text', 4.5),
    ('Secondary text on page', 'ink2', 'canvas', 'text', 4.5),
    ('Secondary text on card', 'ink2', 'surface', 'text', 4.5),
    ('Warning text on page', 'caution', 'canvas', 'text', 4.5),
    ('Error text on page', 'danger', 'canvas', 'text', 4.5),
    ('Over-budget line in cost block', 'featInk', 'featBg', 'text', 4.5),
    ('Cost block small print', 'featInk2', 'featBg', 'text', 4.5),
    ('Budget meter fill vs track', 'meter', 'track', 'nontext', 3.0),
    ('Shopping meter fill vs track', 'shopMeter', 'shopTrack', 'nontext', 3.0),
    ('Unchecked circle on card', 'edge', 'surface', 'nontext', 3.0),
    ('Checked circle on card', 'check', 'surface', 'nontext', 3.0),
    ('Cook step text', 'stepInk', 'stepBg', 'text-large', 4.5),
    ('Cook "Step 2 of 3" label', 'stepInk2', 'stepBg', 'text', 4.5),
    ('Cook Next button label', 'onStepAcc', 'stepAcc', 'text-large', 4.5),
]
GLARE = 0.10  # modelled reflected light, as a fraction of screen white (assumption, not a standard)

def measure(t):
    rows = []
    for label, f, b, kind, mn in CHECKS:
        rows.append(dict(label=label, fg=t[f], bg=t[b], ratio=round(cr(t[f], t[b]), 2),
                         glare=round(cr(t[f], t[b], GLARE), 2), min=mn, kind=kind))
    tone_ink = min(cr(t['ink'], x) for x in t['tones'])
    rows.append(dict(label='Dinner number on its colour band (worst)', fg=t['ink'], bg=min(t['tones'], key=lambda x: cr(t['ink'], x)),
                     ratio=round(tone_ink, 2), glare=round(min(cr(t['ink'], x, GLARE) for x in t['tones']), 2), min=4.5, kind='text-large'))
    return rows

def separations(t):
    out = {}
    for kind in ('normal', 'protan', 'deutan', 'tritan'):
        out[kind] = dict(action_vs_error=round(dE(sim(t['act'], kind), sim(t['danger'], kind)), 1),
                         action_vs_warning=round(dE(sim(t['act'], kind), sim(t['caution'], kind)), 1))
    return out

report = {}
for key, p in P.items():
    report[key] = {}
    for mode in ('light', 'dark', 'icl', 'icd'):
        report[key][mode] = dict(contrast=measure(p[mode]), separation=separations(p[mode]))
json.dump(report, open(OUT + '/metrics.json', 'w'), indent=1)

if '--print' in sys.argv:
    for key, p in P.items():
        print('\n==', p['name'])
        for mode in ('light', 'dark', 'icl', 'icd'):
            r = report[key][mode]
            fails = [f"{x['label']} {x['ratio']}" for x in r['contrast'] if x['ratio'] < x['min']]
            low = min(r['contrast'], key=lambda x: x['ratio'] / x['min'])
            print(f"  {mode:5} fails: {fails or 'none'}")
            print(f"        sep act/err {[r['separation'][k]['action_vs_error'] for k in r['separation']]}"
                  f" act/warn {[r['separation'][k]['action_vs_warning'] for k in r['separation']]}")
            print('        ' + ' | '.join(f"{x['label'][:22]} {x['ratio']}/{x['glare']}" for x in r['contrast']))
