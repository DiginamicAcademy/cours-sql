# Activités — MySQL / MariaDB

Ce document rassemble **uniquement** les parties « 👥 On fait ensemble » et « 🎯 Vous faites » du [Readme.md](./Readme.md), avec une **solution complète et testée** pour chaque exercice « Vous faites » (le Readme les laisse volontairement ouverts).

⚠️ Tout ce script a été **rejoué de bout en bout** sur le conteneur `mariadb` du [docker-compose.yml](./docker-compose.yml) (`mariadb:lts`, testé en version 12.3-MariaDB). Les résultats affichés en commentaire sont ceux réellement obtenus, pas des valeurs théoriques.

Pour rejouer vous-même :

```bash
docker compose up -d
docker exec -it mariadb mariadb -u root -prootPassword
```

Puis collez les blocs les uns après les autres (ou tout le fichier avec `SET SESSION max_recursive_iterations ...` inclus, qui ne s'applique que pour la Notion 8).

---

## Notion 1 — 👥 On fait ensemble

```sql
SHOW DATABASES;
SELECT VERSION();
SELECT NOW();
```

* Pas de « Vous faites » pour cette notion dans le Readme.

---

## Notion 2 — DDL

### 👥 On fait ensemble

```sql
CREATE DATABASE boutique CHARACTER SET utf8mb4;
USE boutique;

CREATE TABLE clients (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nom VARCHAR(100) NOT NULL,
    email VARCHAR(150) NOT NULL UNIQUE,
    ville VARCHAR(80),
    inscription DATE DEFAULT (CURRENT_DATE)
);

DESCRIBE clients;
ALTER TABLE clients ADD COLUMN telephone VARCHAR(20);
```

### 🎯 Vous faites — solution testée

```sql
CREATE TABLE produits (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nom VARCHAR(100) NOT NULL,
    prix DECIMAL(10,2) NOT NULL CHECK (prix >= 0),
    stock INT DEFAULT 0
);

CREATE TABLE commandes (
    id INT AUTO_INCREMENT PRIMARY KEY,
    client_id INT,   -- nullable : nécessaire pour le ON DELETE SET NULL de la Notion Bonus
    date_commande DATETIME DEFAULT CURRENT_TIMESTAMP,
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

SHOW CREATE TABLE commandes;

-- Test de la FK : client_id inexistant -> doit échouer
INSERT INTO commandes (client_id) VALUES (999);
-- → ERROR 1452 : Cannot add or update a child row: a foreign key constraint fails ✅ (comportement attendu)

-- ⚠️ Piège testé en vrai : InnoDB consomme quand même une valeur d'AUTO_INCREMENT
-- sur un INSERT qui échoue. Sans ce reset, les futures commandes démarreraient à id=2.
ALTER TABLE commandes AUTO_INCREMENT = 1;
```

* Constraint nommées explicitement (`fk_cmd_client`, `fk_lc_commande`, `fk_lc_produit`) : indispensable pour pouvoir les `DROP`/`ADD` proprement dans la Notion Bonus — MariaDB nomme sinon ses contraintes `1`, `2`... de façon peu lisible.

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
-- → ERROR 1062 : Duplicate entry 'alice@mail.fr' for key 'email' ✅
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

-- 4 commandes, 3 clients différents (Alice en a 2), 2 à 3 lignes chacune
INSERT INTO commandes (client_id) VALUES (1); -- commande 1 : Alice
INSERT INTO commandes (client_id) VALUES (2); -- commande 2 : Karim
INSERT INTO commandes (client_id) VALUES (3); -- commande 3 : Chloé
INSERT INTO commandes (client_id) VALUES (1); -- commande 4 : Alice

INSERT INTO lignes_commande (commande_id, produit_id, quantite) VALUES
(1, 1, 1), (1, 2, 2),                 -- commande 1 : Clavier x1, Souris x2
(2, 3, 1), (2, 4, 1), (2, 6, 2),      -- commande 2 : Écran x1, Casque x1, Hub USB x2
(3, 2, 1), (3, 1, 1),                 -- commande 3 : Souris x1, Clavier x1
(4, 3, 1), (4, 6, 1), (4, 4, 1);      -- commande 4 : Écran x1, Hub USB x1, Casque x1

-- 3. Promo : -10% sur le clavier
UPDATE produits SET prix = ROUND(prix * 0.9, 2) WHERE nom = 'Clavier';
SELECT nom, prix FROM produits WHERE nom = 'Clavier';
-- → 26.99

-- 4. Produit jamais commandé (à trouver) : anti-jointure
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
-- → ERROR 1451 : Cannot delete or update a parent row: a foreign key constraint fails
-- Explication : fk_cmd_client est en RESTRICT (comportement par défaut InnoDB) tant que
-- la Notion Bonus n'a pas été jouée. La base protège l'intégrité : impossible de supprimer
-- un client tant que des commandes le référencent.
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
-- 1. Rupture / stock faible, triés par stock croissant
SELECT nom, stock FROM produits WHERE stock < 5 ORDER BY stock ASC;
-- → Hub USB, 3

-- 2. Contient "usb" (insensible à la casse par défaut : collation *_ci)
SELECT nom FROM produits WHERE nom LIKE '%usb%';
-- → Hub USB

-- 3. Les 2 produits les plus chers, puis 3e et 4e
SELECT nom, prix FROM produits ORDER BY prix DESC LIMIT 2;
-- → Écran 199.00, Casque 49.90
SELECT nom, prix FROM produits ORDER BY prix DESC LIMIT 2 OFFSET 2;
-- → Clavier 26.99, Hub USB 19.90

-- 4. Villes distinctes, sans les NULL
SELECT DISTINCT ville FROM clients WHERE ville IS NOT NULL;
-- → Montpellier, Lyon, Nantes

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

SELECT ville, COUNT(*) AS nb
FROM clients
GROUP BY ville
HAVING nb >= 2;
```

### 🎯 Vous faites — solution testée

```sql
-- 1. Nombre de commandes par client
SELECT client_id, COUNT(*) AS nb_commandes
FROM commandes
GROUP BY client_id;
-- → client 1 (Alice) : 2, client 2 (Karim) : 1, client 3 (Chloé) : 1

-- 2. Quantité totale vendue par produit
SELECT produit_id, SUM(quantite) AS qte_totale
FROM lignes_commande
GROUP BY produit_id;

-- 3. Valeur du stock
SELECT SUM(prix * stock) AS valeur_stock FROM produits;
-- → 7341.20

-- 4. Produits commandés plus de 2 fois au total (somme des quantités)
SELECT l.produit_id, p.nom, SUM(l.quantite) AS qte_totale
FROM lignes_commande l
JOIN produits p ON p.id = l.produit_id
GROUP BY l.produit_id, p.nom
HAVING qte_totale > 2;
-- → Souris (3), Hub USB (3)

-- 5. Pourquoi `WHERE COUNT(*) > 2` est refusé ?
-- WHERE filtre les LIGNES avant le regroupement : COUNT(*) n'existe pas encore à ce stade
-- (ordre logique FROM → WHERE → GROUP BY → HAVING). Il faut HAVING, qui filtre les groupes.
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
-- → Jean Petit (seul client sans commande)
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

-- 2. Produits jamais commandés
SELECT p.nom
FROM produits p
LEFT JOIN lignes_commande l ON l.produit_id = p.id
WHERE l.produit_id IS NULL;
-- → 0 ligne : normal, le seul produit jamais commandé (Webcam) a été supprimé en Notion 3.
-- La requête reste correcte, elle prouve juste qu'il n'y a plus de "trou" dans le catalogue.

-- 3. Par commande : nb de lignes + montant total
SELECT o.id AS commande_id, COUNT(*) AS nb_lignes, SUM(l.quantite * p.prix) AS montant
FROM commandes o
JOIN lignes_commande l ON l.commande_id = o.id
JOIN produits p        ON p.id = l.produit_id
GROUP BY o.id
ORDER BY o.id;
-- → 1: 2 lignes/55.99 · 2: 3 lignes/288.70 · 3: 2 lignes/41.49 · 4: 3 lignes/268.80

-- 4. Top 3 produits par quantité vendue
SELECT p.nom, SUM(l.quantite) AS qte_totale
FROM lignes_commande l
JOIN produits p ON p.id = l.produit_id
GROUP BY p.id, p.nom
ORDER BY qte_totale DESC, p.id ASC
LIMIT 3;
-- → Souris (3), Hub USB (3), Clavier (2)

-- 5. Clients ayant commandé ET l'écran ET la souris
SELECT c.nom
FROM clients c
JOIN commandes o        ON o.client_id = c.id
JOIN lignes_commande l  ON l.commande_id = o.id
JOIN produits p         ON p.id = l.produit_id
WHERE p.nom IN ('Écran', 'Souris')
GROUP BY c.id, c.nom
HAVING COUNT(DISTINCT p.nom) = 2;
-- → Alice Martin (seule à avoir les deux)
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
-- 1. Commandes dont le montant dépasse le montant moyen des commandes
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
-- → commande 2 (288.70), commande 4 (268.80)

-- 2. CA par client réécrit en CTE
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

-- 3. Deux CTE enchaînées : ca_client puis top_clients (CA > moyenne des CA)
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
-- → Alice Martin (324.79), Karim Benali (288.70) — Chloé (41.49) est sous la moyenne (218.33)

-- 4. Lisibilité imbriquée vs CTE : la version CTE nomme chaque étape (ca_client, top_clients),
-- donc plus facile à relire/déboguer qu'une sous-requête à 2 niveaux — à défendre en revue de code.
```

---

## Notion 8 — Vues, index, EXPLAIN

⚠️ MariaDB **n'a pas** `EXPLAIN ANALYZE` (syntaxe MySQL 8.0.18+) : elle utilise `ANALYZE SELECT ...` / `ANALYZE FORMAT=JSON SELECT ...`. De même, `cte_max_recursion_depth` (MySQL) n'existe pas sous MariaDB : la variable équivalente est `max_recursive_iterations`. Les deux ont été vérifiés en échec direct sur le conteneur avant correction.

### 👥 On fait ensemble

```sql
-- Générer du volume pour "sentir" l'index (MariaDB)
SET SESSION max_recursive_iterations = 600000;   -- sinon la CTE récursive est limitée à 1000 lignes

CREATE TABLE mesures AS
WITH RECURSIVE seq AS (
    SELECT 1 AS id
    UNION ALL
    SELECT id + 1 FROM seq WHERE id < 500000
)
SELECT id, FLOOR(RAND()*1000) AS capteur, RAND()*40 AS temperature
FROM seq;

ANALYZE SELECT * FROM mesures WHERE capteur = 42;
-- → type = ALL (scan complet, ~500 000 lignes lues)

CREATE INDEX idx_mesures_capteur ON mesures(capteur);

ANALYZE SELECT * FROM mesures WHERE capteur = 42;
-- → type = ref (recherche indexée, ~505 lignes) 🎉
```

### 🎯 Vous faites — solution testée

```sql
-- 1. Vue v_stock_faible
CREATE VIEW v_stock_faible AS
SELECT id, nom, stock FROM produits WHERE stock < 5;

SELECT * FROM v_stock_faible;
-- → Hub USB, stock 3

-- 2. Index sur temperature : avant / après
ANALYZE SELECT COUNT(*) FROM mesures WHERE temperature > 39.5;
-- → type = ALL, ~498 834 lignes scannées

CREATE INDEX idx_mesures_temperature ON mesures(temperature);

ANALYZE SELECT COUNT(*) FROM mesures WHERE temperature > 39.5;
-- → type = range, ~6 260 lignes (cohérent : 0.5/40 ≈ 1,25 % de 500 000)

-- 3. EXPLAIN d'une requête avec JOIN (CA par client, Notion 6)
ANALYZE SELECT c.nom, SUM(l.quantite * p.prix) AS ca
FROM clients c
JOIN commandes o        ON o.client_id = c.id
JOIN lignes_commande l  ON l.commande_id = o.id
JOIN produits p         ON p.id = l.produit_id
GROUP BY c.id, c.nom;
-- → lignes_commande scannée en ALL (petite table, 11 lignes : un index n'apporterait rien ici),
--   commandes/produits/clients en eq_ref via leur PK.

-- 4. Pourquoi ne pas indexer toutes les colonnes ? Chaque index accélère la lecture
-- mais ralentit l'écriture (mise à jour de l'index à chaque INSERT/UPDATE/DELETE)
-- et consomme de l'espace disque — à réserver aux colonnes réellement filtrées/jointes.
```

---

## Notion 9 — Transactions & ACID

### 👥 On fait ensemble

```sql
BEGIN;   -- START TRANSACTION sous MySQL
UPDATE produits SET stock = stock - 2 WHERE nom = 'Clavier';
SELECT stock FROM produits WHERE nom = 'Clavier';   -- 48, modifié... pour nous
ROLLBACK;
SELECT stock FROM produits WHERE nom = 'Clavier';   -- 50, revenu à l'état initial
```

### 🎯 Vous faites — solution testée

```sql
-- 1. Transaction "passer une commande" (Jean Petit commande 1 clavier)
BEGIN;
INSERT INTO commandes (client_id) VALUES (4);
SET @cmd_id = LAST_INSERT_ID();
INSERT INTO lignes_commande (commande_id, produit_id, quantite) VALUES (@cmd_id, 1, 1);
UPDATE produits SET stock = stock - 1 WHERE id = 1;
COMMIT;

SELECT stock FROM produits WHERE id = 1;
-- → 49 (50 - 1)

-- 2. Rejouer avec un produit inexistant au milieu -> ROLLBACK doit tout annuler
SELECT COUNT(*) AS nb_commandes_avant FROM commandes;

BEGIN;
INSERT INTO commandes (client_id) VALUES (4);
SET @cmd_ko = LAST_INSERT_ID();
INSERT INTO lignes_commande (commande_id, produit_id, quantite) VALUES (@cmd_ko, 1, 1);
-- Produit 9999 inexistant : la contrainte FK rejette cette ligne
INSERT INTO lignes_commande (commande_id, produit_id, quantite) VALUES (@cmd_ko, 9999, 1);
-- → ERROR 1452 (FK) — mais la transaction reste ouverte
ROLLBACK;

SELECT COUNT(*) AS nb_commandes_apres FROM commandes;
-- → identique à "avant" : le ROLLBACK a bien annulé la commande créée entre-temps

-- 3. CHECK (stock >= 0)
ALTER TABLE produits ADD CONSTRAINT chk_stock_positif CHECK (stock >= 0);

UPDATE produits SET stock = stock - 1000 WHERE nom = 'Hub USB';
-- → ERROR 4025 : CONSTRAINT `chk_stock_positif` failed ✅
SELECT nom, stock FROM produits WHERE nom = 'Hub USB'; -- inchangé (3)

-- 4. Un virement bancaire est LE cas canonique de transaction car il touche deux comptes :
-- débiter A et créditer B doivent réussir ENSEMBLE ou échouer ENSEMBLE (atomicité) —
-- exactement comme "décrémenter le stock" + "créer la ligne de commande" ci-dessus.
```

---

## Notion 10 — MySQL/MariaDB vs PostgreSQL

### 👥 On fait ensemble

* Les deux stacks tournent en parallèle (ports différents) — comparez les résultats des mêmes requêtes.
* Portage complet du schéma et des données : voir [readme-activites-postgresql.md](./readme-activites-postgresql.md), qui reprend **exactement** ce même jeu de données.

### 🎯 Vous faites

1. Portage intégral de ce script vers PostgreSQL → fait dans [readme-activites-postgresql.md](./readme-activites-postgresql.md) (`seed_pg.sql` équivalent), testé sur le conteneur `postgres`.
2. Les 5 requêtes de la Notion 6 donnent des résultats identiques sur les deux moteurs — vérifié : mêmes montants (Alice 324.79, Karim 288.70, Chloé 41.49, etc.) dans les deux documents.
3. Requête qui ne passe pas sous MySQL : un vrai `FULL OUTER JOIN` (ex. « tous les clients et toutes les commandes, correspondance ou pas »). Contournement MySQL par `UNION` :

```sql
-- FULL OUTER JOIN clients / commandes, contournement MySQL/MariaDB
SELECT c.nom, o.id AS commande_id
FROM clients c
LEFT JOIN commandes o ON o.client_id = c.id
UNION
SELECT c.nom, o.id AS commande_id
FROM commandes o
LEFT JOIN clients c ON o.client_id = c.id
WHERE c.id IS NULL;
```

4. Tableau récap des différences rencontrées : voir la table de la Notion 10 dans le [Readme.md](./Readme.md#notion-10--mysqlmariadb-vs-postgresql--théorie), complétée par les 👇 divergences concrètes rencontrées en testant ce document :
   * `EXPLAIN ANALYZE` (MySQL 8+) vs `ANALYZE SELECT` (MariaDB) vs `EXPLAIN ANALYZE` (PostgreSQL, syntaxe native)
   * `cte_max_recursion_depth` (MySQL) vs `max_recursive_iterations` (MariaDB) vs pas de limite par défaut basse côté PostgreSQL
   * `ON DELETE SET NULL` exige une colonne FK nullable — vrai sur les deux moteurs, mais l'erreur MariaDB (`errno 150`) est nettement moins explicite que celle de PostgreSQL

---

## Notion Bonus — `ON DELETE` / `ON UPDATE`

### 👥 On fait ensemble

```sql
-- 1. Passer lignes_commande en cascade
SHOW CREATE TABLE lignes_commande;

ALTER TABLE lignes_commande DROP FOREIGN KEY fk_lc_commande;
ALTER TABLE lignes_commande
    ADD CONSTRAINT fk_lc_commande
    FOREIGN KEY (commande_id) REFERENCES commandes(id)
    ON DELETE CASCADE;

-- 2. Tester la cascade sous transaction
BEGIN;
SELECT COUNT(*) FROM lignes_commande;              -- 11
DELETE FROM commandes WHERE id = 2;                -- plus d'erreur FK !
SELECT COUNT(*) FROM lignes_commande;              -- 8 (3 lignes de la commande 2 ont suivi)
SELECT * FROM lignes_commande WHERE commande_id = 2;  -- 0 ligne
ROLLBACK;
SELECT COUNT(*) FROM lignes_commande;              -- 11, tout est revenu ✅

-- 3. Démo SET NULL sur commandes
ALTER TABLE commandes DROP FOREIGN KEY fk_cmd_client;
ALTER TABLE commandes
    ADD CONSTRAINT fk_cmd_client
    FOREIGN KEY (client_id) REFERENCES clients(id)
    ON DELETE SET NULL;

BEGIN;
DELETE FROM clients WHERE email = 'karim@mail.fr';
SELECT id, client_id FROM commandes;   -- la commande de Karim existe, client_id = NULL
ROLLBACK;
```

### 🎯 Vous faites — solution testée

```sql
-- 1. Cartographie des FK (3 relations dans ce schéma) + application des choix
--    commandes.client_id          -> SET NULL (déjà en place : RGPD, anonymiser sans perdre l'historique de CA)
--    lignes_commande.commande_id  -> CASCADE  (déjà en place : une ligne sans commande n'a pas de sens)
--    lignes_commande.produit_id   -> RESTRICT (protéger le catalogue : défaut InnoDB, on le rend explicite)
ALTER TABLE lignes_commande DROP FOREIGN KEY fk_lc_produit;
ALTER TABLE lignes_commande
    ADD CONSTRAINT fk_lc_produit
    FOREIGN KEY (produit_id) REFERENCES produits(id)
    ON DELETE RESTRICT;
-- Note : MariaDB n'affiche pas "ON DELETE RESTRICT" dans SHOW CREATE TABLE (c'est le défaut,
-- donc implicite) — seules les actions non-défaut (CASCADE, SET NULL) apparaissent explicitement.

-- 2. Cascade à deux étages : clients -> commandes en CASCADE (temporairement)
ALTER TABLE commandes DROP FOREIGN KEY fk_cmd_client;
ALTER TABLE commandes
    ADD CONSTRAINT fk_cmd_client
    FOREIGN KEY (client_id) REFERENCES clients(id)
    ON DELETE CASCADE;

SELECT (SELECT COUNT(*) FROM clients)         AS nb_clients_avant,
       (SELECT COUNT(*) FROM commandes)       AS nb_commandes_avant,
       (SELECT COUNT(*) FROM lignes_commande) AS nb_lignes_avant;
-- → 4 clients, 5 commandes, 11 lignes

BEGIN;
DELETE FROM clients WHERE email = 'chloe@mail.fr';
SELECT (SELECT COUNT(*) FROM clients)         AS nb_clients_apres,
       (SELECT COUNT(*) FROM commandes)       AS nb_commandes_apres,
       (SELECT COUNT(*) FROM lignes_commande) AS nb_lignes_apres;
-- → 3 clients, 4 commandes, 9 lignes : UN SEUL DELETE a vidé trois tables ✅
ROLLBACK;

-- On revient au choix définitif : SET NULL
ALTER TABLE commandes DROP FOREIGN KEY fk_cmd_client;
ALTER TABLE commandes
    ADD CONSTRAINT fk_cmd_client
    FOREIGN KEY (client_id) REFERENCES clients(id)
    ON DELETE SET NULL;

-- 3. Le piège SQLite : sans objet sur MySQL/MariaDB (les FK sont toujours actives,
-- il n'existe pas de PRAGMA à activer) -> voir readme-activites-sqlite.md

-- 4. SAVEPOINT : passer_commande "manuelle" avec rattrapage d'erreur
CREATE TABLE commandes_en_erreur (
    id INT AUTO_INCREMENT PRIMARY KEY,
    client_id INT,
    motif VARCHAR(255),
    survenue_le DATETIME DEFAULT CURRENT_TIMESTAMP
);

BEGIN;
INSERT INTO commandes (client_id) VALUES (2);
SET @cmd_sp = LAST_INSERT_ID();
SAVEPOINT apres_commande;
INSERT INTO lignes_commande (commande_id, produit_id, quantite) VALUES (@cmd_sp, 9999, 1);
-- → ERROR 1452 (FK), la ligne est rejetée
ROLLBACK TO SAVEPOINT apres_commande;
INSERT INTO commandes_en_erreur (client_id, motif) VALUES (2, 'Produit 9999 inexistant');
COMMIT;

SELECT * FROM commandes WHERE id = @cmd_sp;                -- la commande existe (1er INSERT conservé)
SELECT * FROM lignes_commande WHERE commande_id = @cmd_sp; -- 0 ligne (annulée par le ROLLBACK TO SAVEPOINT)
SELECT * FROM commandes_en_erreur;                          -- 1 ligne de traçabilité

-- 5. Portage vers PostgreSQL -> voir readme-activites-postgresql.md
-- (DROP CONSTRAINT au lieu de DROP FOREIGN KEY)

-- 6. Débat : faut-il autoriser un agent IA à exécuter des DELETE sur des tables avec
-- ON DELETE CASCADE ? Protections à cumuler : utilisateur en lecture seule par défaut,
-- approval gate humain avant tout DELETE/UPDATE, jamais de CASCADE accessible en écriture
-- à un LLM sans validation explicite (cf. Notion Bonus II, exercice sécurité).
```

---

## Notion Bonus II — Procédures stockées

### 👥 On fait ensemble

```sql
DELIMITER $$
CREATE PROCEDURE restocker(IN p_produit_id INT, IN p_quantite INT)
BEGIN
    UPDATE produits
    SET stock = stock + p_quantite
    WHERE id = p_produit_id;
END $$
DELIMITER ;

SELECT stock FROM produits WHERE id = 1;   -- 49
CALL restocker(1, 50);
SELECT stock FROM produits WHERE id = 1;   -- 99 ✅

DELIMITER $$
CREATE PROCEDURE valeur_stock(OUT p_total DECIMAL(12,2))
BEGIN
    SELECT SUM(prix * stock) INTO p_total FROM produits;
END $$
DELIMITER ;

CALL valeur_stock(@total);
SELECT @total;

DELIMITER $$
CREATE PROCEDURE passer_commande(
    IN p_client_id INT,
    IN p_produit_id INT,
    IN p_quantite INT
)
BEGIN
    DECLARE v_stock INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT stock INTO v_stock FROM produits WHERE id = p_produit_id FOR UPDATE;

    IF v_stock IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Produit inconnu';
    ELSEIF v_stock < p_quantite THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Stock insuffisant';
    END IF;

    INSERT INTO commandes (client_id) VALUES (p_client_id);

    INSERT INTO lignes_commande (commande_id, produit_id, quantite)
    VALUES (LAST_INSERT_ID(), p_produit_id, p_quantite);

    UPDATE produits SET stock = stock - p_quantite WHERE id = p_produit_id;

    COMMIT;
END $$
DELIMITER ;

CALL passer_commande(2, 2, 1);      -- ✅ commande créée
CALL passer_commande(1, 999, 1);    -- ❌ 'Produit inconnu'
CALL passer_commande(1, 2, 9999);   -- ❌ 'Stock insuffisant'
```

### 🎯 Vous faites — solution testée

```sql
-- 1. archiver_client
DELIMITER $$
CREATE PROCEDURE archiver_client(IN p_client_id INT)
BEGIN
    DECLARE v_existe INT;

    SELECT COUNT(*) INTO v_existe FROM clients WHERE id = p_client_id;
    IF v_existe = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Client inconnu';
    END IF;

    UPDATE clients
    SET ville = '--archivé--',
        email = CONCAT('archive_', id, '@nulle.part')
    WHERE id = p_client_id;
END $$
DELIMITER ;

CALL archiver_client(3);
SELECT * FROM clients WHERE id = 3;
-- → ville = '--archivé--', email = 'archive_3@nulle.part'
CALL archiver_client(9999);
-- → ERROR 1644 : 'Client inconnu' ✅

-- 2. stats_client(IN p_client_id, OUT p_nb_commandes, OUT p_ca)
DELIMITER $$
CREATE PROCEDURE stats_client(
    IN p_client_id INT,
    OUT p_nb_commandes INT,
    OUT p_ca DECIMAL(12,2)
)
BEGIN
    SELECT COUNT(*) INTO p_nb_commandes FROM commandes WHERE client_id = p_client_id;

    SELECT COALESCE(SUM(l.quantite * p.prix), 0) INTO p_ca
    FROM commandes o
    JOIN lignes_commande l ON l.commande_id = o.id
    JOIN produits p        ON p.id = l.produit_id
    WHERE o.client_id = p_client_id;
END $$
DELIMITER ;

CALL stats_client(1, @nb, @ca);
SELECT @nb, @ca;
-- → 2, 324.79 (Alice)

-- 3. passer_commande_v2 : OUT p_commande_id + second produit
DELIMITER $$
CREATE PROCEDURE passer_commande_v2(
    IN p_client_id INT,
    IN p_produit_id_1 INT, IN p_quantite_1 INT,
    IN p_produit_id_2 INT, IN p_quantite_2 INT,
    OUT p_commande_id INT
)
BEGIN
    DECLARE v_stock1 INT;
    DECLARE v_stock2 INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT stock INTO v_stock1 FROM produits WHERE id = p_produit_id_1 FOR UPDATE;
    SELECT stock INTO v_stock2 FROM produits WHERE id = p_produit_id_2 FOR UPDATE;

    IF v_stock1 IS NULL OR v_stock2 IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Produit inconnu';
    ELSEIF v_stock1 < p_quantite_1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Stock insuffisant (produit 1)';
    ELSEIF v_stock2 < p_quantite_2 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Stock insuffisant (produit 2)';
    END IF;

    INSERT INTO commandes (client_id) VALUES (p_client_id);
    SET p_commande_id = LAST_INSERT_ID();

    INSERT INTO lignes_commande (commande_id, produit_id, quantite)
    VALUES (p_commande_id, p_produit_id_1, p_quantite_1);
    INSERT INTO lignes_commande (commande_id, produit_id, quantite)
    VALUES (p_commande_id, p_produit_id_2, p_quantite_2);

    UPDATE produits SET stock = stock - p_quantite_1 WHERE id = p_produit_id_1;
    UPDATE produits SET stock = stock - p_quantite_2 WHERE id = p_produit_id_2;

    COMMIT;
END $$
DELIMITER ;

-- Cas succès
SELECT COUNT(*) AS nb_commandes_avant FROM commandes;   -- 7
CALL passer_commande_v2(3, 1, 1, 2, 1, @cmd_v2);
SELECT @cmd_v2;                                         -- 9
SELECT COUNT(*) AS nb_commandes_apres FROM commandes;   -- 8

-- Cas échec sur le 2e produit (Hub USB en stock insuffisant) -> tout doit être annulé
SELECT COUNT(*) AS nb_commandes_avant_echec FROM commandes;  -- 8
CALL passer_commande_v2(3, 1, 1, 6, 9999, @cmd_v2_ko);
-- → ERROR 1644 : 'Stock insuffisant (produit 2)'
SELECT COUNT(*) AS nb_commandes_apres_echec FROM commandes;  -- 8, inchangé ✅
-- Preuve : le 1er produit (id=1) n'a PAS été inséré/décrémenté non plus — l'échec sur le
-- second produit annule bien la commande entière (COMMIT jamais atteint, ROLLBACK exécuté).

-- 4. Portage stats_client en PostgreSQL -> voir readme-activites-postgresql.md
-- Discussion : en PG, ce serait plutôt une FUNCTION, car stats_client ne fait QUE calculer
-- (aucune écriture) — la vocation "Faire" d'une PROCEDURE ne s'applique pas ici.

-- 5. Sécurité & IA : utilisateur avec EXECUTE uniquement
CREATE USER 'app_commande'@'%' IDENTIFIED BY '********';
GRANT EXECUTE ON PROCEDURE boutique.passer_commande_v2 TO 'app_commande'@'%';
-- Connecté avec ce compte : SELECT * FROM produits échoue (pas de droit),
-- mais CALL passer_commande_v2(...) fonctionne : l'agent peut PASSER une commande
-- via un chemin métier contrôlé, sans jamais pouvoir lire/modifier les tables en direct.

-- 6. Débat : "toute la logique dans des procédures stockées" — POUR : atomicité garantie
-- côté serveur, sécurité fine (EXECUTE sans accès tables). CONTRE : logique hors Git
-- (versionning/diff/CI plus difficiles), dialecte non portable (MySQL ≠ PostgreSQL).
```

---

## Tabularis + Claude — 👥 On fait ensemble / 🎯 Vous faites

* Configuration Tabularis / Claude Desktop : voir [Readme.md](./Readme.md#tabularis--claude--sql-à-lère-des-agents--théorie) — ces étapes (GUI) ne dépendent pas du moteur SQL et ne sont pas testables en ligne de commande.
* Seule partie SQL testable : la création d'un utilisateur **lecture seule**, vérifiée sur ce même conteneur :

```sql
CREATE USER 'claude_ro'@'%' IDENTIFIED BY '********';
GRANT SELECT ON boutique.* TO 'claude_ro'@'%';
SHOW GRANTS FOR 'claude_ro'@'%';
-- → GRANT SELECT ON `boutique`.* TO `claude_ro`@`%` ✅ (aucun droit d'écriture)
```

* Débat : sur une base de **production**, interdire à un agent IA tout `INSERT`/`UPDATE`/`DELETE`/`ALTER`/`DROP`, et n'autoriser que `SELECT` (ou l'exécution de procédures nommées et auditées, cf. Notion Bonus II).
