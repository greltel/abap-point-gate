// Off-stack database bootstrap, wired in via abap_transpile.json -> "setup".
// Connects an in-memory SQLite database as the DEFAULT connection and creates
// the DDIC tables the transpiler discovered (ZAPG_POINT, ZAPG_GATE_HANDLE, ...).
// CL_OSQL_TEST_ENVIRONMENT asserts sy-dbsys = 'sqlite' and clones these tables
// into an attached "double" schema, so without this hook every OSQL test double fails.
// The Application Log object (src/zapg.aplo.json) goes into BALOBJ / BALSUB:
// open-abap-bal checks a log header against them and accepts any name while they are empty.
import {SQLiteDatabaseClient} from "@abaplint/database-sqlite";
import {readFileSync} from "node:fs";

const logObject = JSON.parse(readFileSync(new URL("../src/zapg.aplo.json", import.meta.url), "utf8"));

export async function setup(abap, schemas, insert) {
  const db = new SQLiteDatabaseClient();
  abap.context.databaseConnections["DEFAULT"] = db;
  await db.connect();
  await db.execute(schemas.sqlite);
  await db.execute(insert);

  await db.execute("INSERT INTO balobj (object) VALUES ('ZAPG');");
  for (const {name} of logObject.subobjects) {
    await db.execute(`INSERT INTO balsub (object, subobject) VALUES ('ZAPG', '${name}');`);
  }
}
