const fs = require("node:fs");
const { test } = require("node:test");

const {
  initializeTestEnvironment,
  assertSucceeds,
  assertFails
} = require("@firebase/rules-unit-testing");

const {
  ref,
  uploadBytes,
  getBytes,
  getDownloadURL,
  deleteObject
} = require("firebase/storage");

test("Student ID Storage Security", async () => {
  const env = await initializeTestEnvironment({
    projectId: "demo-wastealth",
    storage: {
      host: "127.0.0.1",
      port: 9199,
      rules: fs.readFileSync("storage.rules", "utf8")
    }
  });

  try {
    const owner = env.authenticatedContext("studentA").storage();
    const other = env.authenticatedContext("studentB").storage();
    const guest = env.unauthenticatedContext().storage();

    const path = "student_id_proofs/studentA/12345678901234567890.jpg";
    const photo = new Uint8Array([255, 216, 255, 217]);
    const jpeg = { contentType: "image/jpeg" };

    await assertSucceeds(uploadBytes(ref(owner, path), photo, jpeg));
    console.log("PASS 1: Owner can upload proof");

    await assertFails(uploadBytes(ref(other, path), photo, jpeg));
    console.log("PASS 2: Other student cannot upload");

    await assertFails(getBytes(ref(other, path)));
    console.log("PASS 3: Other student cannot read proof");

    await assertFails(getBytes(ref(owner, path)));
    console.log("PASS 4: Owner cannot download proof");

    await assertFails(getDownloadURL(ref(owner, path)));
    console.log("PASS 5: Owner cannot request download URL");

    await assertFails(uploadBytes(ref(owner, path), photo, jpeg));
    console.log("PASS 6: Existing proof cannot be overwritten");

    await assertFails(deleteObject(ref(owner, path)));
    console.log("PASS 7: Owner cannot delete proof");

    await assertFails(uploadBytes(
      ref(guest, "student_id_proofs/studentA/22345678901234567890.jpg"),
      photo, jpeg
    ));
    console.log("PASS 8: Guest cannot upload");

    await assertFails(uploadBytes(
      ref(owner, "student_id_proofs/studentA/32345678901234567890.jpg"),
      new Uint8Array(5 * 1024 * 1024 + 1), jpeg
    ));
    console.log("PASS 9: Oversized file rejected");

    await assertFails(uploadBytes(
      ref(owner, "student_id_proofs/studentA/42345678901234567890.jpg"),
      photo, { contentType: "image/png" }
    ));
    console.log("PASS 10: Incorrect content type rejected");

    await assertFails(uploadBytes(
      ref(owner, "student_id_proofs/studentA/invalid.jpg"),
      photo, jpeg
    ));
    console.log("PASS 11: Invalid filename rejected");

    await assertFails(uploadBytes(
      ref(owner, "student_id_proofs/studentA/52345678901234567890.jpg"),
      new Uint8Array(0), jpeg
    ));
    console.log("PASS 12: Empty file rejected");

    console.log("All 12 Storage Security tests passed.");
  } finally {
    await env.cleanup();
  }
});
