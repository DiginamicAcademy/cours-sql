# Chapitre 05 — Mises à jour & suppressions **sécurisées** (transactions, UPDATE/DELETE, …JOIN)

## Objectifs du chapitre
- Mettre à jour et supprimer des données **sans risque** grâce aux **transactions** (`BEGIN/COMMIT/ROLLBACK`) et à une méthode de contrôle. :contentReference[oaicite:0]{index=0}
- Maîtriser `UPDATE` / `DELETE` **avec WHERE** et en **jointure** (`UPDATE ... JOIN`, `DELETE ... JOIN`). :contentReference[oaicite:1]{index=1}
- Réaliser les cas métiers du TP : minuscules/majuscules, remise de 10% sur articles jamais commandés, **doubler les quantités** d’un fournisseur, **nettoyage de texte** (désignation), **purge d’avril 2019**. 

## Prérequis
- Chap. 02 à 04 réalisés (schéma `fournisseur/article/bon/compo` + requêtes).  
- Jeu de données complété par `bon.sql` (commandes datées **2019-02 → 2019-06**). :contentReference[oaicite:3]{index=3}

## Durée indicative
1h30 – 2h.

## Livrables
- Un fichier `tp05.sql` puis `tp06.sql` contenant toutes vos requêtes (mises à jour / suppressions). 

---

## Mise en place (résumé)
1) **N’activez pas** d’emblée `SQL_SAFE_UPDATES = 0`. Dans les TPs d’origine on vous le propose pour déverrouiller les modifications massives ; ici on **adopte une méthode plus sûre** : **transaction + preuve par SELECT**.   
2) Ouvrez `tp05.sql` (puis `tp06.sql`) et travaillez **par blocs** :
   - `BEGIN;`  
   - **Prévisualisation** : un `SELECT` qui montre **exactement** les lignes et colonnes affectées.  
   - `UPDATE`/`DELETE` avec **WHERE** précis (ou …JOIN).  
   - **Contrôle** (SELECT) → `ROLLBACK;` si mauvais, sinon `COMMIT;`.  
   (Rappel **ACID** : une transaction se valide entièrement ou pas du tout.) :contentReference[oaicite:6]{index=6}

---

## Description pas-à-pas

### 1) Rappels express DML
- **UPDATE** modifie une ou plusieurs lignes ; la clause `WHERE` est **indispensable** pour éviter une MAJ globale. :contentReference[oaicite:7]{index=7}  
  `UPDATE table SET col=val WHERE condition;`
- **DELETE** supprime des lignes ; la clause `WHERE` est **indispensable** pour éviter un vidage complet. :contentReference[oaicite:8]{index=8}  
  `DELETE FROM table WHERE condition;`
- Variantes utiles : `UPDATE ... JOIN` et `DELETE ... JOIN` (plus lisibles sur des cas multi-tables).  

> 🧪 **Gabarit sécurisé** :
```sql
BEGIN;

-- 1) Prévisualisation
SELECT ...            -- doit retourner EXACTEMENT les lignes visées

-- 2) Action
UPDATE ... WHERE ...; -- ou DELETE ...

-- 3) Contrôle
SELECT ...

-- 4) Si OK
COMMIT;
-- Sinon
-- ROLLBACK;
````

### 2) Cas “formatage de texte” (minuscules/majuscules)

**a) Mettre en minuscules la désignation de l’article id = 2** (TP05 a.)

```sql
BEGIN;
SELECT id, designation FROM article WHERE id = 2;

UPDATE article
SET designation = LOWER(designation)
WHERE id = 2;

SELECT id, designation FROM article WHERE id = 2;
COMMIT;
```

**b) Mettre en MAJUSCULES les désignations des articles à prix > 10€** (TP05 b.)

```sql
BEGIN;
SELECT id, designation, prix FROM article WHERE prix > 10;

UPDATE article
SET designation = UPPER(designation)
WHERE prix > 10;

SELECT id, designation, prix FROM article WHERE prix > 10;
COMMIT;
```

*(Ces items reprennent fidèlement les objectifs du TP 05.)* 

### 3) Cas “remise de 10% si **jamais commandés**”

TP05 c. propose de baisser de 10% le prix des **articles non présents** dans `compo`. Deux manières :

* **Sous-requête `NOT EXISTS`** (recommandée, claire) :

```sql
BEGIN;
SELECT a.id, a.ref, a.designation, a.prix
FROM article a
WHERE NOT EXISTS (SELECT 1 FROM compo c WHERE c.id_art = a.id);

UPDATE article a
SET a.prix = ROUND(a.prix * 0.90, 2)
WHERE NOT EXISTS (SELECT 1 FROM compo c WHERE c.id_art = a.id);

