'use strict';
const byId=id=>document.getElementById(id);
const app=byId('app'),world=byId('world'),body=byId('body'),modal=byId('modal');
const game=Mission.compile(content),key='vv.akwa.devant.1';
const icons={
  tel:'<path d="M5 3h4l2 5-3 2a14 14 0 0 0 6 6l2-3 5 2v4q0 2-3 2C10 21 3 14 3 6q0-3 2-3Z"/>',
  arrow:'<path d="M4 12h16m-7-7 7 7-7 7"/>',
  point:'<circle cx="12" cy="12" r="7"/><path d="M12 2v5m0 10v5M2 12h5m10 0h5"/>'
};
const icon=k=>'<svg aria-hidden="true" viewBox="0 0 24 24">'+icons[k]+'</svg>';
let state=game.restore(),away=false,notice='',selected='',wrong=false,sessionOnly=false;
function el(parent,tag,txt,cls=''){
  const e=document.createElement(tag);e.className=cls;e.textContent=txt;parent.append(e);return e;
}
function btn(root,txt,fn,kind='',sym=''){
  const b=el(root,'button',txt,'btn '+kind);b.onclick=fn;
  if(sym)b.insertAdjacentHTML('afterbegin',icon(sym));return b;
}
function resume(){
  try{
    const raw=localStorage.getItem(key);
    if(raw!==null||localStorage.getItem(key+'.bak')!==null){
      try{state=game.load(raw)}
      catch{
        try{state=game.load(localStorage.getItem(key+'.bak'));notice='Copie précédente restaurée.'}
        catch{notice='Sauvegarde illisible. Reprise au début.'}
      }
      away=!!state.paused;
    }
  }catch{sessionOnly=true}
}
function persist(){
  try{
    const raw=localStorage.getItem(key);
    if(raw!==null){
      try{game.load(raw);localStorage.setItem(key+'.bak',raw)}catch{}
    }
    localStorage.setItem(key,game.save(state,away));
    sessionOnly=false;
  }catch{sessionOnly=true}
}
function frame(){
  const s=byId('street'),w=s.clientWidth,h=s.clientHeight;
  const interactive=app.classList.contains('scene');
  const width=interactive ? Math.min(w*1.14,Math.max(w,h*1672/941)) : Math.max(w,h*1672/941);
  world.style.width=width+'px';
  world.style.height=(width*941/1672)+'px';
  world.style.left=(w/2+(interactive?0:(width-w)*.1))+'px';
  world.style.top=(interactive ? Math.max(h*.47,60+width*941/1672*.27) : h*.5)+'px';
}
function change(action){
  if(action!==undefined)state=game.run(state,action);
  selected=''; wrong=false;away=false;persist();render();
}
function explore(){away=true;wrong=false;selected='';persist();render()}
function examine(k){
  if(!away&&k===state.node.target){change(k);return}
  selected=k;wrong=!away;render();byId('pin-'+k)?.focus({preventScroll:true});
}
function pins(){
  let i=0;
  for(const [k,p] of Object.entries(content.points)){
    const b=el(world,'button','','pin'+(selected===k?' sel':''));
    b.id='pin-'+k;b.style.left=p.x+'%';b.style.top=p.y+'%';b.title=p.label;
    b.setAttribute('aria-label',(++i)+' · '+p.label);
    el(b,'span',String(i));b.onclick=()=>examine(k);
  }
}
function tag(t){el(body,'div',t,'tag')}
function cue(txt,bad=false){
  const c=el(body,'p',txt,bad?'cue bad':'cue');
  if(!bad)c.insertAdjacentHTML('afterbegin',icon('point'));
}
const rows=(branch=false)=>el(body,'div','','row'+(branch?' branch':''));
function summary(parent){
  const e=state.reward;
  const r=el(parent,'div','');r.id=parent===body?'reward':'held';
  for(const t of ['+ '+e.fcfa.toLocaleString('fr-FR')+' FCFA',content.items[e.item],content.people[e.contact]])el(r,'span',t);
}
function render(){
  const n=state.node,e=state.reward,scene=away||!!n.target;
  const focus=body.contains(document.activeElement)||world.contains(document.activeElement);
  world.textContent='';body.textContent='';app.classList.toggle('scene',scene);
  if(scene)pins();
  if(away){
    const p=content.points[selected];
    tag('Exploration libre');
    el(body,'h1',p?.label||'Sur le trottoir','close');
    el(body,'p',p?(e?.point===selected?e.change:p.detail):'Touche un repère pour observer la rue à ton rythme.');
    btn(rows(),e?'Voir le bilan':state.actions.length?'Reprendre la mission':'Reprendre l’appel',()=>change(),'','arrow');
  }else if(e){
    tag('Mission terminée');
    el(body,'h1',e.label,'close');
    el(body,'p',content.people[n.speaker]+' — « '+n.text+' »');
    summary(body);const r=rows();
    btn(r,'Explorer la rue',explore,'','arrow');btn(r,'Journal',()=>menu('Journal'),'alt');
  }else if(n.id===content.mission.start){
    tag('Appel entrant  ·  '+content.people[n.speaker]);
    const title=el(body,'h1',content.mission.title.slice(0,-1));el(title,'i','.');
    el(body,'p',n.text);
    const r=rows();btn(r,n.choices[0].label,()=>change(0),'','tel');btn(r,'Plus tard',explore,'alt');
  }else{
    tag(content.people[n.speaker]+(n.speaker==='sam'?'  ·  Au portail':'  ·  En ligne'));
    el(body,'p',n.text,'over');
    if(n.target){
      cue(n.hint);
      if(wrong)cue(content.points[selected].detail+' Essaie un autre repère.',true);
    }else{
      const r=rows(n.choices.length>1);
      n.choices.forEach((c,i)=>btn(r,c.label,()=>change(i),i?'alt':'',n.choices.length>1?'':'arrow'));
    }
  }
  if (scene) {
    const list=el(body,'div','','legend');
    Object.entries(content.points).forEach(([key,point],i)=>{
      const b=el(list,'button','','option'+(selected===key?' selected':''));
      el(b,'span',String(i+1));
      el(b,'b',point.label);
      b.onclick=()=>examine(key);
    });
  }
  if(notice){el(body,'small',notice);notice=''}
  if(sessionOnly)el(body,'small','Stockage indisponible. Garde cette page ouverte pour conserver la partie.');
  frame();
  if(focus && !selected)(world.querySelector('button')||body.querySelector('button'))?.focus({preventScroll:true});
}
function menu(title){
  modal.textContent='';el(modal,'div','Akwa  /  Mission secondaire','tag');
  el(modal,'h2',title,'').id='modalTitle';
  if(title==='Recommencer ?'){
    el(modal,'p','La progression et les gains de cette mission seront remis à zéro.');
    btn(modal,'Annuler',()=>modal.close());
    btn(modal,'Tout recommencer',()=>{
      state=game.restore();away=false;selected='';wrong=false;
      try{localStorage.removeItem(key);localStorage.removeItem(key+'.bak')}catch{}
      persist();modal.close();render();
    },'alt');return;
  }
  const n=state.node,e=state.reward;
  el(modal,'strong',content.mission.title+' · '+(e?'Terminée':away?'En attente':state.actions.length?'En cours':'Appel entrant'));
  el(modal,'p',e?e.change:n.hint||n.text);
  if(e)el(modal,'p',[e.fcfa+' FCFA',content.items[e.item],'Contact — '+content.people[e.contact]].join('  ·  '));
  el(modal,'small','Touche les repères ou utilise les touches 1 à 5. Échap ouvre ou ferme la pause. '+(sessionOnly?'Mémoire temporaire.':'Progression enregistrée sur ce navigateur si le stockage local est disponible.'));
  btn(modal,'Retour',()=>modal.close());
  btn(modal,away?(e?'Bilan':'Reprendre l’appel'):'Explorer la rue',()=>{modal.close();away?change():explore()},'alt');
  if(state.actions.length)btn(modal,'Recommencer',()=>menu('Recommencer ?'),'alt');
  if(!modal.open)modal.showModal();
}
byId('book').onclick=()=>menu('Journal');byId('pause').onclick=()=>menu('Pause');
document.addEventListener('keydown',ev=>{
  if(modal.open||ev.repeat)return;
  if(ev.key==='Escape'){ev.preventDefault();menu('Pause')}
  if(/^[1-5]$/.test(ev.key))world.children[Number(ev.key)-1]?.click();
});
window.addEventListener('resize',frame);new ResizeObserver(frame).observe(byId('street'));
resume();render();
