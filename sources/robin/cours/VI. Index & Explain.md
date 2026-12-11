# Chapitre 06 — Index & EXPLAIN

## Prérequis

* Savoir écrire des requêtes `SELECT … FROM … WHERE …` avec jointures et agrégats.
* Avoir importé les jeux de données **banque** et **compta2** (TP02–TP05).
* Disposer de PhpMyAdmin / MariaDB via XAMPP.

## Objectifs pédagogiques

À l’issue du chapitre, l’apprenant sera capable de :

1. Expliquer à quoi servent les **index** et quand en créer.
2. Créer / supprimer un index simple ou composite.
3. Lire un **plan d’exécution** avec `EXPLAIN` et interpréter les colonnes clés.
4. Optimiser une requête courante (filtre, jointure, agrégat) sur les schémas **banque** / **compta2**.
5. Éviter les pièges classiques (sur-indexation, mauvais ordre des colonnes, `LIKE '%…'`, etc.).

## À retenir (notions clés)

* Un **index** est une structure de données qui accélère les recherches fréquentes sur une ou plusieurs colonnes (ex. filtres, jointures) ; le type **BTREE** est le **type par défaut** et convient aux opérateurs `=, <, >, <=, >=, BETWEEN, LIKE 'préfixe%'`. Les index **HASH** sont adaptés à `=` uniquement. 
* Création / suppression :

  ```sql
  CREATE INDEX nom_index ON nom_table (col1 [, col2, ...]);
  DROP INDEX nom_index ON nom_table;
  ```

  Exemple : `CREATE INDEX iarticle ON article(id_fou);` 

> Rappel : la **PK** crée déjà un index. Inutile de dupliquer.

---

## 1) Lire un plan d’exécution avec EXPLAIN (indispensable)

`EXPLAIN` précède votre requête et renvoie le plan utilisé par l’optimiseur.

```sql
EXPLAIN
SELECT a.ref, a.designation, a.prix
FROM article a
WHERE a.id_fou = 2 AND a.prix BETWEEN 2 AND 6.25;
```

Points de lecture essentiels (cols typiques) :

* **type** : qualité d’accès à la table (`ALL` = scan complet ❌, `range`/`ref`/`eq_ref` ✅).
* **possible_keys / key** : index envisagés / index réellement utilisé.
* **rows** : lignes estimées à lire (plus c’est petit, mieux c’est).
* **Extra** : indices comme `Using where`, `Using index`, `Using temporary`, `Using filesort`.

> Réflexe : viser `range`, `ref` ou mieux ; fuir `ALL` sur les tables volumineuses.

---

## 2) Créer les bons index (méthode)

### a) Partir des requêtes “cibles”

1. **Filtres** (`WHERE`)

   * `article.id_fou = ?` → index sur `(id_fou)` (déjà illustré dans le support). 
   * `bon.date_cmde BETWEEN … AND …` → index `(date_cmde)`.

2. **Jointures**

   * `bon.id_fou = fournisseur.id` → index côté clé étrangère : `bon(id_fou)` (la PK `fournisseur(id)` est déjà indexée).
   * `compo.id_bon` et `compo.id_art` utilisés très souvent → indexer chacun.

3. **Combinaisons**

   * Requête avec **filtre + tri** ou **filtre multiple** → **index composite** selon la “règle du gauche” (leftmost) : `(colonne_du_filtre_1, colonne_du_filtre_2, …)`.
     Exemple : `WHERE id_fou=? AND prix BETWEEN …` + `ORDER BY prix` → `(id_fou, prix)`.

### b) Tester immédiatement

* 1. `EXPLAIN` avant
* 2. `CREATE INDEX …`
* 3. `EXPLAIN` après → comparer `type`, `key`, `rows`.

### c) Nettoyer

* Supprimer les index inutilisés / redondants (`DROP INDEX …`), éviter la **sur-indexation** (coût en écriture, stockage).

---

## 3) Atelier guidé (tronc commun)

> Jeux : **compta2** (ARTICLE, FOURNISSEUR, BON, COMPO) & **banque** (CLIENT, COMPTE).
> Les scripts et colonnes sont définis dans les supports et TPs précédents.  

### Étape 1 — Diagnostiquer

1. **Sans index complémentaires**, exécuter et expliquer :

   ```sql
   EXPLAIN
   SELECT a.ref, a.designation, a.prix
   FROM article a
   WHERE a.id_fou = 2
     AND a.prix BETWEEN 2 AND 6.25
   ORDER BY a.prix DESC;
   ```

   ➜ Notez `type`, `key`, `rows`, `Extra`.

2. Requête multi-tables fréquente :

   ```sql
   EXPLAIN
   SELECT b.numero, f.nom, SUM(c.qte * a.prix) AS total
   FROM bon b
   JOIN fournisseur f  ON f.id = b.id_fou
   JOIN compo c        ON c.id_bon = b.id
   JOIN article a      ON a.id = c.id_art
   WHERE b.date_cmde BETWEEN '2019-03-01' AND '2019-04-05 12:00:00'
   GROUP BY b.id, b.numero, f.nom;
   ```

### Étape 2 — Indexer

Créer les index suivants et **re-expliquer** les mêmes requêtes :

