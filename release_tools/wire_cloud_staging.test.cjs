'use strict';
const {test}=require('node:test');const assert=require('node:assert/strict');const {wire,verifyDependencies}=require('./wire_cloud_staging.cjs');
const base="import 'core/release/runtime_ui_flags.dart';\nvoid init() {\n    // Notifications are best-effort and must never block app startup.\n}\n";
test('cloud startup wiring is exact, emulator-excluded and rejects repeated/unknown source',()=>{
 const s=wire(base);assert.match(s,/import 'core\/release\/cloud_staging_adapter.dart';/);assert.match(s,/if \(!_useFirebaseEmulators\) \{\n      await CloudStagingAdapter.start/);assert.match(s,/Notifications are best-effort/);assert.throws(()=>wire(s));assert.throws(()=>wire('unrelated'));
 const crlf=wire(base.replaceAll('\n','\r\n'));assert(!/(?<!\r)\n/.test(crlf));
});
test('all three cloud packages must exist in resolved manifest and lock',()=>{
 const names=['firebase_app_check','firebase_crashlytics','firebase_performance'];const pub=names.map(n=>`  ${n}: ^1.0.0`).join('\n');const lock=names.map(n=>`  ${n}:\n    dependency: "direct main"`).join('\n');assert.doesNotThrow(()=>verifyDependencies(pub,lock));assert.throws(()=>verifyDependencies(pub,lock.replace('firebase_performance','other')));
});
