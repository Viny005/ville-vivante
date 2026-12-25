"""Render diagnostic charts from actual Godot export, not a game screenshot."""
import json,sys
from pathlib import Path
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.patches import Rectangle
from matplotlib.ticker import FuncFormatter
d=json.loads(Path(sys.argv[1]).read_text())
out=Path(sys.argv[2]);out.mkdir(parents=True,exist_ok=True)
bg='#111916'; panel='#1a2823'; border='#384a3e'; white='#f3eee1'; muted='#a5b3a5'; green='#a8d89a'; gold='#e6c46f'; blue='#8dc9c9'; red='#ec9f90'
plt.rcParams.update({'font.family':'DejaVu Sans','font.size':12,'text.color':white,'axes.labelcolor':muted,'xtick.color':muted,'ytick.color':muted})
def money(v):return f'{v:,}'.replace(',',' ')+' F'
def text(fig,x,y,s,size=12,color=white,weight='normal',ha='left'):
    fig.text(x,y,s,fontsize=size,color=color,fontweight=weight,ha=ha,va='top')
def rect(fig,x,y,w,h,fc=panel,ec=border):
    fig.patches.append(Rectangle((x,y),w,h,transform=fig.transFigure,facecolor=fc,edgecolor=ec,linewidth=1,zorder=-2))
def base(title,sub):
    fig=plt.figure(figsize=(14.4,9),dpi=100,facecolor=bg)
    rect(fig,.035,.905,.042,.063,gold,gold);text(fig,.056,.951,'VV',19,bg,'bold','center')
    text(fig,.089,.959,'VILLE VIVANTE  /  DOUALA',11,muted,'bold')
    text(fig,.089,.929,title,24,white,'bold')
    text(fig,.965,.953,'DIAGNOSTIC GODOT 4.8',11,green,'bold','right')
    text(fig,.035,.881,sub,12,muted)
    text(fig,.035,.037,'Modules autonomes testés • non intégrés à la scène 3D',10,muted)
    text(fig,.965,.037,'POINT DE REPRISE : 393 CONTRÔLES',10,green,'bold','right')
    return fig
def tile(fig,i,label,value,sub):
    x=.035+i*.235;rect(fig,x,.715,.222,.125)
    text(fig,x+.014,.823,label,11,muted,'bold')
    text(fig,x+.014,.788,value,22,white,'bold')
    text(fig,x+.014,.738,sub,9,muted)
def row(fig,x,y,label,value,color=white,width=.36):
    text(fig,x,y,label,11,muted)
    text(fig,x+width,y,value,11,color,'bold','right')
last=d['series'][-1]
fig=base('Économie de la ville','Scénario fictif exécuté sur le moteur : 600 habitants, 7 jours virtuels.')
for i,(l,v,s) in enumerate([('Habitants simulés',str(d['population']),'Population générée'),('Revenus externes',money(last['income']),'Cumul sur 7 jours'),('Achats locaux',money(last['local']),'Flux entre habitants'),('Dépenses externes',money(last['external_spend']),'Vers activités hors registre')]):tile(fig,i,l,v,s)
rect(fig,.035,.37,.548,.325);text(fig,.052,.677,'Flux financiers cumulés',17,white,'bold');text(fig,.052,.643,'En FCFA • chaque point est un jour calculé',10,muted)
ax=fig.add_axes([.081,.411,.482,.207],facecolor=panel)
for key,color,l in [('income',green,'Revenus externes'),('external_spend',gold,'Dépenses externes'),('local',blue,'Achats locaux')]:
    ax.plot([x['day'] for x in d['series']],[x[key] for x in d['series']],color=color,marker='o',ms=4,lw=2.6,label=l)
