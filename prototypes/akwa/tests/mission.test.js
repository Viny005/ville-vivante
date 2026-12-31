'use strict';
const {test} = require('node:test');
const assert = require('node:assert/strict');
const {compile} = require('../lib/mission');
const src = require('../contenu/akwa.json');
const g=compile(src);
const base=[0,'tour','portail',0];
for (const [label,seq,who,what] of [
  ['papier',[...base,0,'boutique'],'bea','ticket'],
  ['image',[...base,1,'portail'],'lise','photo']
]) {
  test(label+' • interruption à chaque étape et récompense unique',()=>{
    let state=g.restore();
    for (const action of seq) {
      assert.equal(state.reward,null);
      const resume=g.load(g.save(state,true));
      assert.equal(resume.paused,true);
      assert.equal(resume.node,state.node);
      state=g.run(resume,action);
    }
    const saved=g.load(g.save(state));
    assert.equal(saved.node.id,label);
    assert.deepEqual([saved.reward.contact,saved.reward.item,saved.reward.fcfa],[who,what,1500]);
    assert.throws(()=>g.run(saved,0),/déjà terminée/);
    const edited=JSON.parse(g.save(saved));
    edited.fcfa=999999;
    assert.equal(g.load(JSON.stringify(edited)).reward.fcfa,1500);
  });
}
test('aucun raccourci par mauvaise réponse',()=>{
  const s=g.restore([0]);
  for(const key of ['taxi','portail','boutique',null,0]) assert.throws(()=>g.run(s,key));
  assert.equal(s.node.id,'hauteur');
  for(const key of [-1,3,'0',null,0.5]) assert.throws(()=>g.run(g.restore(),key));
});
test('refus des sauvegardes tronquées ou incompatibles',()=>{
  const valid=JSON.parse(g.save(g.restore()));
  assert.throws(()=>g.load('{'));
  for(const patch of [{format:0},{mission:'autre'},{actions:null},{actions:[0,'taxi']},{paused:0}])
    assert.throws(()=>g.load(JSON.stringify({...valid,...patch})));
});
for(const [desc,change] of [
  ['doublon',(_,n)=>n.push(n[0])],
  ['mauvais départ',m=>m.start='perdu'],
  ['destination absente',(_,n)=>n[0].choices[0].to='ailleurs'],
  ['PNJ absent',(_,n)=>n[0].speaker='inconnu'],
  ['lieu absent',(_,n)=>n[1].target='impasse'],
  ['objet absent',(_,n)=>n[7].end.item='papier'],
  ['récompense négative',(_,n)=>n[8].end.fcfa=-1],
  ['objectif ambigu',(_,n)=>n[2].choices=[]],
  ['issue inaccessible',(_,n)=>n[4].choices.pop()],
  ['boucle piège malgré une autre fin valide',(_,n)=>{n[5].to='enseigne';n.splice(7,1);}],
  ['coordonnée invalide',(_,n,d)=>d.points.tour.y=102],
  ['référence héritée',(_,n)=>n[0].speaker='constructor']
]) test('refus • '+desc,()=>{
  const d=structuredClone(src);change(d.mission,d.mission.nodes,d);assert.throws(()=>compile(d));
});
test('une boucle avec sortie est licite',()=>{
  const d=structuredClone(src);
  d.mission.nodes[4].choices.push({label:'Vérifier encore',to:'entree'});
  assert.equal(compile(d).restore([...base,2,'portail',0,1,'portail']).node.id,'image');
});
