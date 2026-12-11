## Exercices intégrés (multi-niveaux)

### Niveau 1 (tronc commun – phpMyAdmin)

1. Créez `compta2` (utf8mb4).
2. Créez l’utilisateur `cfa`@`localhost` et connectez-vous avec lui. 
3. Importez `banque.sql`, puis vérifiez avec `SELECT` simples (tri par nom, filtre sur ville). 

### Niveau 2 (+ – ligne de commande)

1. Ouvrez un terminal et connectez-vous : `mysql -u root -p`
2. Reproduisez la création de `compta2` + utilisateur via CLI (mêmes commandes SQL). 
3. Importez `banque.sql` en CLI : `mysql -u cfa -p compta2 < banque.sql` (selon OS).

### Niveau 3 (++) — Collations & contrôle qualité

1. Créez **une 2ᵉ base** `compta2_bin` en `utf8mb4_bin`.
2. Importez `banque.sql` dans la 2ᵉ base et comparez des tris/LIKE insensibles vs sensibles à la casse/accents (démo collations `_ci` vs `_bin`). 