ax.set_xticks(range(1,8),[f'J{i}' for i in range(1,8)]);ax.yaxis.set_major_formatter(FuncFormatter(lambda x,pos:f'{x/1e6:.1f} M'));ax.grid(axis='y',color=border,alpha=.8)
for sp in ax.spines.values():sp.set_visible(False)
ax.tick_params(length=0,labelsize=9);ax.legend(loc='upper left',facecolor=panel,edgecolor=panel,labelcolor=white,fontsize=9)
rect(fig,.597,.37,.368,.325);text(fig,.615,.677,'État de la simulation',17,white,'bold')
for i,(label,v,c) in enumerate([('Solde total',money(last['cash']),white),('Revenus externes',money(last['income']),green),('Dépenses externes',money(last['external_spend']),gold),('Achats locaux',money(last['local']),blue),('Devis refusés',str(last['refused']),white),('Relecture disque','Réussie',green)]):row(fig,.615,.63-i*.042,label,v,c,.33)
for i,p in enumerate(d['players']):
    x=.035+i*.312;w=.297;rect(fig,x,.09,w,.245);text(fig,x+.017,.317,p['label'],13,gold,'bold');a=p['accounts'];total=sum(a.values());text(fig,x+.017,.284,money(total),23,white,'bold')
    off=x+.017; full=w-.034
    for v,c in [(a['cash'],green),(a['bank'],gold),(a['mobile'],blue)]:
        dw=full*v/(total or 1);rect(fig,off,.229,dw,.011,c,c);off+=dw
    for j,(label,k,c) in enumerate([('Espèces','cash',green),('Banque fictive','bank',gold),('Mobile Money fictif','mobile',blue)]):row(fig,x+.017,.211-j*.035,label,money(a[k]),c,w-.034)
fig.savefig(out/'Ville-Vivante-economie-diagnostic.png',dpi=100,facecolor=bg);plt.close(fig)

p=d['employment']['paid']; pending=sum(x['amount'] for x in d['employment']['pending']);fin=d['financing']
fig=base('Commerces et emploi','Scénario de test : achats coordonnés, inventaire, paie et réserve de capital.')
for i,(l,v,s) in enumerate([('Commerces',str(len(d['shops'])),'Deux registres distincts'),('Recettes des ventes',money(sum(s['report']['revenue'] for s in d['shops'])),'Ventes réellement exécutées'),('Salaire payé',money(p['amount']),'Débit + crédit coordonnés'),('Réserve de capital',money(fin['reserve']),'Hors caisse opérationnelle')]):tile(fig,i,l,v,s)
for i,s in enumerate(d['shops']):
    x=.035+i*.469;r=s['report'];rect(fig,x,.407,.461,.288)
    text(fig,x+.016,.676,s['name'],17,white,'bold');text(fig,x+.44,.673,'OUVERT' if not r['suspended'] else 'SUSPENDU',11,green,'bold','right')
    for j,(l,v,c) in enumerate([('Recettes',money(r['revenue']),white),('Caisse',money(r['cash']),white),('Coût des ventes + frais',money(r['cogs']+r['overhead']),muted),('Résultat du jour',money(r['profit']),green if r['profit']>=0 else red)]):row(fig,x+.017,.628-j*.037,l,v,c,.424)
    text(fig,x+.017,.474,'STOCK',10,muted,'bold')
    inventory = '  •  '.join(f'{item.replace("_"," ")} : {q["qty"]}' for item,q in r['inventory'].items())
    text(fig,x+.017,.446,inventory,12,gold,'bold')
rect(fig,.035,.09,.548,.292);text(fig,.052,.364,'Journal des opérations',17,white,'bold')
for i,t in enumerate(reversed(d['transactions'])):
    y=.32-i*.042;row(fig,.052,y,t['title'],money(t['amount']),gold,.514)
rect(fig,.597,.09,.368,.292);text(fig,.614,.364,'Contrat et financement',17,white,'bold')
for i,(l,v,c) in enumerate([('Poste','8 h',white),('Salaire jour 1',money(p['amount']),green),('Salaire jour 2 dû',money(pending),gold),('Apport à la réserve',money(fin['apports']),white),('Réserve (hors caisse)',money(fin['reserve']),green)]):row(fig,.614,.32-i*.043,l,v,c,.333)
fig.savefig(out/'Ville-Vivante-commerces-diagnostic.png',dpi=100,facecolor=bg);plt.close(fig)
