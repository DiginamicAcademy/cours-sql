# TP récapitulatif SQL

<br>

## <u>Contexte : Gestion des étudiants et des cours avec une relation n..n</u>

Dans ce TP, vous allez manipuler trois tables :

1. **Étudiants** : Informations de base sur les étudiants (nom, date de naissance, etc.).
2. **Cours** : Informations de base sur les cours (titre, code du cours, etc.).
3. **Inscriptions** : Table de relation qui associe les étudiants et les cours (relation n..n).

   ![uml](uml.png)

<div style="page-break-after: always;"></div>

## <u>Étape 1 : Créer la base de données et les tables</u>

1. Créer la base de données: GestionCours
2. Créer la table `Étudiants`
3. Créer la table `Cours`
4. Créer la table `Inscriptions` (table de relation)

Cette table va contenir des clés étrangères pointant à la fois vers la table `Étudiants` et la table `Cours`, définissant la relation n..n entre les deux tables. La réunification de ses 2 clées étrangères deviendront la clé primaire de la table.

<br>

## <u>Étape 2 : Insérer des données dans les tables (Create)</u>

### **2.1 Ajouter des étudiants**

| Nom              | Date de naissance |
|------------------|-------------------|
| Alice Dupont     | 2000-04-12        |
| Bob Martin       | 1999-11-05        |
| Caroline Dubois  | 2001-06-23        |

### **2.2 Ajouter des cours**

| Titre                      | Code du cours  |
|----------------------------|----------------|
| Programmation en Python     | PY101         |
| Mathématiques avancées      | MATH301       |
| Bases de données            | BD202         |

### **2.3 Inscrire des étudiants à des cours (Remplir la table de relation)**

- Alice Dupont est inscrite au cours Programmation en Python et au cours Mathématiques avancées depuis le 1er septembre 2024.
- Bob Martin est inscrit au cours Mathématiques avancées et au cours Bases de données depuis le 2 septembre 2024.
- Caroline Dubois est inscrite au cours Programmation en Python et au cours Bases de données depuis le 3 septembre 2024.

<div style="page-break-after: always;"></div>

## <u>Étape 3 : Lire les données (Read)</u>

1. Afficher tous les étudiants et les cours auxquels ils sont inscrits (avec jointures)
2. Afficher tous les cours et les étudiants inscrits (jointure inverse)
3. Afficher les cours auxquels un étudiant spécifique est inscrit
4. Afficher les étudiants inscrits à un cours spécifique

<br>

## <u>Étape 4 : Mettre à jour des données (Update)</u>

1. Modifier les informations d’un étudiant
2. Modifier la date d’inscription d’un étudiant à un cours

<br>

## <u>Étape 5 : Supprimer des données (Delete)</u>

1. Désinscrire un étudiant d’un cours (supprimer une relation)
2. Supprimer un étudiant et ses inscriptions
3. Supprimer un cours et les inscriptions associées

Pour supprimer un étudiant, vous devrez d'abord supprimer les inscriptions liées en raison des contraintes de clé étrangère.

De la même manière, avant de supprimer un cours, il faut supprimer les inscriptions associées.

<br>

## <u>Étape 6 : Requêtes avancées</u>

1. Compter le nombre d'étudiants inscrits à chaque cours
2. Trouver les étudiants inscrits à plus de deux cours
