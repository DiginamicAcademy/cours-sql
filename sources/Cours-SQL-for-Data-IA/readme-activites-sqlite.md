# Activités — SQLite

Ce document rassemble **uniquement** les parties « 👥 On fait ensemble » et « 🎯 Vous faites » du [Readme.md](./Readme.md), portées sur SQLite, avec une **solution complète et testée** pour chaque exercice « Vous faites ». Même jeu de données que [readme-activites-mysql.md](./readme-activites-mysql.md) et [readme-activites-postgresql.md](./readme-activites-postgresql.md), quand c'est possible — SQLite impose plusieurs limites structurelles qui changent la donne, détaillées ci-dessous.

⚠️ Tout ce script a été **rejoué de bout en bout** sur le conteneur `sqlite` du [docker-compose.yml](./docker-compose.yml) (`alpine/sqlite`, `sqlite3` 3.53.2), sur un fichier de test dédié (pas sur `./sqlite-data/DB_Cours.db`).

Pour rejouer vous-même :

```bash
docker compose up -d
docker exec -it sqlite sqlite3 /data/mon_test.db
```

## Ce que SQLite ne sait PAS faire (ou fait totalement différemment)

| Sujet | MySQL/PostgreSQL | SQLite |
| --- | --- | --- |
| **Procédures stockées** | `CREATE PROCEDURE`/`FUNCTION`, `CALL` | **❌ n'existe pas du tout.** Toute la logique (Notion Bonus II) doit vivre côté application (Python, etc.) |
| **Utilisateurs / rôles / `GRANT`** | `CREATE USER`/`CREATE ROLE`, `GRANT SELECT ...` | **❌ n'existe pas.** SQLite n'a aucune notion d'utilisateur SQL — la sécurité passe par les permissions du **fichier** (OS) et par `PRAGMA query_only` / l'URI `?mode=ro` |
| **Modifier une contrainte existante** (`FOREIGN KEY`, `CHECK`) | `ALTER TABLE ... DROP/ADD CONSTRAINT` | **❌ impossible.** Il faut **recréer la table** (renommer, créer la nouvelle définition, copier les données, supprimer l'ancienne) |
| Foreign keys actives | activées par défaut | **⚠️ désactivées par défaut**, à réactiver avec `PRAGMA foreign_keys = ON;` à **chaque connexion** (non persistant) |
| Renommer une table référencée par une FK | sans impact | **⚠️ piège réel testé** : par défaut, `ALTER TABLE ... RENAME` réécrit silencieusement les FK des *autres* tables qui la référencent vers le nouveau nom temporaire → il faut `PRAGMA legacy_alter_table = ON;` pendant l'opération |
| `EXPLAIN` | `EXPLAIN ANALYZE` (temps réel d'exécution) | `EXPLAIN QUERY PLAN` (plan seul, texte, pas de mesure de temps) |
| Arithmétique décimale | `DECIMAL`/`NUMERIC` exacts | **⚠️ testé : imprécisions flottantes** (`41.489999999999995` au lieu de `41.49`) — SQLite n'a pas de type décimal exact, tout est stocké en `REAL` (IEEE 754) sous l'affinité `NUMERIC`. Toujours `ROUND(x, 2)` à l'affichage |
| `FULL`/`RIGHT JOIN` | natif PostgreSQL, absent MySQL | **✅ natif depuis SQLite 3.39 (2022)** — une des rares fois où SQLite est *en avance* sur MySQL |
| Auto-incrément | `AUTO_INCREMENT` / `IDENTITY` | `INTEGER PRIMARY KEY` (alias du `rowid`, s'auto-incrémente nativement, pas besoin du mot-clé `AUTOINCREMENT`) |
| Perte d'id sur INSERT échoué | oui (MySQL/PostgreSQL) | **testé : non** — `INTEGER PRIMARY KEY` recalcule `MAX(rowid)+1`, pas de compteur de séquence à réinitialiser |
| `LAST_INSERT_ID()` | `LAST_INSERT_ID()` / `RETURNING ... \gset` | `last_insert_rowid()` |
| Décrire une table | `DESCRIBE`/`\d` | `.schema table` (méta-commande **du CLI `sqlite3`**, pas du SQL) |

---

## Notion 1 — 👥 On fait ensemble

```sql
SELECT sqlite_version();
SELECT datetime('now');
```

* Pas de « Vous faites » pour cette notion dans le Readme.

---

## Notion 2 — DDL

### 👥 On fait ensemble

```sql
PRAGMA foreign_keys = ON;   -- ⚠️ à refaire à CHAQUE connexion : ne se persiste pas dans le fichier

CREATE TABLE clients (
    id INTEGER PRIMARY KEY,
    nom TEXT NOT NULL,
    email TEXT NOT NULL UNIQUE,
    ville TEXT,
    inscription TEXT DEFAULT CURRENT_DATE
);

.schema clients
ALTER TABLE clients ADD COLUMN telephone TEXT;
```

* Pas de `CREATE DATABASE` : une base SQLite **est** un fichier, elle existe dès qu'on se connecte dessus.

### 🎯 Vous faites — solution testée

```sql
CREATE TABLE produits (
    id INTEGER PRIMARY KEY,
    nom TEXT NOT NULL,
    prix NUMERIC NOT NULL CHECK (prix >= 0),
    stock INTEGER DEFAULT 0
);

CREATE TABLE commandes (
    id INTEGER PRIMARY KEY,
    client_id INTEGER,
    date_commande TEXT DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (client_id) REFERENCES clients(id)
);

CREATE TABLE lignes_commande (
    commande_id INTEGER NOT NULL,
    produit_id INTEGER NOT NULL,
    quantite INTEGER NOT NULL,
    PRIMARY KEY (commande_id, produit_id),
    FOREIGN KEY (commande_id) REFERENCES commandes(id),
    FOREIGN KEY (produit_id) REFERENCES produits(id)
);

.schema commandes

-- Test de la FK : client_id inexistant -> doit échouer
INSERT INTO commandes (client_id) VALUES (999);
-- → Error: FOREIGN KEY constraint failed ✅ (uniquement si PRAGMA foreign_keys=ON !)

-- ✅ Contrairement à MySQL/PostgreSQL : pas besoin de réinitialiser de compteur.
-- INTEGER PRIMARY KEY (le rowid) recalcule le prochain id à partir des lignes existantes,
-- il ne "consomme" rien sur un INSERT qui échoue. Testé : les prochains id restent 1,2,3...
```

---

## Notion 3 — DML

### 👥 On fait ensemble

```sql
INSERT INTO clients (nom, email, ville) VALUES
('Alice Martin', 'alice@mail.fr', 'Montpellier'),
('Karim Benali', 'karim@mail.fr', 'Lyon'),
('Chloé Dubois', 'chloe@mail.fr', 'Montpellier'),
('Jean Petit',  'jean@mail.fr',  NULL);

SELECT * FROM clients;

SELECT * FROM clients WHERE email = 'jean@mail.fr';
UPDATE clients SET ville = 'Nantes' WHERE email = 'jean@mail.fr';

-- Échec volontaire
INSERT INTO clients (nom, email, ville) VALUES ('Alice Bis', 'alice@mail.fr', 'Paris');
-- → Error: UNIQUE constraint failed: clients.email ✅
```

### 🎯 Vous faites — solution testée

```sql
INSERT INTO produits (nom, prix, stock) VALUES
('Clavier', 29.99, 50),
('Souris', 14.50, 100),
('Écran', 199.00, 15),
('Casque', 49.90, 30),
('Webcam', 39.00, 0),
('Hub USB', 19.90, 3);

INSERT INTO commandes (client_id) VALUES (1); -- commande 1 : Alice
INSERT INTO commandes (client_id) VALUES (2); -- commande 2 : Karim
INSERT INTO commandes (client_id) VALUES (3); -- commande 3 : Chloé
INSERT INTO commandes (client_id) VALUES (1); -- commande 4 : Alice

INSERT INTO lignes_commande (commande_id, produit_id, quantite) VALUES
(1, 1, 1), (1, 2, 2),
(2, 3, 1), (2, 4, 1), (2, 6, 2),
(3, 2, 1), (3, 1, 1),
(4, 3, 1), (4, 6, 1), (4, 4, 1);

-- 3. Promo -10% sur le clavier
UPDATE produits SET prix = ROUND(prix * 0.9, 2) WHERE nom = 'Clavier';
SELECT nom, prix FROM produits WHERE nom = 'Clavier';
-- → 26.99 (identique aux deux autres moteurs, le ROUND() masque ici l'imprécision flottante)

-- 4. Produit jamais commandé
SELECT p.id, p.nom
FROM produits p
LEFT JOIN lignes_commande l ON l.produit_id = p.id
WHERE l.produit_id IS NULL;
-- → 5, Webcam

DELETE FROM produits WHERE id = (
    SELECT id FROM (
        SELECT p.id
        FROM produits p
        LEFT JOIN lignes_commande l ON l.produit_id = p.id
        WHERE l.produit_id IS NULL
    )
);

-- 5. Piège : supprimer un client avec commandes
DELETE FROM clients WHERE email = 'alice@mail.fr';
-- → Error: FOREIGN KEY constraint failed ✅ (RESTRICT/NO ACTION est le comportement par
-- défaut de SQLite quand aucune action ON DELETE n'est précisée — comme MySQL/PostgreSQL —
-- MAIS uniquement si PRAGMA foreign_keys=ON a été rejoué sur cette connexion !)
```

---

## Notion 4 — SELECT

### 👥 On fait ensemble

```sql
SELECT nom, email FROM clients WHERE ville = 'Montpellier';

SELECT nom, prix FROM produits
WHERE prix BETWEEN 20 AND 100
ORDER BY prix DESC;

SELECT nom FROM clients WHERE email LIKE '%.fr' LIMIT 3;

SELECT * FROM clients WHERE ville = NULL;    -- 0 ligne !
SELECT * FROM clients WHERE ville IS NULL;   -- ✅
```

### 🎯 Vous faites — solution testée

```sql
-- 1. Rupture / stock faible
SELECT nom, stock FROM produits WHERE stock < 5 ORDER BY stock ASC;
-- → Hub USB, 3

-- 2. Contient "usb" — LIKE est insensible à la casse pour l'ASCII par défaut sous SQLite
-- (comme MySQL/MariaDB, contrairement à PostgreSQL qui exige ILIKE)
SELECT nom FROM produits WHERE nom LIKE '%usb%';
-- → Hub USB

-- 3. Les 2 plus chers puis 3e/4e
SELECT nom, prix FROM produits ORDER BY prix DESC LIMIT 2;
SELECT nom, prix FROM produits ORDER BY prix DESC LIMIT 2 OFFSET 2;

-- 4. Villes distinctes sans NULL
SELECT DISTINCT ville FROM clients WHERE ville IS NOT NULL;

-- 5. Clients inscrits cette année
SELECT nom, inscription FROM clients WHERE inscription >= '2026-01-01';
```

---

## Notion 5 — Agrégations

### 👥 On fait ensemble

```sql
SELECT ville, COUNT(*) AS nb
FROM clients
GROUP BY ville
ORDER BY nb DESC;

SELECT ROUND(AVG(prix),2) AS prix_moyen,
       MIN(prix) AS mini, MAX(prix) AS maxi
FROM produits;

-- SQLite autorise l'alias dans HAVING, comme MySQL (contrairement à PostgreSQL)
SELECT ville, COUNT(*) AS nb
FROM clients
GROUP BY ville
HAVING nb >= 2;
```

### 🎯 Vous faites — solution testée

```sql
SELECT client_id, COUNT(*) AS nb_commandes
FROM commandes
GROUP BY client_id;

SELECT produit_id, SUM(quantite) AS qte_totale
FROM lignes_commande
GROUP BY produit_id;

SELECT SUM(prix * stock) AS valeur_stock FROM produits;
-- → 7341.2 (identique à MySQL/PostgreSQL, aux zéros de fin d'affichage près)

SELECT l.produit_id, p.nom, SUM(l.quantite) AS qte_totale
FROM lignes_commande l
JOIN produits p ON p.id = l.produit_id
GROUP BY l.produit_id, p.nom
HAVING qte_totale > 2;
-- → Souris (3), Hub USB (3)
```

---

## Notion 6 — Jointures

### 👥 On fait ensemble

```sql
SELECT c.nom, o.date_commande
FROM clients c
INNER JOIN commandes o ON o.client_id = c.id;

SELECT c.nom, p.nom AS produit, l.quantite, o.date_commande
FROM commandes o
INNER JOIN clients c          ON o.client_id  = c.id
INNER JOIN lignes_commande l  ON l.commande_id = o.id
INNER JOIN produits p         ON p.id = l.produit_id
ORDER BY o.date_commande;

SELECT c.nom
FROM clients c
LEFT JOIN commandes o ON o.client_id = c.id
WHERE o.id IS NULL;
-- → Jean Petit
```

### 🎯 Vous faites — solution testée

```sql
-- 1. CA par client
SELECT c.nom, SUM(l.quantite * p.prix) AS ca
FROM clients c
JOIN commandes o        ON o.client_id = c.id
JOIN lignes_commande l  ON l.commande_id = o.id
JOIN produits p         ON p.id = l.produit_id
GROUP BY c.id, c.nom
ORDER BY ca DESC;
-- → Alice Martin 324.79, Karim Benali 288.7, Chloé Dubois 41.489999999999995
-- ⚠️ Chloé : SUM() en arithmétique flottante pure (pas de DECIMAL sous SQLite) —
-- affichez avec ROUND(SUM(...), 2) pour retrouver 41.49 comme les deux autres moteurs.

-- 2. Produits jamais commandés -> 0 ligne (Webcam déjà supprimé en Notion 3)
SELECT p.nom
FROM produits p
LEFT JOIN lignes_commande l ON l.produit_id = p.id
WHERE l.produit_id IS NULL;

-- 3. Par commande : nb de lignes + montant
SELECT o.id AS commande_id, COUNT(*) AS nb_lignes, SUM(l.quantite * p.prix) AS montant
FROM commandes o
JOIN lignes_commande l ON l.commande_id = o.id
JOIN produits p        ON p.id = l.produit_id
GROUP BY o.id
ORDER BY o.id;

-- 4. Top 3 produits par quantité vendue
SELECT p.nom, SUM(l.quantite) AS qte_totale
FROM lignes_commande l
JOIN produits p ON p.id = l.produit_id
GROUP BY p.id, p.nom
ORDER BY qte_totale DESC, p.id ASC
LIMIT 3;

-- 5. Clients ayant commandé ET l'écran ET la souris
SELECT c.nom
FROM clients c
JOIN commandes o        ON o.client_id = c.id
JOIN lignes_commande l  ON l.commande_id = o.id
JOIN produits p         ON p.id = l.produit_id
WHERE p.nom IN ('Écran', 'Souris')
GROUP BY c.id, c.nom
HAVING COUNT(DISTINCT p.nom) = 2;
-- → Alice Martin

-- Bonus : FULL OUTER JOIN — SQLite le supporte nativement depuis la version 3.39 (2022),
-- ce que MySQL/MariaDB ne savent toujours pas faire nativement.
SELECT c.nom, o.id AS commande_id
FROM clients c
FULL OUTER JOIN commandes o ON o.client_id = c.id;
```

---

## Notion 7 — Sous-requêtes & CTE

### 👥 On fait ensemble

```sql
SELECT nom, prix FROM produits
WHERE prix > (SELECT AVG(prix) FROM produits);

SELECT nom FROM clients
WHERE id IN (SELECT DISTINCT client_id FROM commandes);
```

### 🎯 Vous faites — solution testée

```sql
-- 1. Commandes au-dessus du montant moyen des commandes
SELECT o.id, SUM(l.quantite * p.prix) AS montant
FROM commandes o
JOIN lignes_commande l ON l.commande_id = o.id
JOIN produits p        ON p.id = l.produit_id
GROUP BY o.id
HAVING montant > (
    SELECT AVG(sous.montant) FROM (
        SELECT SUM(l2.quantite * p2.prix) AS montant
        FROM commandes o2
        JOIN lignes_commande l2 ON l2.commande_id = o2.id
        JOIN produits p2        ON p2.id = l2.produit_id
        GROUP BY o2.id
    ) AS sous
);
-- → commande 2 (288.7), commande 4 (268.8)

-- 2. CA par client en CTE
WITH ca_client AS (
    SELECT o.client_id, SUM(l.quantite * p.prix) AS ca
    FROM commandes o
    JOIN lignes_commande l ON l.commande_id = o.id
    JOIN produits p        ON p.id = l.produit_id
    GROUP BY o.client_id
)
SELECT c.nom, ca_client.ca
FROM ca_client JOIN clients c ON c.id = ca_client.client_id
ORDER BY ca_client.ca DESC;

-- 3. Deux CTE enchaînées
WITH ca_client AS (
    SELECT o.client_id, SUM(l.quantite * p.prix) AS ca
    FROM commandes o
    JOIN lignes_commande l ON l.commande_id = o.id
    JOIN produits p        ON p.id = l.produit_id
    GROUP BY o.client_id
),
top_clients AS (
    SELECT client_id, ca FROM ca_client
    WHERE ca > (SELECT AVG(ca) FROM ca_client)
)
SELECT c.nom, t.ca
FROM top_clients t JOIN clients c ON c.id = t.client_id;
-- → Alice Martin (324.79), Karim Benali (288.7)
```

---

## Notion 8 — Vues, index, EXPLAIN

⚠️ SQLite n'a pas `EXPLAIN ANALYZE` : seulement `EXPLAIN QUERY PLAN`, qui montre le plan (SCAN vs SEARCH USING INDEX) mais **sans mesure de temps réel**. Le volume de test est réduit à 100 000 lignes (au lieu de 500 000) : au-delà, la génération via CTE récursive dans un moteur embarqué single-thread devient nettement plus lente que sur un vrai serveur.

### 👥 On fait ensemble

```sql
CREATE TABLE mesures AS
WITH RECURSIVE seq(id) AS (
    SELECT 1
    UNION ALL
    SELECT id + 1 FROM seq WHERE id < 100000
)
SELECT id,
       CAST(ABS(RANDOM()) % 1000 AS INTEGER) AS capteur,
       (ABS(RANDOM()) % 1000000) / 25000.0 AS temperature
FROM seq;

EXPLAIN QUERY PLAN SELECT * FROM mesures WHERE capteur = 42;
-- → SCAN mesures (scan complet)

CREATE INDEX idx_mesures_capteur ON mesures(capteur);

EXPLAIN QUERY PLAN SELECT * FROM mesures WHERE capteur = 42;
-- → SEARCH mesures USING INDEX idx_mesures_capteur (capteur=?) 🎉
```

### 🎯 Vous faites — solution testée

```sql
-- 1. Vue v_stock_faible
CREATE VIEW v_stock_faible AS
SELECT id, nom, stock FROM produits WHERE stock < 5;

SELECT * FROM v_stock_faible;
-- → Hub USB, stock 3

-- 2. Index sur temperature
EXPLAIN QUERY PLAN SELECT COUNT(*) FROM mesures WHERE temperature > 39.5;
-- → SCAN mesures

CREATE INDEX idx_mesures_temperature ON mesures(temperature);

EXPLAIN QUERY PLAN SELECT COUNT(*) FROM mesures WHERE temperature > 39.5;
-- → SEARCH mesures USING COVERING INDEX idx_mesures_temperature (temperature>?) 🎉
-- "COVERING" : l'index contient déjà tout ce dont le COUNT(*) a besoin, pas besoin de
-- retourner lire la table — un niveau d'optimisation que ni MySQL ni PostgreSQL n'affichent
-- aussi explicitement dans leur plan.

-- 3. EXPLAIN d'une requête avec JOIN
EXPLAIN QUERY PLAN
SELECT c.nom, SUM(l.quantite * p.prix) AS ca
FROM clients c
JOIN commandes o        ON o.client_id = c.id
JOIN lignes_commande l  ON l.commande_id = o.id
JOIN produits p         ON p.id = l.produit_id
GROUP BY c.id, c.nom;
-- → SCAN l, puis SEARCH o/c/p USING INTEGER PRIMARY KEY (rowid=?) : les jointures sur clé
-- primaire entière passent directement par le rowid, sans structure d'index séparée.

-- 4. Même réponse que sur les deux autres moteurs (coût d'écriture + espace disque).
```

---

## Notion 9 — Transactions & ACID

### 👥 On fait ensemble

```sql
BEGIN;
UPDATE produits SET stock = stock - 2 WHERE nom = 'Clavier';
SELECT stock FROM produits WHERE nom = 'Clavier';   -- 48
ROLLBACK;
SELECT stock FROM produits WHERE nom = 'Clavier';   -- 50, revenu à l'état initial
```

### 🎯 Vous faites — solution testée

```sql
-- 1. Transaction "passer une commande" — last_insert_rowid() remplace LAST_INSERT_ID()/RETURNING
BEGIN;
INSERT INTO commandes (client_id) VALUES (4);
INSERT INTO lignes_commande (commande_id, produit_id, quantite) VALUES (last_insert_rowid(), 1, 1);
UPDATE produits SET stock = stock - 1 WHERE id = 1;
COMMIT;

SELECT stock FROM produits WHERE id = 1;
-- → 49

-- 2. Rejouer avec un produit inexistant au milieu
-- Comme MySQL (et contrairement à PostgreSQL) : la transaction n'est PAS "avortée" en bloc,
-- une erreur sur une commande n'empêche pas d'en tenter d'autres avant le ROLLBACK.
SELECT COUNT(*) AS nb_commandes_avant FROM commandes;

BEGIN;
INSERT INTO commandes (client_id) VALUES (4);
INSERT INTO lignes_commande (commande_id, produit_id, quantite) VALUES (last_insert_rowid(), 1, 1);
INSERT INTO lignes_commande (commande_id, produit_id, quantite) VALUES (last_insert_rowid(), 9999, 1);
-- → Error: FOREIGN KEY constraint failed
ROLLBACK;

SELECT COUNT(*) AS nb_commandes_apres FROM commandes;
-- → identique à "avant" ✅

-- 3. CHECK (stock >= 0)
-- ⚠️ Impossible d'ADD une contrainte sur une table existante sous SQLite (ALTER TABLE ne
-- sait que RENAME TABLE/COLUMN et ADD/DROP COLUMN) : il FAUT recréer la table.
-- On supprime/recrée aussi les objets qui en dépendent (ici la vue v_stock_faible) : sinon
-- ALTER TABLE RENAME réécrit sa définition vers "produits_old", qui disparaît juste après
-- -> vue cassée ("no such table: main.produits_old"), testé et confirmé en isolant le cas.
DROP VIEW v_stock_faible;

PRAGMA foreign_keys = OFF;
PRAGMA legacy_alter_table = ON;
BEGIN;
ALTER TABLE produits RENAME TO produits_old;
CREATE TABLE produits (
    id INTEGER PRIMARY KEY,
    nom TEXT NOT NULL,
    prix NUMERIC NOT NULL CHECK (prix >= 0),
    stock INTEGER DEFAULT 0 CHECK (stock >= 0)
);
INSERT INTO produits SELECT * FROM produits_old;
DROP TABLE produits_old;
COMMIT;
PRAGMA legacy_alter_table = OFF;
PRAGMA foreign_keys = ON;

CREATE VIEW v_stock_faible AS
SELECT id, nom, stock FROM produits WHERE stock < 5;

UPDATE produits SET stock = stock - 1000 WHERE nom = 'Hub USB';
-- → Error: CHECK constraint failed: stock >= 0 ✅
SELECT nom, stock FROM produits WHERE nom = 'Hub USB'; -- inchangé (3)

-- 4. Un virement bancaire : même raisonnement que sur les deux autres moteurs.
```

---

## Notion 10 — MySQL/MariaDB vs PostgreSQL vs SQLite

### 👥 On fait ensemble / 🎯 Vous faites

* Cette notion compare MySQL et PostgreSQL dans le Readme ; SQLite s'ajoute comme **troisième point de comparaison**, avec des écarts plus profonds que les deux autres entre eux (voir le tableau en tête de ce document) :
  * pas de moteur serveur, pas d'utilisateurs, pas de procédures stockées ;
  * un typage dynamique (affinité de colonne) au lieu d'un typage statique strict ;
  * une seule connexion en écriture à la fois (verrouillage fichier) — pas de vraie concurrence multi-utilisateurs comme MySQL/PostgreSQL.
* Portage : ce document **est** le portage de `seed.sql` vers SQLite. Les 5 requêtes de la Notion 6 donnent les **mêmes montants** que sur MySQL/PostgreSQL (aux imprécisions flottantes near-zéro près, cf. Chloé 41.489999999999995 ≈ 41.49).

---

## Notion Bonus — `ON DELETE` / `ON UPDATE`

⚠️ Ici, SQLite est **le plus éloigné** des deux autres moteurs : impossible de faire un simple `ALTER TABLE ... DROP/ADD FOREIGN KEY`. La seule méthode officiellement supportée est de **recréer la table** avec la nouvelle définition de FK (renommer l'ancienne, créer la nouvelle, copier les données, supprimer l'ancienne).

### 👥 On fait ensemble

```sql
.schema lignes_commande

-- 1. Passer lignes_commande en cascade (recréation complète de la table)
PRAGMA foreign_keys = OFF;
PRAGMA legacy_alter_table = ON;
BEGIN;
ALTER TABLE lignes_commande RENAME TO lignes_commande_old;
CREATE TABLE lignes_commande (
    commande_id INTEGER NOT NULL,
    produit_id INTEGER NOT NULL,
    quantite INTEGER NOT NULL,
    PRIMARY KEY (commande_id, produit_id),
    FOREIGN KEY (commande_id) REFERENCES commandes(id) ON DELETE CASCADE,
    FOREIGN KEY (produit_id) REFERENCES produits(id)
);
INSERT INTO lignes_commande SELECT * FROM lignes_commande_old;
DROP TABLE lignes_commande_old;
COMMIT;
PRAGMA legacy_alter_table = OFF;
PRAGMA foreign_keys = ON;

-- 2. Tester la cascade sous transaction
BEGIN;
SELECT COUNT(*) FROM lignes_commande;              -- 11
DELETE FROM commandes WHERE id = 2;
SELECT COUNT(*) FROM lignes_commande;              -- 8
SELECT * FROM lignes_commande WHERE commande_id = 2;  -- 0 ligne
ROLLBACK;
SELECT COUNT(*) FROM lignes_commande;              -- 11, tout est revenu ✅

-- 3. Démo SET NULL sur commandes (même méthode : recréer)
PRAGMA foreign_keys = OFF;
PRAGMA legacy_alter_table = ON;
BEGIN;
ALTER TABLE commandes RENAME TO commandes_old;
CREATE TABLE commandes (
    id INTEGER PRIMARY KEY,
    client_id INTEGER,
    date_commande TEXT DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (client_id) REFERENCES clients(id) ON DELETE SET NULL
);
INSERT INTO commandes SELECT * FROM commandes_old;
DROP TABLE commandes_old;
COMMIT;
PRAGMA legacy_alter_table = OFF;
PRAGMA foreign_keys = ON;

BEGIN;
DELETE FROM clients WHERE email = 'karim@mail.fr';
SELECT id, client_id FROM commandes;   -- commande de Karim : client_id = NULL
ROLLBACK;
```

> ⚠️ **Piège testé et corrigé** : sans `PRAGMA legacy_alter_table = ON` pendant le `RENAME`,
> SQLite réécrit silencieusement la définition de `lignes_commande.commande_id` (ou de
> `commandes.client_id`) vers le nom temporaire `..._old`. La table renommée ne fait donc
> plus jamais partie de la relation vérifiée par la suite : testé en isolation, la cascade
> à deux étages ci-dessous restait bloquée à **11 lignes au lieu de 9** tant que ce
> `PRAGMA` n'était pas posé — un bug silencieux, sans le moindre message d'erreur.

### 🎯 Vous faites — solution testée

```sql
-- 1. Cartographie des FK : déjà posé ci-dessus (client_id SET NULL, commande_id CASCADE).
-- produit_id reste au comportement par défaut de SQLite (NO ACTION, équivalent à RESTRICT
-- tant que la FK est vérifiée) — pas besoin de le recréer pour le rendre "explicite" :
-- SQLite ne permet de toute façon pas d'ajouter ON DELETE RESTRICT après coup sans recréer,
-- et NO ACTION suffit déjà à bloquer la suppression (testé Notion 3, exercice 5).

-- 2. Cascade à deux étages (temporaire)
PRAGMA foreign_keys = OFF;
PRAGMA legacy_alter_table = ON;
BEGIN;
ALTER TABLE commandes RENAME TO commandes_old;
CREATE TABLE commandes (
    id INTEGER PRIMARY KEY,
    client_id INTEGER,
    date_commande TEXT DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (client_id) REFERENCES clients(id) ON DELETE CASCADE
);
INSERT INTO commandes SELECT * FROM commandes_old;
DROP TABLE commandes_old;
COMMIT;
PRAGMA legacy_alter_table = OFF;
PRAGMA foreign_keys = ON;

SELECT (SELECT COUNT(*) FROM clients)         AS nb_clients_avant,
       (SELECT COUNT(*) FROM commandes)       AS nb_commandes_avant,
       (SELECT COUNT(*) FROM lignes_commande) AS nb_lignes_avant;
-- → 4, 5, 11

BEGIN;
DELETE FROM clients WHERE email = 'chloe@mail.fr';
SELECT (SELECT COUNT(*) FROM clients)         AS nb_clients_apres,
       (SELECT COUNT(*) FROM commandes)       AS nb_commandes_apres,
       (SELECT COUNT(*) FROM lignes_commande) AS nb_lignes_apres;
-- → 3, 4, 9 : un seul DELETE a vidé trois tables ✅ (cascade à deux étages confirmée)
ROLLBACK;

PRAGMA foreign_keys = OFF;
PRAGMA legacy_alter_table = ON;
BEGIN;
ALTER TABLE commandes RENAME TO commandes_old;
CREATE TABLE commandes (
    id INTEGER PRIMARY KEY,
    client_id INTEGER,
    date_commande TEXT DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (client_id) REFERENCES clients(id) ON DELETE SET NULL
);
INSERT INTO commandes SELECT * FROM commandes_old;
DROP TABLE commandes_old;
COMMIT;
PRAGMA legacy_alter_table = OFF;
PRAGMA foreign_keys = ON;

-- 3. LE piège SQLite (celui-là même annoncé par les deux autres documents !) :
-- sans PRAGMA foreign_keys=ON, les FK — et donc les cascades — sont silencieusement ignorées.
PRAGMA foreign_keys = OFF;

CREATE TABLE demo_parent (id INTEGER PRIMARY KEY, nom TEXT);
CREATE TABLE demo_enfant (
    id INTEGER PRIMARY KEY,
    parent_id INTEGER,
    FOREIGN KEY (parent_id) REFERENCES demo_parent(id) ON DELETE CASCADE
);
INSERT INTO demo_parent VALUES (1, 'Parent test');
INSERT INTO demo_enfant VALUES (1, 1);

DELETE FROM demo_parent WHERE id = 1;
-- → AUCUNE erreur, mais l'enfant devient orphelin (pas de cascade) !
SELECT * FROM demo_enfant;
-- → 1 ligne : id=1, parent_id=1 — qui ne pointe plus vers rien. Testé et confirmé.

DELETE FROM demo_enfant;
INSERT INTO demo_parent VALUES (1, 'Parent test');
INSERT INTO demo_enfant VALUES (1, 1);

PRAGMA foreign_keys = ON;
DELETE FROM demo_parent WHERE id = 1;
-- → Avec le PRAGMA activé : la cascade fonctionne, l'enfant est bien supprimé
SELECT * FROM demo_enfant;   -- 0 ligne ✅

DROP TABLE demo_parent;
DROP TABLE demo_enfant;

-- Conclusion pratique : dans un vrai projet (Python, etc.), activez foreign_keys=ON
-- juste après OUVERTURE de CHAQUE connexion SQLite — un ORM comme SQLAlchemy le fait
-- pour vous via un event listener, mais un script sqlite3 brut ne le fait JAMAIS seul.

-- 4. SAVEPOINT : fonctionne à l'identique des deux autres moteurs
CREATE TABLE commandes_en_erreur (
    id INTEGER PRIMARY KEY,
    client_id INTEGER,
    motif TEXT,
    survenue_le TEXT DEFAULT CURRENT_TIMESTAMP
);

BEGIN;
INSERT INTO commandes (client_id) VALUES (2);
SAVEPOINT apres_commande;
INSERT INTO lignes_commande (commande_id, produit_id, quantite) VALUES (last_insert_rowid(), 9999, 1);
-- → Error: FOREIGN KEY constraint failed
ROLLBACK TO SAVEPOINT apres_commande;
INSERT INTO commandes_en_erreur (client_id, motif) VALUES (2, 'Produit 9999 inexistant');
COMMIT;

SELECT * FROM commandes ORDER BY id DESC LIMIT 1;   -- la commande existe
SELECT * FROM commandes_en_erreur;                   -- 1 ligne de traçabilité

-- 5. Portage : sans objet, ce document EST déjà la version SQLite.

-- 6. Débat : identique aux deux autres moteurs — jamais de CASCADE en écriture libre
-- pour un agent IA sans approval gate humain.
```

---

## Notion Bonus II — Procédures stockées

### ❌ Impossible tel quel sous SQLite

SQLite **n'a aucune notion de procédure ou fonction stockée définissable en SQL** (pas de `CREATE PROCEDURE`, pas de `CREATE FUNCTION`, pas de `CALL`, pas de `DELIMITER`, pas de `PL/pgSQL` ni équivalent). Les seules « fonctions » extensibles sont des fonctions utilisateur écrites dans un **langage hôte** (C, ou Python via `sqlite3.Connection.create_function()`), chargées à la connexion — ce n'est plus du SQL portable, et hors du périmètre de ce TP.

**Conséquence directe et volontairement assumée par ce cours** (voir le Readme, Notion Bonus II, théorie : *« SQLite n'a pas de procédures : la logique reste côté application (Python). C'est un critère de choix de SGBD ! »*) : toute la logique métier (`restocker`, `valeur_stock`, `passer_commande`, `archiver_client`, `stats_client`...) doit être écrite **côté application**, sous forme d'une suite d'instructions SQL classiques exécutées dans une transaction — exactement ce que fait déjà la Notion 9, exercice 1, de ce document.

### Ce qui reste testable : l'équivalent « côté application »

```sql
-- Équivalent de restocker(1, 50) : une suite d'instructions, pas une procédure nommée
BEGIN;
UPDATE produits SET stock = stock + 50 WHERE id = 1;
COMMIT;
SELECT stock FROM produits WHERE id = 1;

-- Équivalent de valeur_stock() : une simple requête, pas de paramètre OUT à récupérer
SELECT SUM(prix * stock) AS valeur_stock FROM produits;

-- Équivalent de archiver_client(3) : un UPDATE direct (|| remplace CONCAT())
UPDATE clients
SET ville = '--archivé--',
    email = 'archive_' || id || '@nulle.part'
WHERE id = 3;
SELECT * FROM clients WHERE id = 3;

-- "Client inconnu" : à vérifier AVANT dans le code applicatif (SELECT + test en Python),
-- SQLite n'a pas de SIGNAL/RAISE EXCEPTION utilisable en SQL pur hors trigger.
```

* Vérifié : le `||` fonctionne comme opérateur de concaténation (identique à PostgreSQL, alors que MySQL utilise plutôt `CONCAT()`).
* Une piste plus proche d'une "procédure" existe : les **triggers** (`CREATE TRIGGER ... BEFORE/AFTER INSERT/UPDATE/DELETE`), qui exécutent du SQL automatiquement sur un événement — mais ce n'est pas un équivalent direct d'un appel `CALL proc(...)` paramétré à la demande, et sort du périmètre de cet exercice.
* Exercice 5 (sécurité, utilisateur `EXECUTE`-only) : **également impossible**, voir section suivante.

---

## Tabularis + Claude — 👥 On fait ensemble / 🎯 Vous faites

* Configuration Tabularis / Claude Desktop : identique quel que soit le moteur, non testable en ligne de commande.
* **Utilisateur lecture seule : impossible au sens SQL** (pas de `CREATE USER`/`GRANT` sous SQLite). L'équivalent testé, à deux niveaux :

```sql
-- Niveau connexion : bloque toute écriture pour la session en cours
PRAGMA query_only = ON;
UPDATE produits SET stock = 999 WHERE id = 1;
-- → Error: attempt to write a readonly database ✅ (testé et confirmé)
PRAGMA query_only = OFF;
```

```bash
# Niveau fichier (le plus proche d'un vrai utilisateur read-only, car impossible à contourner
# depuis le code applicatif contrairement au PRAGMA ci-dessus qui peut être redésactivé) :
sqlite3 "file:/data/DB_Cours.db?mode=ro" "SELECT * FROM clients;"   # ouverture en lecture seule
chmod 444 /data/DB_Cours.db                                         # lecture seule au niveau OS
```

* Débat : sur une base de production SQLite, la seule vraie garantie « lecture seule » pour
  un agent IA est le **fichier lui-même en lecture seule** (`chmod` + URI `?mode=ro`) — un
  `PRAGMA query_only` peut toujours être redésactivé par la même connexion qui l'a posé,
  ce n'est donc **pas** une barrière de sécurité pour un agent qui contrôle sa propre session.
