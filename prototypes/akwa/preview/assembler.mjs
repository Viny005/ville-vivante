import {readFileSync as read, writeFileSync as write} from 'node:fs';
import {fileURLToPath} from 'node:url';
import {createRequire} from 'node:module';
import {resolve} from 'node:path';
const file=path=>fileURLToPath(new URL(path,import.meta.url));
const text=path=>read(file(path),'utf8');
const {compile}=createRequire(import.meta.url)('../lib/mission.js');
const data=JSON.parse(text('../contenu/akwa.json'));
compile(data);
const pieces={
  IMAGE:read(file('akwa.png')).toString('base64'),
  DATA:JSON.stringify(data).replaceAll('<','\\u003c'),
  CORE:text('../lib/mission.js'),UI:text('jeu.js')
};
const out=text('ecran.html').replace(/%%([A-Z]+)%%/g,(_,k)=>pieces[k]);
write(resolve(process.argv[2]||'Akwa.html'),out);
