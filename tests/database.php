<?php
declare(strict_types=1);

// Operates only on the disposable /config volume mounted by migration-test.sh.
$path = '/config/data/grocy.db';
if (!is_file($path)) {
    throw new RuntimeException('Grocy database does not exist');
}
$db = new PDO('sqlite:' . $path, null, null, [
    PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
]);
if ($db->query('PRAGMA integrity_check')->fetchColumn() !== 'ok') {
    throw new RuntimeException('SQLite integrity check failed');
}
$mode = $argv[1] ?? '';
if ($mode === 'seed') {
    $db->beginTransaction();
    $db->exec("INSERT INTO locations (name) VALUES ('Migration test location')");
    $location = (int) $db->lastInsertId();
    $db->exec("INSERT INTO quantity_units (name) VALUES ('Migration test unit')");
    $unit = (int) $db->lastInsertId();
    $insert = $db->prepare('INSERT INTO products
        (name, location_id, qu_id_purchase, qu_id_stock, qu_factor_purchase_to_stock)
        VALUES (?, ?, ?, ?, ?)');
    $insert->execute(['Migration test product', $location, $unit, $unit, 1]);
    $db->commit();
} elseif ($mode === 'verify') {
    $count = $db->query("SELECT COUNT(*) FROM products p
        JOIN locations l ON l.id = p.location_id
        JOIN quantity_units q ON q.id = p.qu_id_stock
        WHERE p.name = 'Migration test product'
          AND l.name = 'Migration test location'
          AND q.name = 'Migration test unit'
          AND p.qu_id_purchase = q.id")->fetchColumn();
    if ((int) $count !== 1) {
        throw new RuntimeException('Seeded product or references were lost');
    }
} else {
    throw new RuntimeException('Expected seed or verify');
}
$version = $db->query('SELECT MAX(migration) FROM migrations WHERE migration < 8000')->fetchColumn();
if ($version === false || $version === null) {
    throw new RuntimeException('No migrations found');
}
echo (int) $version, PHP_EOL;
