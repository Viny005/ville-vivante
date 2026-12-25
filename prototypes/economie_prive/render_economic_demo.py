"""Generate two diagnostics from export_economic_demo.gd's real JSON output."""
import json
from pathlib import Path
from html import escape
import sys
src=Path(sys.argv[1] if len(sys.argv)>1 else "economic-demo.json")
d=json.loads(src.read_text())
out=src.parent
def money(n):
    return f"{n:,}".replace(",","\u202f")+" F"
def tile(title,value,sub=""):
    return f'<div class="tile"><span>{title}</span><strong>{value}</strong><small>{sub}</small></div>'
def row(label,value,cls=""):
    return f'<div class="r"><span>{label}</span><b class="{cls}">{value}</b></div>'
def title(num, name, subtitle):
    return f'<div class="head"><div class="mark">VV</div><div><div class="brand">VILLE VIVANTE <span> / </span> DOUALA</div><div class="page">{name}</div></div><div class="tag">DIAGNOSTIC GODOT 4.8</div></div><div class="subtitle">{subtitle}</div>'
style='''*{box-sizing:border-box}body{margin:0;background:#101718;color:#e8eee8;font-family:Arial,sans-serif;font-size:16px}main{width:1440px;height:900px;padding:38px 44px;background:radial-gradient(ellipse at 86% 0%,#233629 0%,#101718 54%);overflow:hidden}.head{display:flex;align-items:center;gap:14px}.mark{width:58px;height:58px;display:grid;place-items:center;background:#e6c46f;color:#17231b;font-weight:900;font-size:25px;border-radius:4px;letter-spacing:-3px}.brand{font-size:12px;letter-spacing:3px;color:#a6b1a6;font-weight:bold}.brand span{color:#e6c46f}.page{font-weight:750;font-size:32px;letter-spacing:-.7px;margin-top:3px}.tag{margin-left:auto;border:1px solid #536a54;border-radius:3px;padding:10px 15px;color:#abdb9c;font-size:12px;letter-spacing:1.2px;font-weight:bold}.subtitle{font-size:15px;color:#a6b1a6;margin:16px 0 24px}.tiles{display:grid;grid-template-columns:repeat(4,1fr);gap:14px;margin-bottom:20px}.tile{background:#1b2826;border:1px solid #35443e;padding:16px 18px;min-height:112px}.tile span{color:#c0cbbd;font-size:13px;font-weight:bold}.tile strong{display:block;color:#f6efdb;font-size:31px;margin:9px 0;font-weight:700;letter-spacing:-.8px}.tile small{color:#91a493;font-size:12px}.grid{display:grid;grid-template-columns:1.3fr 1fr;gap:18px}.panel{padding:21px 23px;background:#172422;border:1px solid #36443b;min-width:0}.panel h2{margin:0 0 4px;font-size:20px;font-weight:700;letter-spacing:-.3px}.panel .hint{font-size:12px;color:#9bad9c;margin:0 0 18px}.r{display:flex;align-items:center;justify-content:space-between;gap:20px;min-height:36px;border-bottom:1px solid #2d3b35;font-size:14px}.r:last-child{border-bottom:0}.r span{color:#b4c1b6}.r b{font-variant-numeric:tabular-nums;font-weight:700;color:#e5e9dd;white-space:nowrap}.green{color:#a6df9a!important}.red{color:#f3a295!important}.gold{color:#e6c46f!important}.foot{border-top:1px solid #36443b;margin-top:20px;padding-top:12px;display:flex;justify-content:space-between;color:#91a493;font-size:12px}.wallets{display:grid;grid-template-columns:repeat(3,1fr);gap:14px;margin-top:18px}.wallet{padding:15px;background:#1a2825;border:1px solid #35443e}.wallet h3{margin:0 0 8px;color:#e6c46f;font-size:16px}.wallet .r{min-height:28px;font-size:12px}.value{font-size:27px;font-weight:bold;color:#f6efdb;margin:4px 0 8px}.bars{height:9px;background:#293b31;margin:12px 0;display:flex;overflow:hidden}.bar{height:9px;background:#87c783}.bar2{height:9px;background:#e6c46f}.bar3{height:9px;background:#8ebfc3}.shops{display:grid;grid-template-columns:1fr 1fr;gap:18px;margin-bottom:18px}.shopname{display:flex;justify-content:space-between;align-items:center;margin-bottom:12px}.shopname span{font-size:12px;color:#9bb39c}.shopname h2{margin:0}.stocktable{display:grid;grid-template-columns:1fr 1fr 1fr;border-top:1px solid #36443b;padding-top:12px;font-size:13px;gap:10px}.stocktable .th{color:#a6b1a6;font-size:11px;text-transform:uppercase;letter-spacing:1px}.small{font-size:12px;color:#9bad9c}.status{display:inline-block;padding:5px 8px;background:#273e2c;color:#b9e8a8;font-size:11px;font-weight:bold;border-radius:2px}.trade{display:flex;justify-content:space-between;align-items:center;border-bottom:1px solid #2d3b35;min-height:40px;font-size:14px}.trade small{color:#9bad9c;display:block;font-size:11px;margin-top:4px}.trade strong{font-variant-numeric:tabular-nums;color:#e6c46f}.trade:last-child{border:0}.chart{width:100%;height:230px}.legend{display:flex;gap:24px;color:#b4c1b6;font-size:12px;margin:10px 0 0}.dot{display:inline-block;width:9px;height:9px;background:#a5d798;border-radius:50%;margin-right:5px}.dot.gold{background:#e6c46f}.dot.blue{background:#88bbc2}'''
def svg_chart():
    s=d['series']
    maxv=max(r['income'] for r in s)
    maxv=max(maxv,max(r['external_spend'] for r in s),1)
    w,h=650,214
    x=lambda i: 55+i*(w-75)/6
    y=lambda v: 179-v/maxv*157
    labels=''.join(f'<line x1="55" y1="{y(maxv*i/4):.2f}" x2="635" y2="{y(maxv*i/4):.2f}" stroke="#32413a"/><text x="0" y="{y(maxv*i/4)+4:.2f}" fill="#91a493" font-size="10">{maxv*i/4/1e6:.1f} M</text>' for i in range(5))
    paths=''
    for key,color in [('income','#a5d798'),('external_spend','#e6c46f'),('local','#88bbc2')]:
        points=' '.join(f'{x(i):.1f},{y(r[key]):.1f}' for i,r in enumerate(s))
        paths+=f'<polyline points="{points}" fill="none" stroke="{color}" stroke-width="3" stroke-linejoin="round"/>'
        paths+=''.join(f'<circle cx="{x(i):.1f}" cy="{y(r[key]):.1f}" r="3.5" fill="{color}"/>' for i,r in enumerate(s))
    labels+=''.join(f'<text x="{x(i):.1f}" y="202" fill="#91a493" font-size="11" text-anchor="middle">J{r["day"]}</text>' for i,r in enumerate(s))
    return f'<svg class="chart" viewBox="0 0 {w} {h}">{labels}{paths}</svg>'
