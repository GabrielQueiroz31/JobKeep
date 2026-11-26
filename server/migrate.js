import { readFile } from "node:fs/promises";
import { fileURLToPath } from "node:url";
import { pool } from "./db.js";

try {
  const schema = await readFile(
    fileURLToPath(new URL("./schema.sql", import.meta.url)),
    "utf8",
  );
  await pool.query(schema);
  console.log("Esquema JobKeep criado/atualizado com sucesso.");
} catch (error) {
  console.error("Falha ao preparar o banco JobKeep:", error.message);
  process.exitCode = 1;
} finally {
  await pool.end();
}
