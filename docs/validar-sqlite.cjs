// Executar na branch da atividade com: node --disable-warning=ExperimentalWarning docs/validar-sqlite.cjs
const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { DatabaseSync } = require('node:sqlite');

const servicePath = path.join(__dirname, '../lib/services/watchlist_database.dart');
const service = fs.readFileSync(servicePath, 'utf8');
const [schema] = service.match(/CREATE TABLE watchlist_entries \([\s\S]*?\n\s*\)/);
const [, predicate] = service.match(/"(search_title LIKE \? ESCAPE '!')"/);
const [, sortOrder] = service.match(/orderBy: '([^']+)'/);

const castle = 'O Castelo Animado';
const totoro = 'Meu Amigo Totoro';
const literalTitle = "Árvore d'Água 100%_!";

function execute(phase, file) {
  const db = new DatabaseSync(file);
  try {
    if (phase === 'criar') {
      db.exec(schema);
      console.log('Tabela watchlist_entries criada com o SQL do CinePocket.');
      const insert = db.prepare(
        'INSERT INTO watchlist_entries (title, search_title, year, watched, notes) VALUES (?, ?, ?, ?, ?)',
      );
      insert.run(castle, castle.toLowerCase(), 2004, 0, '');
      insert.run(totoro, totoro.toLowerCase(), 1988, 0, '');
      insert.run(literalTitle, literalTitle.toLowerCase(), null, 0, '');
      const count = db.prepare('SELECT count(*) AS total FROM watchlist_entries').get().total;
      assert.equal(count, 3);
      console.log(`Inserção: ${count} registros gravados em arquivo.`);
      return;
    }

    if (phase === 'confirmar-exclusao') {
      const rows = db.prepare(`SELECT title FROM watchlist_entries ORDER BY ${sortOrder}`).all();
      const remaining = rows.map(({ title }) => title);
      assert.deepEqual(remaining, [totoro, literalTitle]);
      console.log(`Segunda reabertura: ${remaining.length} filmes restantes.`);
      console.log(`O Castelo Animado ausente; ${totoro} continua na lista.`);
      return;
    }

    const rows = db.prepare(`SELECT title FROM watchlist_entries ORDER BY ${sortOrder}`).all();
    const titles = rows.map(({ title }) => title);
    assert.deepEqual(titles, [totoro, castle, literalTitle]);
    console.log(`Após encerrar e reabrir: ${titles.length} filmes recuperados.`);
    console.log(`Títulos: ${titles.join(' | ')}`);

    const query = db.prepare(
      `SELECT id, title, watched, notes FROM watchlist_entries WHERE ${predicate} ORDER BY ${sortOrder}`,
    );
    const search = (text) => {
      const term = text.trim().toLowerCase()
        .replaceAll('!', '!!').replaceAll('%', '!%').replaceAll('_', '!_');
      return query.all(`%${term}%`);
    };
    const result = search('CASTELO');
    assert.equal(result.length, 1);
    assert.equal(result[0].title, castle);
    assert.deepEqual(search('%_!').map(({ title }) => title), [literalTitle]);
    console.log(`Busca por "CASTELO": ${result.length} resultado · ${result[0].title}`);
    console.log('Busca por "%_!": 1 resultado literal.');

    const id = result[0].id;
    db.prepare('UPDATE watchlist_entries SET watched = ?, notes = ? WHERE id = ?')
      .run(1, 'Rever', id);
    const [updated] = search('castelo');
    assert.equal(updated.watched, 1);
    assert.equal(updated.notes, 'Rever');
    console.log(`Edição: watched=${updated.watched}, notes="${updated.notes}".`);

    const { changes } = db.prepare('DELETE FROM watchlist_entries WHERE id = ?').run(id);
    assert.equal(changes, 1);
    console.log(`Exclusão: ${changes} registro removido.`);
  } finally {
    db.close();
  }
}

if (process.argv[2]) {
  execute(process.argv[2], process.argv[3]);
} else {
  const folder = fs.mkdtempSync(path.join(os.tmpdir(), 'cinepocket-evidencia-'));
  const file = path.join(folder, 'cinepocket_watchlist.db');

  try {
    console.log(`Execução: ${new Date().toISOString()}`);
    const db = new DatabaseSync(':memory:');
    console.log(`Ambiente: Node.js ${process.version} · SQLite ${db.prepare('SELECT sqlite_version() AS v').get().v}`);
    db.close();

    for (const phase of ['criar', 'reabrir', 'confirmar-exclusao']) {
      const result = spawnSync(process.execPath, [...process.execArgv, __filename, phase, file], {
        encoding: 'utf8',
      });
      if (result.error) throw result.error;
      process.stdout.write(result.stdout);
      process.stderr.write(result.stderr);
      assert.equal(result.status, 0, `Falha na etapa ${phase}`);
    }
    console.log('OK: inserção, listagem, busca, edição, exclusão e persistência.');
  } finally {
    if (fs.existsSync(file)) fs.unlinkSync(file);
    fs.rmdirSync(folder);
  }
}