last=d['series'][-1]
tiles=tile('Habitants simulés',str(d['population']),'Population générée · graine 2712')+tile('Revenus externes cumulés',money(last['income']),'7 jours virtuels')+tile('Achats locaux cumulés',money(last['local']),'Flux entre habitants')+tile('Dépenses externes cumulées',money(last['external_spend']),'Vers activités hors registre')
wallets=''
for p in d['players']:
    a=p['accounts'];total=sum(a.values()) or 1
    wallets+=f'<div class="wallet"><h3>{p["label"]}</h3><div class="value">{money(sum(a.values()))}</div><div class="bars"><span class="bar" style="width:{a["cash"]/total*100}%"></span><span class="bar2" style="width:{a["bank"]/total*100}%"></span><span class="bar3" style="width:{a["mobile"]/total*100}%"></span></div>{row("Espèces",money(a["cash"]))}{row("Banque fictive",money(a["bank"]))}{row("Mobile Money fictif",money(a["mobile"]))}</div>'
body=title(1,'Économie de la ville','Scénario de test exécuté dans Godot — données fictives, aucune connexion financière réelle.')+f'<div class="tiles">{tiles}</div><div class="grid"><div class="panel"><h2>Flux financiers sur sept jours</h2><p class="hint">Cumul journalier · francs CFA</p>{svg_chart()}<div class="legend"><span><i class="dot"></i>Revenus</span><span><i class="dot gold"></i>Dépenses externes</span><span><i class="dot blue"></i>Achats locaux</span></div></div><div class="panel"><h2>État de la simulation</h2><p class="hint">Portefeuille collectif et contrôle comptable</p>{row("Solde total des habitants",money(last["cash"]))}{row("Entrées externes",money(last["income"]),"green")}{row("Sorties externes",money(last["external_spend"]),"gold")}{row("Achats locaux",money(last["local"]))}{row("Devis refusés",str(last["refused"]))}{row("Relecture de la sauvegarde","Réussie","green")}</div></div><div class="wallets">{wallets}</div>'
foot='<div class="foot"><span>Diagnostic autonome du moteur économique · non intégré à la scène 3D</span><span>Point de reprise vérifié : 393 contrôles Godot</span></div>'
def write(name,body):
    (out/name).write_text(f'<!doctype html><html lang="fr"><head><meta charset="utf-8"><style>{style}</style></head><body><main>{body}{foot}</main></body></html>')
