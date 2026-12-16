// Usage: node tools/import-store.cjs /path/to/features/duck-base/game.js
// Export data from the Android patch without executing the web client or its bridge.
const fs = require('node:fs');
const vm = require('node:vm');
const path = require('node:path');
const source = fs.readFileSync(process.argv[2],'utf8');
const out = path.join(__dirname,'../src');
const range = (start,end) => {
  const i=source.indexOf(start), j=source.indexOf(end,i+start.length);
  if(i<0 || j<0) throw Error('Unknown store source: '+start);
  return source.slice(i,j);
};
const data = vm.runInNewContext([
  'const MAP=40, MAX_LV=15, TOASTER_LEVELS=20, duckText=s=>s, clamp=(x,a,b)=>Math.max(a,Math.min(b,x));',
  range('function grow(', 'var B ='),
  range('var B =','Object.keys(U)'),
  range('var CATS =','var RES ='),
  range('function rng(seed)','var AID_KEYS'),
  '({B,U,CATS,catBase,bTime,bCost,bMaxLv})'
].join('\n'));
const {B,U,CATS,catBase,bTime,bCost,bMaxLv}=data;
const lua = value => {
  if (Array.isArray(value)) return '{'+value.map(lua).join(',')+'}';
  if (value && typeof value==='object') return '{'+Object.entries(value).map(([k,v])=>'['+JSON.stringify(k)+']='+lua(v)).join(',')+'}';
  return JSON.stringify(value);
};
const kinds=Object.keys(B);
const rows = obj => '{\n'+Object.entries(obj).map(([k,v])=>'    '+k+'='+lua(v)).join(',\n')+'\n}';
for(const k of kinds) {
  const levels=Array.from({length:20},(_,i)=>i+1);
  B[k].prices=levels.map(i=>bCost(k,i)); B[k].times=levels.map(i=>bTime(k,i));
  B[k].levelCaps=levels.slice(0,15).map(i=>bMaxLv(k,i));
}
const layouts=Array.from({length:60},(_,i)=>catBase(i+1).buildings.map(b=>[kinds.indexOf(b.k)+1,b.x,b.y,b.lv].join(',')).join(';'));
fs.writeFileSync(path.join(out,'Catalog.lua'),'-- Generated from the store game by tools/import-store.cjs\nreturn {\norder='+lua(kinds)+',\nunitOrder='+lua(Object.keys(U).filter(k=>!U[k].hidden && U[k].cost))+',\nbuildings='+rows(B)+',\nunits='+rows(U)+',\ncats='+rows(CATS)+',\nmaps={\n'+layouts.map(x=>'    '+lua(x)).join(',\n')+'\n}}\n');