```sql
-- ARTICLE
CREATE INDEX idx_article_idfou        ON article(id_fou);       -- filtre/JOINS fréquents
CREATE INDEX idx_article_idfou_prix   ON article(id_fou, prix); -- filtre composé + ORDER BY prix

-- BON
CREATE INDEX idx_bon_date             ON bon(date_cmde);
CREATE INDEX idx_bon_idfou_date       ON bon(id_fou, date_cmde); -- si filtre sur les 2

-- COMPO (tables de liaison)
CREATE INDEX idx_compo_idbon          ON compo(id_bon);
CREATE INDEX idx_compo_idart          ON compo(id_art);

-- FOURNISSEUR (recherche par nom dans TP04)
CREATE INDEX idx_fournisseur_nom      ON fournisseur(nom);
```

Comparez les `EXPLAIN` (avant / après). Attendu : `rows` en nette baisse, `type` meilleur (`range`/`ref`), `key` non‐NULL.

### Étape 3 — Évaluer l’impact “banque”

Sur **banque** :

```sql
EXPLAIN
SELECT cl.nom, cl.prenom, SUM(co.solde) AS encours
FROM client cl
JOIN compte co ON co.id_cli = cl.id
GROUP BY cl.id, cl.nom, cl.prenom
HAVING SUM(co.solde) >= 10000;
```

* Index utiles : `compte(id_cli)` (FK) + éventuellement `client(ville)` si filtres sur ville dans vos variantes.
* Les exemples **banque** et la section `GROUP BY`/`HAVING` sont détaillés dans le support. 

---

## 4) Différenciation pédagogique (3 niveaux)

### Niveau 1 — Découverte (sécurisant)

* Crée `idx_article_idfou` puis relance `EXPLAIN` de la requête 1.
* Observe la colonne **key** (doit = `idx_article_idfou`) et **type** (`ref`/`range` attendu).
* Supprime l’index : `DROP INDEX idx_article_idfou ON article;` et constate la régression.

### Niveau 2 — Standard (professionnalisant)

* Ajoute l’index composite `idx_article_idfou_prix`.
* Prouve son intérêt avec `WHERE id_fou = 2 AND prix BETWEEN …` **et** `ORDER BY prix`.
* Sur `bon`, compare `idx_bon_date` vs `idx_bon_idfou_date` selon tes filtres réels.
* Sur `compo`, mesure l’effet de `idx_compo_idbon` pour calculer les **totaux par bon** (TP04 items m–p). 

### Niveau 3 — Challenge (pour ne pas s’ennuyer)

* Optimise : “**bons sans article**”

  ```sql
  EXPLAIN
  SELECT b.*
  FROM bon b
  WHERE NOT EXISTS (SELECT 1 FROM compo c WHERE c.id_bon = b.id);
  ```

  ➜ Montre l’utilité de `idx_compo_idbon`.
* Cas `LIKE` : compare `WHERE a.designation LIKE 'sachet%'` (index utilisable) vs `LIKE '%sachet%'` (souvent scan).
* Propose un **plan d’index minimal** pour tout **TP04** (liste claire, sans redondance), et justifie‐le par les requêtes.

---

## 5) Mini QCM (évaluation éclair)

1. Un index composite `(id_fou, prix)` peut être utilisé par une requête filtrant **uniquement** sur `prix`.
   ☐ Vrai ☐ **Faux** (la règle du gauche s’applique)

2. Dans `EXPLAIN`, `type = ALL` signifie :
   ☐ Utilisation d’un index couvrant ☐ **Lecture séquentielle complète** ☐ Jointure eq_ref

3. Créer trop d’index… (plusieurs réponses)
   ☐ … accélère toujours les SELECT
   ☐ **… ralentit INSERT/UPDATE/DELETE**
   ☐ **… consomme de l’espace disque**

4. `LIKE 'abc%'` exploite souvent un index BTREE, `LIKE '%abc%'` et `LIKE '%abc'` beaucoup moins.
   ☐ **Vrai** ☐ Faux

5. La PK crée automatiquement…
   ☐ **… un index** ☐ une contrainte CHECK ☐ un trigger

---

## 6) Erreurs fréquentes & parades

* **Indexer une colonne à faible cardinalité** (booléen) : gain faible.
* **Oublier la FK côté N** (ex. `compo.id_bon`) : jointures coûteuses → indexer.
* **Dupliquer la PK** en index simple identique : inutile.
* **Mauvais ordre** dans un composite : l’index n’est pas exploité.
* **Sur-indexer** : écritures plus lentes, maintenance lourde.

---

## 7) Annexes — Rappels du support

* Types d’index vus en cours (**BTREE** par défaut, **HASH** pour `=`) et commandes de base `CREATE/DROP INDEX` + exemples sur `article(id_fou)`. 
* Requêtes d’agrégats / `GROUP BY` / `HAVING` exploitées dans les ateliers (jeu **banque**). 
* Tables et objectifs de **TP04** (requêtes avancées) sur lesquelles on mesure les gains. 

---

### (Option) Pour aller encore plus loin

* Tester `EXPLAIN FORMAT=JSON` pour un diagnostic plus riche.
* Repérer `Using temporary` / `Using filesort` et essayer de les supprimer par index + réécriture de la requête.
* Mesurer des temps réels (attention, petites tables → différences moins visibles).