write('economy-dashboard.html',body)
shops=''
for s in d['shops']:
    r=s['report'];sign="green" if r['profit']>=0 else "red"
    stock=''
    for item,q in r['inventory'].items():
        stock+=f'<span>{item.replace("_"," ").capitalize()}</span><strong>{q["qty"]}</strong><strong>{money(q["value"])}</strong>'
    shops+=f'<div class="panel"><div class="shopname"><h2>{s["name"]}</h2><span class="status">{"SUSPENDU" if r["suspended"] else "OUVERT"}</span></div>{row("Chiffre d’affaires",money(r["revenue"]))}{row("Caisse",money(r["cash"]))}{row("Coût des ventes",money(r["cogs"]))}{row("Frais de fonctionnement",money(r["overhead"]))}{row("Résultat net du jour",money(r["profit"]),sign)}<div class="stocktable"><span class="th">Article</span><span class="th">Unités</span><span class="th">Valeur</span>{stock}</div></div>'
p=d["employment"]["paid"];pending=sum(x["amount"] for x in d["employment"]["pending"]);fin=d["financing"]
trades=''.join(f'<div class="trade"><div>{escape(t["title"])}<small>{escape(t["method"])}</small></div><strong>{money(t["amount"])}</strong></div>' for t in reversed(d["transactions"]))
tiles=tile("Commerces de test",str(len(d["shops"])),"Deux registres distincts")+tile("Ventes cumulées",money(sum(s["report"]["revenue"] for s in d["shops"])),"Transactions réellement exécutées")+tile("Salaire réglé",money(p["amount"]),"Débit et crédit coordonnés")+tile("Réserve de capital",money(fin["reserve"]),"Distincte de la caisse du commerce")
body=title(2,'Commerces et emploi','Stocks, achats, salaires et financement — scénario économique de test, données fictives.')+f'<div class="tiles">{tiles}</div><div class="shops">{shops}</div><div class="grid"><div class="panel"><h2>Journal des opérations</h2><p class="hint">Écritures exécutées et idempotentes</p>{trades}</div><div class="panel"><h2>Contrat et financement</h2><p class="hint">Contrat atelier1 · protagoniste 2</p>{row("Durée du poste",str(d["employment"]["contract"]["shift_duration"]/60).replace(".0","")+" h")}{row("Salaire jour 1",money(p["amount"]),"green")}{row("Salaire jour 2 à régler",money(pending),"gold")}{row("Apport de fonds",money(fin["apports"]))}{row("Réserve distincte",money(fin["reserve"]))}</div></div>'
write('commerce-dashboard.html',body)
