'use strict';
// Référence portable. Toutes les valeurs persistées sont recalculées depuis les choix.
const Mission = (() => {
  function check(ok, message) { if (!ok) throw new Error(message); }
  const id = s => typeof s === 'string' && /^[a-z][a-z0-9_]{0,47}$/.test(s);
  const text = s => typeof s === 'string' && s.trim().length > 0;
  const dict = o => !!o && typeof o === 'object' && !Array.isArray(o);
  const ref = (o,k) => id(k) && Object.prototype.hasOwnProperty.call(o,k);
  function visit(edges, roots) {
    const seen = new Set(roots);
    for (const key of seen) for (const next of edges.get(key)) seen.add(next);
    return seen;
  }
  function compile(data) {
    const d = JSON.parse(JSON.stringify(data));
    const {mission:m, people, items, points, zone} = d;
    check(d.format===1 && id(zone?.id) && text(zone.name) && id(m?.id) &&
      text(m.title) && Array.isArray(m.nodes) && m.nodes.length, 'Contrat invalide');
    for (const registry of [people,items,points]) {
      check(dict(registry) && Object.keys(registry).every(id), 'Registre invalide');
    }
    check([...Object.values(people),...Object.values(items)].every(text),'Nom invalide');
    for (const p of Object.values(points)) {
      check(text(p.label) && text(p.detail) && [p.x,p.y].every(v=>Number.isFinite(v) &&
        v>=0 && v<=100),'Repère invalide');
    }
    const nodes = new Map(), out = new Map(), back = new Map(), endings = [];
    for (const n of m.nodes) {
      check(id(n.id) && !nodes.has(n.id),'Identifiant invalide ou dupliqué');
      check(ref(people,n.speaker) && text(n.text),'Dialogue invalide');
      nodes.set(n.id,n); back.set(n.id,[]);
      check(['end','choices','target'].filter(k=>Object.prototype.hasOwnProperty.call(n,k)).length===1 &&
        Object.prototype.hasOwnProperty.call(n,'to')===Object.prototype.hasOwnProperty.call(n,'target'),'Étape ambiguë');
      if ('end' in n) {
        const e=n.end;
        check(dict(e) && ref(items,e.item) && ref(people,e.contact) &&
          ref(points,e.point) && text(e.change) && text(e.label) &&
          Number.isSafeInteger(e.fcfa) && e.fcfa>=0, 'Issue invalide');
        endings.push(n.id); out.set(n.id,[]);
      } else if ('target' in n) {
        check(ref(points,n.target) && text(n.hint),'Cible inconnue');
        out.set(n.id,[n.to]);
      } else {
        check(Array.isArray(n.choices) && n.choices.length && n.choices.every(c=>text(c.label))
          && new Set(n.choices.map(c=>c.label)).size===n.choices.length,'Choix invalides');
        out.set(n.id,n.choices.map(c=>c.to));
      }
    }
    check(nodes.has(m.start),'Départ inconnu');
    for (const [from,tos] of out) for (const to of tos) {
      check(nodes.has(to),'Destination inconnue'); back.get(to).push(from);
    }
    check(visit(out,[m.start]).size===nodes.size,'Étape inaccessible');
    check(visit(back,endings).size===nodes.size,'Impasse sans issue');
    function restore(actions=[]) {
      check(Array.isArray(actions) && actions.length<=10000,'Historique invalide');
      let n=nodes.get(m.start);
      for (const action of actions) {
        check(!n.end,'Mission déjà terminée');
        if (n.target) {
          check(action===n.target,'Mauvaise cible'); n=nodes.get(n.to);
        } else {
          check(Number.isInteger(action) && action>=0 && action<n.choices.length,'Choix inconnu');
          n=nodes.get(n.choices[action].to);
        }
      }
      return {node:n,actions:[...actions],reward:n.end ?? null};
    }
    function run(s, action) {
      return restore([...s.actions,action]);
    }
    function save(s,paused=false) {
      const {actions}=restore(s.actions);
      return JSON.stringify({format:d.format,mission:m.id,actions,paused});
    }
    function load(raw) {
      const o=JSON.parse(raw);
      check(dict(o) && o.format===d.format && o.mission===m.id &&
        typeof o.paused==='boolean' && Array.isArray(o.actions),'Sauvegarde incompatible');
      return {...restore(o.actions),paused:o.paused};
    }
    return {restore,run,save,load};
  }
  return {compile};
})();
if (typeof module !== 'undefined') module.exports=Mission;