SELECT a.id, a.ref, a.designation, a.prix
FROM article a
WHERE NOT EXISTS (SELECT 1 FROM compo c WHERE c.id_art = a.id);
COMMIT;
```

* **LEFT JOIN filtré sur `IS NULL`** (équivalent) :

```sql
UPDATE article a
LEFT JOIN compo c ON c.id_art = a.id
SET a.prix = ROUND(a.prix * 0.90, 2)
WHERE c.id_art IS NULL;
```

*(Consigne directement issue du TP05.)* 

### 4) Cas “doubler les quantités” pour **Française d’Imports**

TP05 d. : **doubler `qte`** pour toutes les lignes `compo` dont le **bon** appartient à ce fournisseur.

```sql
BEGIN;
SELECT f.nom, b.numero, a.ref, c.qte
FROM compo c
JOIN bon b        ON b.id     = c.id_bon
JOIN article a    ON a.id     = c.id_art
JOIN fournisseur f ON f.id    = b.id_fou
WHERE f.nom = 'Française d’Imports';

UPDATE compo c
JOIN bon b         ON b.id  = c.id_bon
JOIN fournisseur f ON f.id  = b.id_fou
SET c.qte = c.qte * 2
WHERE f.nom = 'Française d’Imports';

SELECT f.nom, b.numero, a.ref, c.qte
FROM compo c
JOIN bon b ON b.id = c.id_bon
JOIN article a ON a.id = c.id_art
JOIN fournisseur f ON f.id = b.id_fou
WHERE f.nom = 'Française d’Imports';
COMMIT;
```

*(Exigence du TP05.)* 

### 5) Cas “supprimer le texte **entre parenthèses**” dans `designation`

TP05 e. demande un “nettoyage” avec `SUBSTRING`/`POSITION` (alias `LOCATE` en MySQL/MariaDB). Exemple robuste pour **une paire** de parenthèses :

```sql
BEGIN;
-- Prévisualiser les lignes concernées
SELECT id, designation
FROM article
WHERE designation LIKE '%(%)%';

-- Remplacer le segment entre '(' et ')' par vide puis TRIM
UPDATE article
SET designation = TRIM(
  REPLACE(
    designation,
    SUBSTRING(
      designation,
      LOCATE('(', designation),
      LOCATE(')', designation) - LOCATE('(', designation) + 1
    ),
    ''
  )
)
WHERE designation LIKE '%(%)%';

SELECT id, designation
FROM article
WHERE designation LIKE '%(%)%';
COMMIT;
```

> Variante (si disponible) : `REGEXP_REPLACE(designation, '\\s*\\([^)]*\\)', '')`.
> *(Consigne du TP05.)* 

### 6) **Suppressions ciblées** (avril 2019)

TP06 : supprimer d’abord dans `compo` les lignes des **bons d’avril 2019**, puis les bons eux-mêmes. Les dates d’`avril 2019` figurent dans `bon.sql` (ex. `2019-04-03 17:30:00`, `2019-04-05 11:40:00`).

**Version 2-étapes (FK *sans* cascade)** — **recommandée** pour comprendre l’ordre :

```sql
BEGIN;
-- Lignes compo d'avril
SELECT c.*
FROM compo c
JOIN bon b ON b.id = c.id_bon
WHERE b.date_cmde >= '2019-04-01' AND b.date_cmde < '2019-05-01';

DELETE c
FROM compo c
JOIN bon b ON b.id = c.id_bon
WHERE b.date_cmde >= '2019-04-01' AND b.date_cmde < '2019-05-01';

-- Puis les bons d'avril
SELECT b.*
FROM bon b
WHERE b.date_cmde >= '2019-04-01' AND b.date_cmde < '2019-05-01';

DELETE FROM bon
WHERE date_cmde >= '2019-04-01' AND date_cmde < '2019-05-01';
COMMIT;
```

**Version “1 seul DELETE”** si votre FK `compo.id_bon → bon.id` est en **`ON DELETE CASCADE`** : il suffit de supprimer les `bon` d’avril, `compo` suivra. (Selon votre DDL.)
*(Consignes et astuce en cohérence avec TP06.)* 

---

## Pour aller plus loin (hors tronc commun)

* **`UPDATE ... JOIN`** vs **sous-requêtes** : comparez lisibilité et performances sur vos cas.
* **Soft-delete** : ajouter une colonne `status` (ex. `actif`/`archivé`) au lieu de supprimer physiquement, et adapter les requêtes.
* **Transactions & isolation** (culture G) : lien avec l’**ACIDité** évoquée en cours. 