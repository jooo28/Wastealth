'use strict';
// Windows/Node 24: resolve in isolated folders before changing the project.
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');
const assert = require('node:assert/strict');
const ROOT = path.resolve(__dirname, '..');
const REGISTRY = 'https://registry.npmjs.org/';
const TARGETS = {'@grpc/grpc-js': '1.14.7', uuid: '11.1.1'};
const BASELINES = [
  { dir: '.', pins: {'@firebase/rules-unit-testing':'6.0.0', firebase:'13.0.0', '@firebase/firestore':'4.18.0'}, fixes: {'@grpc/grpc-js': TARGETS['@grpc/grpc-js']} },
  { dir: 'functions', pins: {'@firebase/rules-unit-testing':'6.0.0', firebase:'13.4.0', '@firebase/firestore':'4.20.0', 'firebase-admin':'13.10.0'}, fixes: TARGETS }
];
const names = ['package.json','package-lock.json'];
const json = p => JSON.parse(fs.readFileSync(p,'utf8'));
function validateLock(pkg, lock, spec, repaired = false) {
  assert.equal(lock.lockfileVersion,3,'Expected npm lock v3');
  assert.ok(lock.packages?.[''],'Missing lock root');
  for (const type of ['dependencies','devDependencies','optionalDependencies']) {
    assert.deepEqual(lock.packages[''][type] || {}, pkg[type] || {}, `Manifest mismatch: ${type}`);
  }
  for (const [name, version] of Object.entries(spec.pins)) {
    assert.equal(lock.packages[`node_modules/${name}`]?.version,version,`Unexpected ${name} version in ${spec.dir}; stop rather than change Firebase versions`);
  }
  const found = new Set();
  for (const [key, val] of Object.entries(lock.packages)) {
    if (!key) continue;
    assert.ok(val.version && /^sha(?:512|384|256|1)-[A-Za-z0-9+/=]+$/.test(val.integrity || '') && val.resolved?.startsWith(REGISTRY), `Unreviewed source: ${key}`);
    if (repaired) for (const [name, version] of Object.entries(spec.fixes)) {
      if (key.endsWith(`/node_modules/${name}`) || key === `node_modules/${name}`) {
        assert.equal(val.version,version,`Unexpected transitive version: ${key}`); found.add(name);
      }
    }
  }
  if (repaired) for(const name of Object.keys(spec.fixes)) assert.ok(found.has(name),`Missing ${name}`);
}
function repairManifest(pkg, spec) {
  assert.ok(!pkg.workspaces,'Unexpected workspace manifest');
  const overrides = pkg.overrides || {};
  for(const [name, value] of Object.entries(overrides)) assert.equal(value,spec.fixes[name],`Unexpected existing override: ${name}`);
  for(const name of Object.keys(spec.fixes)) for(const type of ['dependencies','devDependencies','optionalDependencies']) assert.ok(!Object.hasOwn(pkg[type]||{},name), `Unexpected direct dependency ${name}`);
  return {...pkg,overrides:{...overrides,...spec.fixes}};
}
function npm(cwd,args) {
  // Commands are fixed arrays; no user-provided shell text.
  const full=[...args,'--ignore-scripts',`--registry=${REGISTRY}`,'--fetch-retries=0','--fetch-timeout=60000'];
  console.log(`\n=== npm ${args.join(' ')} ===`);
  // On Windows, invoke the npm CLI with Node directly, avoiding cmd.exe
  // argument concatenation (DEP0190) and PowerShell npm.ps1 policy issues.
  const windows=process.platform==='win32';
  const cli=path.join(path.dirname(process.execPath),'node_modules','npm','bin','npm-cli.js');
  if(windows&&!fs.existsSync(cli))throw Error('Standard Node npm CLI not found; verify Node installation before repair');
  const result=spawnSync(windows?process.execPath:'npm',windows?[cli,...full]:full,{cwd,stdio:'inherit',shell:false});
  if(result.error) throw result.error;
  if(result.status!==0) throw Error(`npm exited ${result.status}; repair stopped`);
}
function run() {
  const staging=fs.mkdtempSync(path.join(os.tmpdir(),'wastealth-dependency-repair-'));
  const before=new Map(), after=new Map();
  try {
    for(const [i,spec] of BASELINES.entries()) {
      const source=path.join(ROOT,spec.dir), dest=path.join(staging,String(i));
      fs.mkdirSync(dest);
      for(const name of names) {
        const filename=path.join(source,name);
        const bytes=fs.readFileSync(filename); before.set(filename,bytes);
        fs.writeFileSync(path.join(dest,name),bytes);
      }
      const oldPkg=json(path.join(dest,names[0]));
      validateLock(oldPkg,json(path.join(dest,names[1])),spec);
      const updated=repairManifest(oldPkg,spec);
      fs.writeFileSync(path.join(dest,names[0]),JSON.stringify(updated,null,2)+'\n');
      npm(dest,['install','--package-lock-only','--no-audit','--no-fund']);
      assert.deepEqual(json(path.join(dest,names[0])),updated,'npm changed manifest unexpectedly');
      validateLock(updated,json(path.join(dest,names[1])),spec,true);
      // Do not weaken the gate to high severity; include dev dependencies.
      npm(dest,['audit','--package-lock-only','--audit-level=low','--include=dev','--include=optional']);
      for(const name of names) after.set(path.join(source,name),fs.readFileSync(path.join(dest,name)));
    }
    for(const [file,bytes] of before) assert.ok(fs.readFileSync(file).equals(bytes),`Source changed during resolution: ${file}`);
    const backup=fs.mkdtempSync(path.join(path.dirname(ROOT),'Wastealth_Dependency_Backup_'));
    for(const [file,bytes] of before) {
      const out=path.join(backup,path.relative(ROOT,file)); fs.mkdirSync(path.dirname(out),{recursive:true});fs.writeFileSync(out,bytes);
    }
    console.log(`Original manifest/lock backup: ${backup}`);
    const written=[];
    try { for(const [file,bytes] of after) { written.push(file);fs.writeFileSync(file,bytes); } }
    catch(error) { for(const file of written)fs.writeFileSync(file,before.get(file));throw error; }
    console.log('\nPASS: both candidate lockfiles resolved and audited. Run npm ci --ignore-scripts in root and functions, then run the regression and emulator tests. No deployment or Flutter update performed.');
  } finally { fs.rmSync(staging,{recursive:true,force:true}); }
}
if(require.main===module) { try { run(); } catch(e) { console.error('REPAIR STOPPED:',e.message);process.exitCode=1; } }
module.exports={validateLock,repairManifest,BASELINES};
