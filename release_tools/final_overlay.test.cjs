'use strict';
const {test}=require('node:test');const assert=require('node:assert/strict');
const {plan}=require('./final_overlay.cjs');
const row=(path,sha256='a'.repeat(64))=>({path,bytes:1,sha256});
test('final overlay plans only changed/new reviewed sources and excludes fonts',()=>{
 const base=[row('assets/fonts/Gyst-Regular.otf'),row('lib/main.dart'),row('test/widget_test.dart')];
 const payload=[row('lib/main.dart','b'.repeat(64)),row('lib/new.dart'),row('test/widget_test.dart')];
 assert.deepEqual(plan(base,payload),{added:['lib/new.dart'],removed:[],changed:['lib/main.dart']});
});
test('final overlay rejects deletion, unsafe paths, and font payloads',()=>{
 const base=[row('lib/main.dart'),row('test/widget_test.dart')];
 assert.throws(()=>plan(base,[row('lib/main.dart')]));
 assert.throws(()=>plan(base,[row('../lib/main.dart')]));
 assert.throws(()=>plan(base,[row('assets/fonts/Gyst-Regular.otf'),...base]));
 assert.throws(()=>plan(base,[row('android/app/google-services.json'),...base]));
});
