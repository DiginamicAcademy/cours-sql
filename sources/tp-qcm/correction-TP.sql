--
-- Étape 1 : Créer la base de données et les tables
--

-- 1.1 Créer la base de données: GestionCours
DROP DATABASE IF EXISTS GestionCours;
CREATE DATABASE GestionCours;
USE GestionCours;

-- 1.2 Créer la table `Étudiants`
CREATE TABLE Etudiants (
    id INT PRIMARY KEY AUTO_INCREMENT,
    nom VARCHAR(100),
    date_naissance DATE
);

-- 1.3 Créer la table `Cours`
CREATE TABLE Cours (
    id INT PRIMARY KEY AUTO_INCREMENT,
    titre VARCHAR(100),
    code_cours VARCHAR(10) UNIQUE
);

-- 1.4 Créer la table `Inscriptions` (table de relation)
CREATE TABLE Inscriptions (
    etudiant_id INT,
    cours_id INT,
    date_inscription DATE,
    PRIMARY KEY (etudiant_id, cours_id),
    FOREIGN KEY (etudiant_id) REFERENCES Etudiants(id),
    FOREIGN KEY (cours_id) REFERENCES Cours(id)
);

--
-- Étape 2 : Insérer des données dans les tables (Create)
--

-- 2.1 Ajouter des étudiants
INSERT INTO Etudiants (nom, date_naissance) 
VALUES 
('Alice Dupont', '2000-04-12'),
('Bob Martin', '1999-11-05'),
('Caroline Dubois', '2001-06-23');

-- 2.2 Ajouter des cours
INSERT INTO Cours (titre, code_cours) 
VALUES 
('Programmation en Python', 'PY101'),
('Mathématiques avancées', 'MATH301'),
('Bases de données', 'BD202');

-- 2.3 Inscrire des étudiants à des cours (Remplir la table de relation)
INSERT INTO Inscriptions (etudiant_id, cours_id, date_inscription) 
VALUES 
(1, 1, '2024-09-01'),  -- Alice suit Programmation en Python
(1, 2, '2024-09-01'),  -- Alice suit Mathématiques avancées
(2, 2, '2024-09-02'),  -- Bob suit Mathématiques avancées
(2, 3, '2024-09-02'),  -- Bob suit Bases de données
(3, 1, '2024-09-03'),  -- Caroline suit Programmation en Python
(3, 3, '2024-09-03');  -- Caroline suit Bases de données

--
-- Étape 3 : Lire les données (Read)
--

-- 3.1 Afficher tous les étudiants et les cours auxquels ils sont inscrits (avec jointures)
SELECT Etudiants.nom AS Nom_etudiant, Cours.titre AS Cours_suivi, Inscriptions.date_inscription
FROM Inscriptions
JOIN Etudiants ON Inscriptions.etudiant_id = Etudiants.id
JOIN Cours ON Inscriptions.cours_id = Cours.id;

-- 3.2 Afficher tous les cours et les étudiants inscrits (jointure inverse)
SELECT Cours.titre AS Cours, Etudiants.nom AS Nom_etudiant, Inscriptions.date_inscription
FROM Inscriptions
JOIN Cours ON Inscriptions.cours_id = Cours.id
JOIN Etudiants ON Inscriptions.etudiant_id = Etudiants.id;

-- 3.3 Afficher les cours auxquels un étudiant spécifique est inscrit
SELECT Cours.titre, Inscriptions.date_inscription
FROM Inscriptions
JOIN Cours ON Inscriptions.cours_id = Cours.id
WHERE Inscriptions.etudiant_id = 1;  -- Affiche les cours de l'étudiant avec id 1 (Alice)

-- 3.4 Afficher les étudiants inscrits à un cours spécifique
SELECT Etudiants.nom, Inscriptions.date_inscription
FROM Inscriptions
JOIN Etudiants ON Inscriptions.etudiant_id = Etudiants.id
WHERE Inscriptions.cours_id = 3;  -- Affiche les étudiants du cours avec id 3 (Bases de données)

--
-- Étape 4 : Mettre à jour des données (Update)
--

-- 4.1 Modifier les informations d’un étudiant
UPDATE Etudiants
SET nom = 'Alice Durand'
WHERE id = 1;

-- 4.2 Modifier la date d’inscription d’un étudiant à un cours
UPDATE Inscriptions
SET date_inscription = '2024-09-10'
WHERE etudiant_id = 1 AND cours_id = 1;

--
-- Étape 5 : Supprimer des données (Delete)
--

-- 5.1 Désinscrire un étudiant d’un cours (supprimer une relation)
DELETE FROM Inscriptions
WHERE etudiant_id = 2 AND cours_id = 3;  -- Bob est désinscrit de Bases de données

-- 5.2 Supprimer un étudiant et ses inscriptions
-- 5.2.a Supprimer les inscriptions de l'étudiant
DELETE FROM Inscriptions
WHERE etudiant_id = 2;  -- Suppression des inscriptions de Bob

-- 5.2.b Supprimer l'étudiant
DELETE FROM Etudiants
WHERE id = 2;  -- Suppression de Bob

-- 5.3 Supprimer un cours et les inscriptions associées
-- 5.3.a Supprimer les inscriptions au cours
DELETE FROM Inscriptions
WHERE cours_id = 3;  -- Suppression des inscriptions au cours "Bases de données"

-- 5.3.b Supprimer le cours
DELETE FROM Cours
WHERE id = 3;  -- Suppression du cours "Bases de données"

--
-- Étape 6 : Requêtes avancées
--

-- 6.1 Compter le nombre d'étudiants inscrits à chaque cours
SELECT Cours.titre, COUNT(Inscriptions.etudiant_id) AS nb_etudiants
FROM Cours
LEFT JOIN Inscriptions ON Cours.id = Inscriptions.cours_id
GROUP BY Cours.titre;

-- 6.2 Trouver les étudiants inscrits à plus de deux cours
SELECT Etudiants.nom, COUNT(Inscriptions.cours_id) AS nb_cours
FROM Etudiants
JOIN Inscriptions ON Etudiants.id = Inscriptions.etudiant_id
GROUP BY Etudiants.nom
HAVING COUNT(Inscriptions.cours_id) > 2;