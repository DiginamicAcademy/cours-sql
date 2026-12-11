# Activités — PostgreSQL

Ce document rassemble **uniquement** les parties « 👥 On fait ensemble » et « 🎯 Vous faites » du [Readme.md](./Readme.md), portées sur PostgreSQL, avec une **solution complète et testée** pour chaque exercice « Vous faites ». Même jeu de données que [readme-activites-mysql.md](./readme-activites-mysql.md), pour pouvoir comparer les résultats moteur à moteur (Notion 10).

⚠️ Tout ce script a été **rejoué de bout en bout** sur le conteneur `postgres` du [docker-compose.yml](./docker-compose.yml) (`postgres:16-alpine`).

Pour rejouer vous-même :

```bash
docker compose up -d
docker exec -it postgres psql -U user -d postgres
```

## Différences majeures avec MySQL/MariaDB rencontrées dans ce TP

| Sujet | MySQL/MariaDB | PostgreSQL |
| --- | --- | --- |
| Auto-incrément | `AUTO_INCREMENT` | `GENERATED ALWAYS AS IDENTITY` |
| Décrire une table | `DESCRIBE table;` / `SHOW CREATE TABLE table;` | `\d table` / `\d+ table` (méta-commande **psql**, pas du SQL) |
| Date+heure | `DATETIME` | `TIMESTAMP` |
| `LIKE` sensible à la casse | insensible par défaut (collation `*_ci`) | **sensible** à la casse par défaut → utiliser `ILIKE` |
| Alias dans `HAVING` | autorisé (`HAVING nb >= 2`) | **refusé** → répéter l'expression (`HAVING COUNT(*) >= 2`) |
| Récupérer l'id inséré | `LAST_INSERT_ID()` + variable `@x` | `INSERT ... RETURNING id` + méta-commande `\gset` (ou `currval()`) |
| Erreur dans une transaction | la transaction reste utilisable après une erreur | **toute la transaction est "avortée"** dès la 1ère erreur : plus aucune commande n'est acceptée avant `ROLLBACK` (ou `ROLLBACK TO SAVEPOINT`) |
| `FULL OUTER JOIN` | ❌ (contournement `UNION`) | ✅ natif |
| Procédures | `DELIMITER $$` obligatoire, `SIGNAL`, `DECLARE EXIT HANDLER` | pas de `DELIMITER` (dollar-quoting `$$...$$`), `RAISE EXCEPTION`, la propagation de l'exception annule tout automatiquement |
| Paramètres procédure | `IN`/`OUT`/`INOUT` classiques | `OUT`/`INOUT` supportés (PG 14+) mais **une simple lecture** (pas d'écriture) est plus idiomatique en `FUNCTION` |
| Appliquer des privilèges | `FLUSH PRIVILEGES;` après un `GRANT` | inutile : un `GRANT` s'applique immédiatement |
| Utilisateur/rôle | `CREATE USER ... IDENTIFIED BY` | `CREATE ROLE ... LOGIN PASSWORD` (`CREATE USER` existe aussi, c'est un synonyme) |
| Perte d'un `AUTO_INCREMENT`/`IDENTITY` sur INSERT échoué | oui (InnoDB) | oui aussi (séquence) — même piège testé sur les deux moteurs |

---

## Notion 1 — 👥 On fait ensemble

```sql
SELECT datname FROM pg_database;
SELECT version();
SELECT now();
```

* Pas de « Vous faites » pour cette notion dans le Readme.

---

## Notion 2 — DDL

### 👥 On fait ensemble

```sql
CREATE DATABASE boutique;
\c boutique

CREATE TABLE clients (
    id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nom VARCHAR(100) NOT NULL,
    email VARCHAR(150) NOT NULL UNIQUE,
    ville VARCHAR(80),
    inscription DATE DEFAULT CURRENT_DATE
);

\d clients
ALTER TABLE clients ADD COLUMN telephone VARCHAR(20);
```

* Pas de `CREATE DATABASE ... CHARACTER SET` : PostgreSQL fixe l'encodage à la création du **cluster** (`initdb`), pas base par base (sauf `CREATE DATABASE ... ENCODING`).
* Pas de `root` à créer côté PostgreSQL dans ce TP : l'utilisateur `user` du `docker-compose.yml` a déjà les droits nécessaires sur sa base.

### 🎯 Vous faites — solution testée

```sql
CREATE TABLE produits (
    id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nom VARCHAR(100) NOT NULL,
    prix NUMERIC(10,2) NOT NULL CHECK (prix >= 0),
    stock INT DEFAULT 0
);

CREATE TABLE commandes (
    id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    client_id INT,   -- nullable : nécessaire pour le ON DELETE SET NULL de la Notion Bonus
    date_commande TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_cmd_client FOREIGN KEY (client_id) REFERENCES clients(id)
);

CREATE TABLE lignes_commande (
    commande_id INT NOT NULL,
    produit_id INT NOT NULL,
    quantite INT NOT NULL,
    PRIMARY KEY (commande_id, produit_id),
    CONSTRAINT fk_lc_commande FOREIGN KEY (commande_id) REFERENCES commandes(id),
    CONSTRAINT fk_lc_produit  FOREIGN KEY (produit_id) REFERENCES produits(id)
);

\d commandes

-- Test de la FK : client_id inexistant -> doit échouer
INSERT INTO commandes (client_id) VALUES (999);
-- → ERROR: insert or update on table "commandes" violates foreign key constraint "fk_cmd_client"
-- DETAIL: Key (client_id)=(999) is not present in table "clients". ✅ (attendu)

-- ⚠️ Comme sous MySQL, PostgreSQL consomme quand même une valeur de séquence sur un
-- INSERT échoué. On la remet à 1 pour garder des id prévisibles dans la suite du TP.
ALTER SEQUENCE commandes_id_seq RESTART WITH 1;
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
-- → ERROR: duplicate key value violates unique constraint "clients_email_key" ✅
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
-- → 26.99 (identique à MySQL)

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
    ) AS jamais_commande
);

-- 5. Piège : supprimer un client qui a des commandes
DELETE FROM clients WHERE email = 'alice@mail.fr';
-- → ERROR: update or delete on table "clients" violates foreign key constraint
-- "fk_cmd_client" on table "commandes"
-- DETAIL: Key (id)=(1) is still referenced from table "commandes". ✅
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

-- 2. Contient "usb" — ⚠️ LIKE est SENSIBLE à la casse sous PostgreSQL : "USB" ≠ "usb" avec LIKE.
-- Il faut ILIKE pour reproduire le comportement (insensible) par défaut de MySQL/MariaDB.
SELECT nom FROM produits WHERE nom ILIKE '%usb%';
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

-- ⚠️ Contrairement à MySQL, un alias du SELECT n'est PAS utilisable dans HAVING :
-- il faut répéter l'expression d'agrégation.
SELECT ville, COUNT(*) AS nb
FROM clients
GROUP BY ville
HAVING COUNT(*) >= 2;   -- "HAVING nb >= 2" échouerait : "column nb does not exist"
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
-- → 7341.20 (identique à MySQL)

SELECT l.produit_id, p.nom, SUM(l.quantite) AS qte_totale
FROM lignes_commande l
JOIN produits p ON p.id = l.produit_id
GROUP BY l.produit_id, p.nom
HAVING SUM(l.quantite) > 2;   -- pas "HAVING qte_totale > 2"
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
-- → Alice Martin 324.79, Karim Benali 288.70, Chloé Dubois 41.49
-- Identique au centime près à readme-activites-mysql.md ✅ (Notion 10, exercice 2)

-- 2. Produits jamais commandés -> 0 ligne (le seul, Webcam, a été supprimé en Notion 3)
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

-- Bonus : ce que MySQL ne sait PAS faire nativement (Notion 10) — FULL OUTER JOIN :
SELECT c.nom, o.id AS commande_id
FROM clients c
FULL OUTER JOIN commandes o ON o.client_id = c.id;
-- → tous les clients (même Jean, sans commande, commande_id = NULL)
--   ET toutes les commandes (aucune orpheline ici, mais le mécanisme est natif en PG)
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
HAVING SUM(l.quantite * p.prix) > (
    SELECT AVG(sous.montant) FROM (
        SELECT SUM(l2.quantite * p2.prix) AS montant
        FROM commandes o2
        JOIN lignes_commande l2 ON l2.commande_id = o2.id
        JOIN produits p2        ON p2.id = l2.produit_id
        GROUP BY o2.id
    ) AS sous
);
-- → commande 2 (288.70), commande 4 (268.80)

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
-- → Alice Martin (324.79), Karim Benali (288.70)
```

---

## Notion 8 — Vues, index, EXPLAIN

PostgreSQL a `EXPLAIN ANALYZE` **nativement** (pas de divergence ici, contrairement à MariaDB — voir [readme-activites-mysql.md](./readme-activites-mysql.md)). Pas non plus de limite de récursion à relever pour la CTE récursive : `generate_series` fait le travail en une seule expression.

### 👥 On fait ensemble

```sql
CREATE TABLE mesures AS
SELECT g AS id, (random()*1000)::int AS capteur, random()*40 AS temperature
FROM generate_series(1, 500000) g;

EXPLAIN ANALYZE SELECT * FROM mesures WHERE capteur = 42;
-- → Seq Scan (parallélisé : "Parallel Seq Scan" avec 2 workers dans notre test)

CREATE INDEX idx_mesures_capteur ON mesures(capteur);

EXPLAIN ANALYZE SELECT * FROM mesures WHERE capteur = 42;
-- → Bitmap Heap Scan + Bitmap Index Scan sur idx_mesures_capteur 🎉
```

### 🎯 Vous faites — solution testée

```sql
-- 1. Vue v_stock_faible
CREATE VIEW v_stock_faible AS
SELECT id, nom, stock FROM produits WHERE stock < 5;

SELECT * FROM v_stock_faible;
-- → Hub USB, stock 3

-- 2. Index sur temperature
EXPLAIN ANALYZE SELECT COUNT(*) FROM mesures WHERE temperature > 39.5;
-- → Parallel Seq Scan, ~246 864 lignes filtrées (~500 000 * (40-39.5)/40 ≈ cohérent)

CREATE INDEX idx_mesures_temperature ON mesures(temperature);

EXPLAIN ANALYZE SELECT COUNT(*) FROM mesures WHERE temperature > 39.5;
-- → Le planificateur choisit ICI de garder un Parallel Seq Scan malgré l'index :
-- avec ~1,25 % de lignes filtrées à COMPTER (pas à LIRE une par une), un scan complet
-- parallélisé reste moins cher qu'un accès par index — bon exemple pour discuter du fait
-- qu'un index n'est pas automatiquement utilisé, le planner choisit le plan le moins coûteux.

-- 3. EXPLAIN d'une requête avec JOIN
EXPLAIN ANALYZE SELECT c.nom, SUM(l.quantite * p.prix) AS ca
FROM clients c
JOIN commandes o        ON o.client_id = c.id
JOIN lignes_commande l  ON l.commande_id = o.id
JOIN produits p         ON p.id = l.produit_id
GROUP BY c.id, c.nom;
-- → HashAggregate au-dessus de 3 Hash Join en cascade, Seq Scan sur chaque petite table
-- (aucun index nécessaire : les tables ne font que quelques lignes)

-- 4. Pourquoi ne pas indexer toutes les colonnes ? Même réponse que côté MySQL (coût
-- d'écriture + espace disque), avec en prime la preuve ci-dessus : PostgreSQL peut choisir
-- d'IGNORER un index existant si le planner estime qu'un scan complet est plus rapide.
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
-- 1. Transaction "passer une commande" (Jean Petit commande 1 clavier)
-- On utilise RETURNING ... \gset (méta-commande psql) : PostgreSQL n'a pas
-- l'équivalent de LAST_INSERT_ID()/@variable de MySQL.
BEGIN;
INSERT INTO commandes (client_id) VALUES (4) RETURNING id AS cmd_id \gset
INSERT INTO lignes_commande (commande_id, produit_id, quantite) VALUES (:cmd_id, 1, 1);
UPDATE produits SET stock = stock - 1 WHERE id = 1;
COMMIT;

SELECT stock FROM produits WHERE id = 1;
-- → 49

-- 2. Rejouer avec un produit inexistant au milieu
-- ⚠️ Différence clé avec MySQL : dès que la ligne 9999 échoue, TOUTE la transaction est
-- "avortée" — toute nouvelle commande (hors ROLLBACK) renverrait :
-- "current transaction is aborted, commands ignored until end of transaction block"
SELECT COUNT(*) AS nb_commandes_avant FROM commandes;

BEGIN;
INSERT INTO commandes (client_id) VALUES (4) RETURNING id AS cmd_ko \gset
INSERT INTO lignes_commande (commande_id, produit_id, quantite) VALUES (:cmd_ko, 1, 1);
INSERT INTO lignes_commande (commande_id, produit_id, quantite) VALUES (:cmd_ko, 9999, 1);
-- → ERROR: insert or update on table "lignes_commande" violates foreign key constraint "fk_lc_produit"
ROLLBACK;

SELECT COUNT(*) AS nb_commandes_apres FROM commandes;
-- → identique à "avant" ✅

-- 3. CHECK (stock >= 0)
ALTER TABLE produits ADD CONSTRAINT chk_stock_positif CHECK (stock >= 0);

UPDATE produits SET stock = stock - 1000 WHERE nom = 'Hub USB';
-- → ERROR: new row for relation "produits" violates check constraint "chk_stock_positif"
-- DETAIL: Failing row contains (6, Hub USB, 19.90, -997). ✅
SELECT nom, stock FROM produits WHERE nom = 'Hub USB'; -- inchangé (3)

-- 4. Même raisonnement que côté MySQL : un virement bancaire = deux écritures qui doivent
-- réussir ou échouer ENSEMBLE, exactement comme "décrémenter le stock" + "créer la ligne".
```

---

## Notion 10 — MySQL/MariaDB vs PostgreSQL

### 👥 On fait ensemble / 🎯 Vous faites

* Ce document **est** le portage demandé par l'exercice 1 (« Portez tout votre `seed.sql` vers PostgreSQL ») — voir tableau de différences en tête de fichier.
* Exercice 2 (mêmes résultats sur les 5 requêtes de la Notion 6) : **vérifié** — CA par client identique au centime près sur les deux moteurs (Alice 324.79, Karim 288.70, Chloé 41.49).
* Exercice 3 (une requête qui passe sur PostgreSQL mais pas sur MySQL) : le `FULL OUTER JOIN` ci-dessus (Notion 6, bonus) — son contournement MySQL est documenté dans [readme-activites-mysql.md](./readme-activites-mysql.md#notion-10--mysqlmariadb-vs-postgresql).
* Exercice 4 (tableau récap) : voir le tableau de différences en tête de ce document, complété en le lisant en miroir avec celui de `readme-activites-mysql.md`.

---

## Notion Bonus — `ON DELETE` / `ON UPDATE`

### 👥 On fait ensemble

```sql
\d lignes_commande

ALTER TABLE lignes_commande DROP CONSTRAINT fk_lc_commande;
ALTER TABLE lignes_commande
    ADD CONSTRAINT fk_lc_commande
    FOREIGN KEY (commande_id) REFERENCES commandes(id)
    ON DELETE CASCADE;

BEGIN;
SELECT COUNT(*) FROM lignes_commande;              -- 11
DELETE FROM commandes WHERE id = 2;
SELECT COUNT(*) FROM lignes_commande;              -- 8
SELECT * FROM lignes_commande WHERE commande_id = 2;  -- 0 ligne
ROLLBACK;
SELECT COUNT(*) FROM lignes_commande;              -- 11, tout est revenu ✅

ALTER TABLE commandes DROP CONSTRAINT fk_cmd_client;
ALTER TABLE commandes
    ADD CONSTRAINT fk_cmd_client
    FOREIGN KEY (client_id) REFERENCES clients(id)
    ON DELETE SET NULL;

BEGIN;
DELETE FROM clients WHERE email = 'karim@mail.fr';
SELECT id, client_id FROM commandes;   -- commande de Karim : client_id = NULL
ROLLBACK;
```

* Syntaxe : `DROP CONSTRAINT` (pas `DROP FOREIGN KEY`, propre à MySQL) — PostgreSQL ne distingue pas les FK des autres contraintes dans la syntaxe `ALTER TABLE`.

### 🎯 Vous faites — solution testée

```sql
-- 1. Cartographie des FK + application des choix
--    commandes.client_id          -> SET NULL
--    lignes_commande.commande_id  -> CASCADE
--    lignes_commande.produit_id   -> RESTRICT
ALTER TABLE lignes_commande DROP CONSTRAINT fk_lc_produit;
ALTER TABLE lignes_commande
    ADD CONSTRAINT fk_lc_produit
    FOREIGN KEY (produit_id) REFERENCES produits(id)
    ON DELETE RESTRICT;

-- 2. Cascade à deux étages (temporaire)
ALTER TABLE commandes DROP CONSTRAINT fk_cmd_client;
ALTER TABLE commandes
    ADD CONSTRAINT fk_cmd_client
    FOREIGN KEY (client_id) REFERENCES clients(id)
    ON DELETE CASCADE;

SELECT (SELECT COUNT(*) FROM clients)         AS nb_clients_avant,
       (SELECT COUNT(*) FROM commandes)       AS nb_commandes_avant,
       (SELECT COUNT(*) FROM lignes_commande) AS nb_lignes_avant;
-- → 4, 5, 11

BEGIN;
DELETE FROM clients WHERE email = 'chloe@mail.fr';
SELECT (SELECT COUNT(*) FROM clients)         AS nb_clients_apres,
       (SELECT COUNT(*) FROM commandes)       AS nb_commandes_apres,
       (SELECT COUNT(*) FROM lignes_commande) AS nb_lignes_apres;
-- → 3, 4, 9 : un seul DELETE a vidé trois tables ✅
ROLLBACK;

ALTER TABLE commandes DROP CONSTRAINT fk_cmd_client;
ALTER TABLE commandes
    ADD CONSTRAINT fk_cmd_client
    FOREIGN KEY (client_id) REFERENCES clients(id)
    ON DELETE SET NULL;

-- 3. Le piège SQLite : sans objet sous PostgreSQL (FK toujours actives) -> voir readme-activites-sqlite.md

-- 4. SAVEPOINT
CREATE TABLE commandes_en_erreur (
    id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    client_id INT,
    motif VARCHAR(255),
    survenue_le TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

BEGIN;
INSERT INTO commandes (client_id) VALUES (2) RETURNING id AS cmd_sp \gset
SAVEPOINT apres_commande;
INSERT INTO lignes_commande (commande_id, produit_id, quantite) VALUES (:cmd_sp, 9999, 1);
-- → ERROR (FK) — la transaction est "avortée" MAIS un SAVEPOINT permet justement de revenir
-- en arrière SANS tout perdre : c'est exactement pour ça que SAVEPOINT est plus indispensable
-- encore sous PostgreSQL que sous MySQL (cf. Notion 9, différence "transaction avortée").
ROLLBACK TO SAVEPOINT apres_commande;
INSERT INTO commandes_en_erreur (client_id, motif) VALUES (2, 'Produit 9999 inexistant');
COMMIT;

SELECT * FROM commandes WHERE id = :cmd_sp;                -- la commande existe
SELECT * FROM lignes_commande WHERE commande_id = :cmd_sp; -- 0 ligne
SELECT * FROM commandes_en_erreur;                          -- 1 ligne de traçabilité

-- 5. Portage : DROP CONSTRAINT au lieu de DROP FOREIGN KEY (déjà appliqué ci-dessus)

-- 6. Débat : identique à la version MySQL — jamais de CASCADE en écriture libre pour un
-- agent IA sans approval gate humain, quel que soit le moteur.
```

---

## Notion Bonus II — Procédures stockées (PL/pgSQL)

### 👥 On fait ensemble

```sql
CREATE OR REPLACE PROCEDURE restocker(p_produit_id INT, p_quantite INT)
LANGUAGE plpgsql
AS $$
BEGIN
    UPDATE produits
    SET stock = stock + p_quantite
    WHERE id = p_produit_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Produit % inconnu', p_produit_id;
    END IF;
END;
$$;

SELECT stock FROM produits WHERE id = 1;   -- 49
CALL restocker(1, 50);
SELECT stock FROM produits WHERE id = 1;   -- 99 ✅
```

* Pas de `DELIMITER` : le corps est délimité par `$$ ... $$` (dollar-quoting), le `;` interne ne pose donc aucun problème.
* `RAISE EXCEPTION` remplace `SIGNAL` ; `FOUND` teste si la dernière commande a touché une ligne.

### 🎯 Vous faites — solution testée

```sql
-- 1. archiver_client
CREATE OR REPLACE PROCEDURE archiver_client(p_client_id INT)
LANGUAGE plpgsql
AS $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM clients WHERE id = p_client_id) THEN
        RAISE EXCEPTION 'Client inconnu';
    END IF;

    UPDATE clients
    SET ville = '--archivé--',
        email = CONCAT('archive_', id, '@nulle.part')
    WHERE id = p_client_id;
END;
$$;

CALL archiver_client(3);
SELECT * FROM clients WHERE id = 3;
CALL archiver_client(9999);
-- → ERROR: Client inconnu ✅

-- 2. stats_client : FUNCTION plutôt que PROCEDURE (voir discussion ci-dessous)
CREATE OR REPLACE FUNCTION stats_client(p_client_id INT)
RETURNS TABLE(nb_commandes BIGINT, ca NUMERIC(12,2))
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN QUERY
    SELECT COUNT(DISTINCT o.id)::BIGINT,
           COALESCE(SUM(l.quantite * p.prix), 0)::NUMERIC(12,2)
    FROM commandes o
    JOIN lignes_commande l ON l.commande_id = o.id
    JOIN produits p        ON p.id = l.produit_id
    WHERE o.client_id = p_client_id;
END;
$$;

SELECT * FROM stats_client(1);
-- → nb_commandes = 2, ca = 324.79 (identique à MySQL)
```

> ⚠️ **Bug repéré et corrigé pendant les tests** : une première version faisait `COUNT(*)`
> sur la requête jointe aux lignes de commande → elle comptait les **lignes** (5, à cause des
> 2+3 lignes des 2 commandes d'Alice), pas les **commandes** (2). Il faut `COUNT(DISTINCT o.id)`
> dès qu'un `COUNT(*)` porte sur une requête avec `JOIN` vers une table "à plusieurs lignes
> par parent" — un piège classique, indépendant du moteur (le même bug existerait sous MySQL
> avec cette écriture ; on l'a évité côté MySQL en gardant deux sous-requêtes séparées).

```sql
-- 3. passer_commande_v2 : paramètre INOUT (équivalent du OUT MySQL) + second produit
CREATE OR REPLACE PROCEDURE passer_commande_v2(
    p_client_id INT,
    p_produit_id_1 INT, p_quantite_1 INT,
    p_produit_id_2 INT, p_quantite_2 INT,
    INOUT p_commande_id INT DEFAULT NULL
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_stock1 INT;
    v_stock2 INT;
BEGIN
    SELECT stock INTO v_stock1 FROM produits WHERE id = p_produit_id_1 FOR UPDATE;
    SELECT stock INTO v_stock2 FROM produits WHERE id = p_produit_id_2 FOR UPDATE;

    IF v_stock1 IS NULL OR v_stock2 IS NULL THEN
        RAISE EXCEPTION 'Produit inconnu';
    ELSIF v_stock1 < p_quantite_1 THEN
        RAISE EXCEPTION 'Stock insuffisant (produit 1)';
    ELSIF v_stock2 < p_quantite_2 THEN
        RAISE EXCEPTION 'Stock insuffisant (produit 2)';
    END IF;

    INSERT INTO commandes (client_id) VALUES (p_client_id)
    RETURNING id INTO p_commande_id;

    INSERT INTO lignes_commande (commande_id, produit_id, quantite)
    VALUES (p_commande_id, p_produit_id_1, p_quantite_1);
    INSERT INTO lignes_commande (commande_id, produit_id, quantite)
    VALUES (p_commande_id, p_produit_id_2, p_quantite_2);

    UPDATE produits SET stock = stock - p_quantite_1 WHERE id = p_produit_id_1;
    UPDATE produits SET stock = stock - p_quantite_2 WHERE id = p_produit_id_2;

    COMMIT;
END;
$$;

-- Cas succès : le CALL renvoie directement une ligne de résultat avec p_commande_id
SELECT COUNT(*) AS nb_commandes_avant FROM commandes;   -- 7
CALL passer_commande_v2(3, 1, 1, 2, 1, NULL);
-- → p_commande_id = 9
SELECT COUNT(*) AS nb_commandes_apres FROM commandes;   -- 8

-- Cas échec sur le 2e produit -> tout est annulé
SELECT COUNT(*) AS nb_commandes_avant_echec FROM commandes;  -- 8
CALL passer_commande_v2(3, 1, 1, 6, 9999, NULL);
-- → ERROR: Stock insuffisant (produit 2)
SELECT COUNT(*) AS nb_commandes_apres_echec FROM commandes;  -- 8, inchangé ✅

-- 4. Discussion : stats_client en FUNCTION plutôt qu'en PROCEDURE ?
-- OUI : stats_client ne fait AUCUNE écriture, elle ne fait QUE calculer et renvoyer un
-- résultat — c'est exactement la vocation d'une FUNCTION ("Calculer"), pas d'une PROCEDURE
-- ("Faire, écrire, orchestrer"). On peut d'ailleurs l'appeler dans un SELECT (`SELECT *
-- FROM stats_client(1)`), ce qu'un CALL de PROCEDURE ne permet pas.

-- 5. Sécurité & IA : EXECUTE uniquement (⚠️ la signature complète des types est requise)
CREATE ROLE app_commande LOGIN PASSWORD '********';
GRANT EXECUTE ON PROCEDURE passer_commande_v2(INT,INT,INT,INT,INT,INT) TO app_commande;
-- Connecté avec ce rôle : SELECT * FROM produits échoue, CALL passer_commande_v2(...) fonctionne.

-- 6. Débat : identique à MySQL — atomicité + sécurité fine (POUR) vs logique hors Git et
-- dialecte non portable (CONTRE), à réserver aux opérations transactionnelles critiques.
```

---

## Tabularis + Claude — 👥 On fait ensemble / 🎯 Vous faites

* Configuration Tabularis / Claude Desktop : identique quel que soit le moteur (voir [Readme.md](./Readme.md)), non testable en ligne de commande.
* Utilisateur lecture seule — testé :

```sql
CREATE ROLE claude_ro LOGIN PASSWORD '********';
GRANT CONNECT ON DATABASE boutique TO claude_ro;
GRANT USAGE ON SCHEMA public TO claude_ro;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO claude_ro;
-- Contrairement à MySQL, il faut explicitement autoriser CONNECT sur la base et USAGE sur
-- le schéma `public` en plus du SELECT sur les tables : PostgreSQL a un modèle de droits
-- à 3 niveaux (base → schéma → objet) là où MySQL n'en a que 2 (base → objet).
```

* Débat : même conclusion que côté MySQL — `SELECT` seul (ou exécution de procédures/fonctions nommées et auditées) pour tout agent IA sur une base de production.
