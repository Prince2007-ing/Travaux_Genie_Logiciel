-- ============================================================================
-- PROJET   : Dispositif de gestion integree - Africa Business Sarl
-- MODULE   : Genie Logiciel (TP) - UNSTIM / ENSGMM
-- AUTEUR   : Prince Bignon DJOMAMOU
-- ENCADRANT: Dr CAPO-CHICHI Gilbert Medard Coffi
-- SGBD     : MySQL 8.0 ou superieur (InnoDB, utf8mb4)
-- EXECUTION: mysql -u root -p < africa_business.sql
-- CONTENU  : 1) Creation de la BD et des tables (MPD)   2) Insertion des donnees
--            3) Requetes de gestion                      4) Administration/securite
--            5) Sauvegarde complete et restauration dans la base "test"
-- ============================================================================

-- ============================================================================
-- PARTIE 1 : CREATION DE LA BASE DE DONNEES ET DES TABLES (MPD)
-- ============================================================================

-- Attention : cette ligne supprime la base si elle existe deja (re-execution du TP)
DROP DATABASE IF EXISTS africa_business;
CREATE DATABASE africa_business
  CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE africa_business;

-- ---------- Table SERVICE : services de l'entreprise ----------
CREATE TABLE service (
  id_service     INT AUTO_INCREMENT PRIMARY KEY,
  nom_service    VARCHAR(60)  NOT NULL UNIQUE,
  responsabilite VARCHAR(150)
) ENGINE=InnoDB;

-- ---------- Table EMPLOYE : agents de l'entreprise ----------
CREATE TABLE employe (
  id_employe INT AUTO_INCREMENT PRIMARY KEY,
  nom        VARCHAR(50)  NOT NULL,
  prenom     VARCHAR(80)  NOT NULL,
  adresse    VARCHAR(120),
  telephone  VARCHAR(20)  NOT NULL UNIQUE,
  fonction   VARCHAR(60)  NOT NULL,
  id_service INT          NOT NULL,
  CONSTRAINT fk_employe_service FOREIGN KEY (id_service)
    REFERENCES service(id_service) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ---------- Table CLIENT ----------
-- Le telephone UNIQUE evite que plusieurs employes enregistrent le meme client
CREATE TABLE client (
  id_client     INT AUTO_INCREMENT PRIMARY KEY,
  nom_client    VARCHAR(100) NOT NULL,
  adresse       VARCHAR(120),
  telephone     VARCHAR(20)  NOT NULL UNIQUE,
  email         VARCHAR(100) UNIQUE,
  date_creation DATE NOT NULL DEFAULT (CURRENT_DATE)
) ENGINE=InnoDB;

-- ---------- Table FOURNISSEUR ----------
CREATE TABLE fournisseur (
  id_fournisseur  INT AUTO_INCREMENT PRIMARY KEY,
  nom_fournisseur VARCHAR(100) NOT NULL,
  adresse         VARCHAR(120),
  telephone       VARCHAR(20)  NOT NULL UNIQUE,
  email           VARCHAR(100) UNIQUE
) ENGINE=InnoDB;

-- ---------- Table CATEGORIE ----------
CREATE TABLE categorie (
  id_categorie INT AUTO_INCREMENT PRIMARY KEY,
  libelle      VARCHAR(60) NOT NULL UNIQUE
) ENGINE=InnoDB;

-- ---------- Table PRODUIT (contient la quantite en stock) ----------
CREATE TABLE produit (
  id_produit     INT AUTO_INCREMENT PRIMARY KEY,
  reference      VARCHAR(20)  NOT NULL UNIQUE,
  designation    VARCHAR(120) NOT NULL,
  id_categorie   INT          NOT NULL,
  prix_achat     DECIMAL(12,2) NOT NULL CHECK (prix_achat >= 0),
  prix_vente     DECIMAL(12,2) NOT NULL CHECK (prix_vente >= 0),
  quantite_stock INT NOT NULL DEFAULT 0 CHECK (quantite_stock >= 0),
  seuil_alerte   INT NOT NULL DEFAULT 5,
  CONSTRAINT fk_produit_categorie FOREIGN KEY (id_categorie)
    REFERENCES categorie(id_categorie) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ---------- Table COMMANDE_FOURNISSEUR ----------
CREATE TABLE commande_fournisseur (
  id_commande    INT AUTO_INCREMENT PRIMARY KEY,
  date_commande  DATE NOT NULL,
  statut         ENUM('En cours','Reçue','Annulée') NOT NULL DEFAULT 'En cours',
  id_fournisseur INT NOT NULL,
  id_employe     INT NOT NULL,   -- agent du service Achat qui passe la commande
  CONSTRAINT fk_cmd_fournisseur FOREIGN KEY (id_fournisseur)
    REFERENCES fournisseur(id_fournisseur) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_cmd_employe FOREIGN KEY (id_employe)
    REFERENCES employe(id_employe) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ---------- Table LIGNE_COMMANDE (association COMMANDE - PRODUIT) ----------
CREATE TABLE ligne_commande (
  id_commande INT NOT NULL,
  id_produit  INT NOT NULL,
  quantite    INT NOT NULL CHECK (quantite > 0),
  prix_achat  DECIMAL(12,2) NOT NULL CHECK (prix_achat >= 0),
  PRIMARY KEY (id_commande, id_produit),
  CONSTRAINT fk_lc_commande FOREIGN KEY (id_commande)
    REFERENCES commande_fournisseur(id_commande) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_lc_produit FOREIGN KEY (id_produit)
    REFERENCES produit(id_produit) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ---------- Table VENTE ----------
CREATE TABLE vente (
  id_vente   INT AUTO_INCREMENT PRIMARY KEY,
  date_vente DATE NOT NULL,
  id_client  INT NOT NULL,
  id_employe INT NOT NULL,       -- commercial qui realise la vente
  CONSTRAINT fk_vente_client FOREIGN KEY (id_client)
    REFERENCES client(id_client) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_vente_employe FOREIGN KEY (id_employe)
    REFERENCES employe(id_employe) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ---------- Table LIGNE_VENTE (association VENTE - PRODUIT ; composition) ----------
-- prix_unitaire est copie au moment de la vente (historique des prix)
CREATE TABLE ligne_vente (
  id_vente      INT NOT NULL,
  id_produit    INT NOT NULL,
  quantite      INT NOT NULL CHECK (quantite > 0),
  prix_unitaire DECIMAL(12,2) NOT NULL CHECK (prix_unitaire >= 0),
  PRIMARY KEY (id_vente, id_produit),
  CONSTRAINT fk_lv_vente FOREIGN KEY (id_vente)
    REFERENCES vente(id_vente) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_lv_produit FOREIGN KEY (id_produit)
    REFERENCES produit(id_produit) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ---------- Table FACTURE (une vente = une facture : relation 1-1) ----------
CREATE TABLE facture (
  id_facture      INT AUTO_INCREMENT PRIMARY KEY,
  numero_facture  VARCHAR(20)   NOT NULL UNIQUE,
  date_facture    DATE          NOT NULL,
  montant_total   DECIMAL(14,2) NOT NULL CHECK (montant_total >= 0),
  statut_paiement ENUM('Impayée','Partielle','Payée') NOT NULL DEFAULT 'Impayée',
  id_vente        INT NOT NULL UNIQUE,
  CONSTRAINT fk_facture_vente FOREIGN KEY (id_vente)
    REFERENCES vente(id_vente) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ---------- Table PAIEMENT (une facture peut etre payee en plusieurs fois) ----------
CREATE TABLE paiement (
  id_paiement   INT AUTO_INCREMENT PRIMARY KEY,
  date_paiement DATE NOT NULL,
  montant       DECIMAL(14,2) NOT NULL CHECK (montant > 0),
  mode_paiement ENUM('Espèces','Mobile Money','Virement','Chèque') NOT NULL,
  id_facture    INT NOT NULL,
  id_employe    INT NOT NULL,    -- comptable qui enregistre le paiement
  CONSTRAINT fk_paiement_facture FOREIGN KEY (id_facture)
    REFERENCES facture(id_facture) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_paiement_employe FOREIGN KEY (id_employe)
    REFERENCES employe(id_employe) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ---------- Index pour accelerer les recherches et les etats ----------
CREATE INDEX idx_vente_date     ON vente(date_vente);
CREATE INDEX idx_lv_produit     ON ligne_vente(id_produit);
CREATE INDEX idx_paiement_date  ON paiement(date_paiement);

-- ============================================================================
-- OBJETS PROGRAMMES : triggers, procedure, vue
-- ============================================================================
DELIMITER $$

-- Trigger 1 : refuse une ligne de vente si le stock est insuffisant
-- (etape "le dispositif verifie le stock" du diagramme de sequence)
CREATE TRIGGER trg_ligne_vente_verif_stock
BEFORE INSERT ON ligne_vente
FOR EACH ROW
BEGIN
  DECLARE v_stock INT;
  SELECT quantite_stock INTO v_stock
    FROM produit WHERE id_produit = NEW.id_produit FOR UPDATE;
  IF v_stock < NEW.quantite THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Stock insuffisant pour ce produit';
  END IF;
END$$

-- Trigger 2 : met a jour le stock apres chaque ligne de vente
-- (etape "le dispositif met a jour le stock")
CREATE TRIGGER trg_ligne_vente_maj_stock
AFTER INSERT ON ligne_vente
FOR EACH ROW
BEGIN
  UPDATE produit
     SET quantite_stock = quantite_stock - NEW.quantite
   WHERE id_produit = NEW.id_produit;
END$$

-- Trigger 3 : quand une commande fournisseur passe a "Reçue", le stock augmente
CREATE TRIGGER trg_commande_reception
AFTER UPDATE ON commande_fournisseur
FOR EACH ROW
BEGIN
  IF NEW.statut = 'Reçue' AND OLD.statut <> 'Reçue' THEN
    UPDATE produit p
      JOIN ligne_commande lc ON lc.id_produit = p.id_produit
       SET p.quantite_stock = p.quantite_stock + lc.quantite
     WHERE lc.id_commande = NEW.id_commande;
  END IF;
END$$

-- Trigger 4 : met a jour le statut de la facture apres chaque paiement
CREATE TRIGGER trg_paiement_maj_facture
AFTER INSERT ON paiement
FOR EACH ROW
BEGIN
  DECLARE v_total DECIMAL(14,2);
  DECLARE v_paye  DECIMAL(14,2);
  SELECT montant_total INTO v_total FROM facture WHERE id_facture = NEW.id_facture;
  SELECT SUM(montant)  INTO v_paye  FROM paiement WHERE id_facture = NEW.id_facture;
  UPDATE facture
     SET statut_paiement = CASE
           WHEN v_paye >= v_total THEN 'Payée'
           WHEN v_paye > 0        THEN 'Partielle'
           ELSE 'Impayée' END
   WHERE id_facture = NEW.id_facture;
END$$

-- Procedure : genere automatiquement la facture d'une vente
-- (etape "le dispositif genere la facture")
CREATE PROCEDURE sp_generer_facture(IN p_id_vente INT)
BEGIN
  INSERT INTO facture (numero_facture, date_facture, montant_total, id_vente)
  SELECT CONCAT('FAC-', YEAR(v.date_vente), '-', LPAD(v.id_vente, 4, '0')),
         v.date_vente,
         SUM(lv.quantite * lv.prix_unitaire),
         v.id_vente
    FROM vente v
    JOIN ligne_vente lv ON lv.id_vente = v.id_vente
   WHERE v.id_vente = p_id_vente
   GROUP BY v.id_vente, v.date_vente;
END$$

DELIMITER ;

-- Vue : situation financiere de chaque facture (montant, paye, reste a payer)
CREATE VIEW v_situation_facture AS
SELECT f.id_facture, f.numero_facture, f.date_facture, c.nom_client,
       f.montant_total,
       COALESCE(SUM(p.montant), 0)                    AS total_paye,
       f.montant_total - COALESCE(SUM(p.montant), 0)  AS reste_a_payer,
       f.statut_paiement
  FROM facture f
  JOIN vente  v ON v.id_vente  = f.id_vente
  JOIN client c ON c.id_client = v.id_client
  LEFT JOIN paiement p ON p.id_facture = f.id_facture
 GROUP BY f.id_facture, f.numero_facture, f.date_facture, c.nom_client,
          f.montant_total, f.statut_paiement;

-- ============================================================================
-- PARTIE 2 : INSERTION DES DONNEES DE TEST
-- ============================================================================
USE africa_business;

-- ---------- Services ----------
INSERT INTO service (id_service, nom_service, responsabilite) VALUES
(1, 'Direction générale',     'Supervise l''entreprise'),
(2, 'Service commercial',     'Gestion des clients et des ventes'),
(3, 'Service Achat',          'Approvisionnement en marchandises'),
(4, 'Magasin',                'Gestion des produits et des stocks'),
(5, 'Comptabilité',           'Gestion des paiements et des recettes'),
(6, 'Ressources humaines',    'Gestion des employés');

-- ---------- Employes ----------
INSERT INTO employe (id_employe, nom, prenom, adresse, telephone, fonction, id_service) VALUES
(1, 'AGBO',      'Koffi',    'Cotonou, Haie Vive',     '0197000001', 'Directeur général',    1),
(2, 'HOUNKPATIN','Marie',    'Cotonou, Fidjrossè',     '0197000002', 'Commerciale',          2),
(3, 'ADJOVI',    'Serge',    'Abomey-Calavi, Godomey', '0197000003', 'Commercial',           2),
(4, 'TOGNON',    'Clarisse', 'Cotonou, Akpakpa',       '0197000004', 'Responsable achats',   3),
(5, 'SOSSOU',    'Ibrahim',  'Cotonou, Gbégamey',      '0197000005', 'Responsable magasin',  4),
(6, 'DOSSOU',    'Aline',    'Porto-Novo, Ouando',     '0197000006', 'Comptable',            5),
(7, 'AKPO',      'Damien',   'Cotonou, Cadjehoun',     '0197000007', 'Responsable RH',       6),
(8, 'BIAOU',     'Fatima',   'Abomey-Calavi, Togba',   '0197000008', 'Commerciale',          2);

-- ---------- Categories ----------
INSERT INTO categorie (id_categorie, libelle) VALUES
(1, 'Ordinateurs'), (2, 'Périphériques'), (3, 'Fournitures bureautiques'),
(4, 'Réseau et énergie'), (5, 'Consommables d''impression');

-- ---------- Clients ----------
INSERT INTO client (id_client, nom_client, adresse, telephone, email, date_creation) VALUES
(1, 'Ets KPADE et Fils',      'Cotonou, Ganhi',       '0196100001', 'kpade@example.bj',     '2026-08-01'),
(2, 'Cabinet LAWSON',         'Cotonou, Zogbo',       '0196100002', 'lawson@example.bj',    '2026-08-05'),
(3, 'École Les Palmiers',     'Abomey-Calavi',        '0196100003', 'palmiers@example.bj',  '2026-08-20'),
(4, 'Gérard AHOUANDJINOU',    'Porto-Novo',           '0196100004', NULL,                   '2026-09-15'),
(5, 'Pharmacie La Grâce',     'Cotonou, Agla',        '0196100005', 'lagrace@example.bj',   '2026-09-25'),
(6, 'Mairie de Sèmè-Podji',   'Sèmè-Podji',           '0196100006', 'mairie@example.bj',    '2026-10-10'),
(7, 'Sandra TCHIBOZO',        'Cotonou, Jéricho',     '0196100007', NULL,                   '2026-11-02');

-- ---------- Fournisseurs ----------
INSERT INTO fournisseur (id_fournisseur, nom_fournisseur, adresse, telephone, email) VALUES
(1, 'TechImport Bénin',      'Cotonou, Zone industrielle', '0195200001', 'contact@techimport.example'),
(2, 'Office Plus Cotonou',   'Cotonou, Dantokpa',          '0195200002', 'ventes@officeplus.example'),
(3, 'Global Computers Sarl', 'Cotonou, Missébo',           '0195200003', 'info@globalcomputers.example'),
(4, 'Papeterie Moderne',     'Porto-Novo, Centre',         '0195200004', 'papeterie@moderne.example');

-- ---------- Produits (stock initial avant receptions) ----------
INSERT INTO produit (id_produit, reference, designation, id_categorie, prix_achat, prix_vente, quantite_stock, seuil_alerte) VALUES
(1,  'ORD-001', 'Ordinateur portable HP 15',     1, 280000, 350000,  30, 5),
(2,  'ORD-002', 'Ordinateur de bureau Dell',     1, 250000, 320000,  20, 5),
(3,  'PER-001', 'Souris sans fil Logitech',      2,   4500,   7500, 100, 20),
(4,  'PER-002', 'Clavier USB',                   2,   6000,   9500,  80, 15),
(5,  'PER-003', 'Imprimante Canon',              2,  90000, 125000,  15, 3),
(6,  'FOU-001', 'Ramette papier A4',             3,   2500,   3500, 300, 50),
(7,  'FOU-002', 'Stylos (boîte de 50)',          3,   3000,   4500, 120, 20),
(8,  'CON-001', 'Cartouche d''encre HP',         5,  12000,  18000,  60, 10),
(9,  'RES-001', 'Routeur WiFi TP-Link',          4,  15000,  24000,  25, 5),
(10, 'PER-004', 'Disque dur externe 1 To',       2,  30000,  42000,  40, 8),
(11, 'FOU-003', 'Agrafeuse professionnelle',     3,   2000,   3500,  50, 10),
(12, 'RES-002', 'Onduleur 650 VA',               4,  28000,  40000,  18, 5);

-- ---------- Commandes fournisseurs (statut initial : En cours) ----------
INSERT INTO commande_fournisseur (id_commande, date_commande, statut, id_fournisseur, id_employe) VALUES
(1, '2026-08-20', 'En cours', 1, 4),
(2, '2026-09-15', 'En cours', 2, 4),
(3, '2026-10-25', 'En cours', 3, 4),
(4, '2026-11-30', 'En cours', 1, 4);

INSERT INTO ligne_commande (id_commande, id_produit, quantite, prix_achat) VALUES
(1, 1, 20, 280000), (1, 2, 10, 250000),
(2, 6, 200, 2500),  (2, 7, 50, 3000),  (2, 11, 20, 2000),
(3, 5, 10, 90000),  (3, 9, 10, 15000), (3, 12, 10, 28000),
(4, 3, 100, 4500);

-- ---------- Ventes et lignes de vente ----------
-- Les triggers verifient le stock et le mettent a jour automatiquement.
INSERT INTO vente (id_vente, date_vente, id_client, id_employe) VALUES
(1,  '2026-09-03', 1, 2),
(2,  '2026-09-10', 2, 3),
(3,  '2026-09-18', 3, 2),
(4,  '2026-10-02', 1, 8),
(5,  '2026-10-09', 4, 3),
(6,  '2026-10-20', 5, 8),
(7,  '2026-11-05', 1, 2),
(8,  '2026-11-12', 2, 3),
(9,  '2026-11-21', 3, 2),
(10, '2026-11-28', 6, 8);

INSERT INTO ligne_vente (id_vente, id_produit, quantite, prix_unitaire) VALUES
(1, 1, 2, 350000), (1, 3, 3, 7500),
(2, 6, 20, 3500),  (2, 7, 10, 4500),
(3, 2, 5, 320000), (3, 4, 5, 9500),  (3, 3, 5, 7500),
(4, 5, 2, 125000), (4, 8, 4, 18000),
(5, 1, 1, 350000), (5, 10, 1, 42000),
(6, 6, 10, 3500),  (6, 8, 6, 18000), (6, 7, 5, 4500),
(7, 9, 3, 24000),  (7, 3, 10, 7500),
(8, 4, 10, 9500),  (8, 3, 8, 7500),
(9, 1, 3, 350000),
(10, 5, 1, 125000),(10, 6, 5, 3500);

-- Test (a decommenter) : ce test doit echouer avec "Stock insuffisant"
-- INSERT INTO ligne_vente VALUES (10, 12, 999, 40000);

-- ---------- Generation des factures (une par vente) ----------
CALL sp_generer_facture(1);
CALL sp_generer_facture(2);
CALL sp_generer_facture(3);
CALL sp_generer_facture(4);
CALL sp_generer_facture(5);
CALL sp_generer_facture(6);
CALL sp_generer_facture(7);
CALL sp_generer_facture(8);
CALL sp_generer_facture(9);
CALL sp_generer_facture(10);

-- ---------- Paiements (certains complets, d'autres partiels ou absents) ----------
-- Factures 6 et 10 : aucun paiement (impayees)
INSERT INTO paiement (date_paiement, montant, mode_paiement, id_facture, id_employe) VALUES
('2026-09-03',  722500, 'Virement',     1, 6),
('2026-09-10',  115000, 'Espèces',      2, 6),
('2026-09-18', 1000000, 'Chèque',       3, 6),
('2026-10-05',  685000, 'Virement',     3, 6),
('2026-10-02',  150000, 'Espèces',      4, 6),
('2026-10-09',  392000, 'Mobile Money', 5, 6),
('2026-11-05',  100000, 'Mobile Money', 7, 6),
('2026-11-12',  155000, 'Espèces',      8, 6),
('2026-11-21',  500000, 'Virement',     9, 6);

-- ---------- Reception de commandes : le stock augmente via le trigger ----------
UPDATE commande_fournisseur SET statut = 'Reçue' WHERE id_commande IN (1, 2, 3);

-- ---------- Illustration CRUD : modification et suppression ----------
-- Modification : correction de l'adresse d'un client
UPDATE client SET adresse = 'Cotonou, Ganhi (près du marché)' WHERE id_client = 1;
-- Suppression : un client sans achat peut etre supprime (ici un client de test)
INSERT INTO client (nom_client, adresse, telephone) VALUES ('Client de test', 'Cotonou', '0196999999');
DELETE FROM client WHERE telephone = '0196999999';
-- Consultation
SELECT * FROM client;

-- ============================================================================
-- PARTIE 3 : REQUETES DE GESTION (ETATS)
-- ============================================================================
USE africa_business;

-- Q1 : les 5 produits les plus vendus (en quantite)
SELECT p.id_produit, p.designation, SUM(lv.quantite) AS quantite_vendue
  FROM produit p
  JOIN ligne_vente lv ON lv.id_produit = p.id_produit
 GROUP BY p.id_produit, p.designation
 ORDER BY quantite_vendue DESC
 LIMIT 5;

-- Q2 : les clients ayant effectue moins de 3 achats (LEFT JOIN pour inclure ceux a 0 achat)
SELECT c.id_client, c.nom_client, COUNT(v.id_vente) AS nombre_achats
  FROM client c
  LEFT JOIN vente v ON v.id_client = c.id_client
 GROUP BY c.id_client, c.nom_client
HAVING COUNT(v.id_vente) < 3
 ORDER BY nombre_achats, c.nom_client;

-- Q3 : montant total des ventes par commercial (somme des lignes de vente)
SELECT e.id_employe, CONCAT(e.prenom, ' ', e.nom) AS commercial,
       COUNT(DISTINCT v.id_vente)                    AS nombre_ventes,
       COALESCE(SUM(lv.quantite * lv.prix_unitaire), 0) AS montant_total_ventes
  FROM employe e
  LEFT JOIN vente v        ON v.id_employe = e.id_employe
  LEFT JOIN ligne_vente lv ON lv.id_vente  = v.id_vente
 WHERE e.id_service = (SELECT id_service FROM service WHERE nom_service = 'Service commercial')
 GROUP BY e.id_employe, e.prenom, e.nom
 ORDER BY montant_total_ventes DESC;

-- Q4 : les fournisseurs de l'entreprise
SELECT id_fournisseur, nom_fournisseur, adresse, telephone, email
  FROM fournisseur
 ORDER BY nom_fournisseur;

-- Q5 : les produits qui n'ont jamais ete vendus
SELECT p.id_produit, p.designation, p.quantite_stock
  FROM produit p
  LEFT JOIN ligne_vente lv ON lv.id_produit = p.id_produit
 WHERE lv.id_produit IS NULL;

-- Q6 : les factures impayees ou partiellement payees
SELECT numero_facture, date_facture, nom_client, montant_total,
       total_paye, reste_a_payer, statut_paiement
  FROM v_situation_facture
 WHERE reste_a_payer > 0
 ORDER BY date_facture;

-- Q7 : le montant total des paiements recus
SELECT SUM(montant) AS total_paiements_recus FROM paiement;

-- Q8 : les ventes realisees entre deux dates (a adapter)
SELECT v.id_vente, v.date_vente, c.nom_client,
       CONCAT(e.prenom, ' ', e.nom)       AS commercial,
       SUM(lv.quantite * lv.prix_unitaire) AS montant_vente
  FROM vente v
  JOIN client c       ON c.id_client  = v.id_client
  JOIN employe e      ON e.id_employe = v.id_employe
  JOIN ligne_vente lv ON lv.id_vente  = v.id_vente
 WHERE v.date_vente BETWEEN '2026-10-01' AND '2026-11-15'
 GROUP BY v.id_vente, v.date_vente, c.nom_client, e.prenom, e.nom
 ORDER BY v.date_vente;

-- Q9 : le meilleur client selon le montant total de ses achats
SELECT c.id_client, c.nom_client,
       SUM(lv.quantite * lv.prix_unitaire) AS total_achats
  FROM client c
  JOIN vente v        ON v.id_client = c.id_client
  JOIN ligne_vente lv ON lv.id_vente = v.id_vente
 GROUP BY c.id_client, c.nom_client
 ORDER BY total_achats DESC
 LIMIT 1;

-- Q10 : chiffre d'affaires de chaque commercial (montants factures et encaisses)
SELECT e.id_employe, CONCAT(e.prenom, ' ', e.nom) AS commercial,
       COALESCE(SUM(f.montant_total), 0)                    AS chiffre_affaires_facture,
       COALESCE(SUM(f.montant_total - s.reste_a_payer), 0)  AS montant_encaisse
  FROM employe e
  LEFT JOIN vente v ON v.id_employe = e.id_employe
  LEFT JOIN facture f ON f.id_vente = v.id_vente
  LEFT JOIN v_situation_facture s ON s.id_facture = f.id_facture
 WHERE e.id_service = (SELECT id_service FROM service WHERE nom_service = 'Service commercial')
 GROUP BY e.id_employe, e.prenom, e.nom
 ORDER BY chiffre_affaires_facture DESC;

-- ---------- Etats complementaires demandes dans l'analyse des besoins ----------

-- Q11 : etat du stock avec alerte de reapprovisionnement
SELECT p.id_produit, p.designation, p.quantite_stock, p.seuil_alerte,
       CASE WHEN p.quantite_stock <= p.seuil_alerte THEN 'A réapprovisionner'
            ELSE 'OK' END AS etat_stock
  FROM produit p
 ORDER BY p.quantite_stock;

-- Q12 : recettes journalieres (paiements encaisses par jour)
SELECT date_paiement AS jour, SUM(montant) AS recette_journaliere
  FROM paiement
 GROUP BY date_paiement
 ORDER BY date_paiement;

-- Q13 : recettes mensuelles
SELECT DATE_FORMAT(date_paiement, '%Y-%m') AS mois, SUM(montant) AS recette_mensuelle
  FROM paiement
 GROUP BY DATE_FORMAT(date_paiement, '%Y-%m')
 ORDER BY mois;

-- Q14 : detail d'une facture (ici la facture n°3) pour impression
SELECT f.numero_facture, f.date_facture, c.nom_client,
       p.designation, lv.quantite, lv.prix_unitaire,
       lv.quantite * lv.prix_unitaire AS montant_ligne
  FROM facture f
  JOIN vente v        ON v.id_vente    = f.id_vente
  JOIN client c       ON c.id_client   = v.id_client
  JOIN ligne_vente lv ON lv.id_vente   = v.id_vente
  JOIN produit p      ON p.id_produit  = lv.id_produit
 WHERE f.id_facture = 3;

-- ============================================================================
-- PARTIE 4 : ADMINISTRATION ET SECURISATION DE LA BASE DE DONNEES
-- (a executer avec un compte administrateur, ex. root ; MySQL 8.0+)
-- ============================================================================

-- ---------- 1) Roles : un role par acteur (principe du moindre privilege) ----------
CREATE ROLE IF NOT EXISTS 'role_dg', 'role_commercial', 'role_achat',
                          'role_magasin', 'role_compta', 'role_rh', 'role_admin_bd';

-- Direction generale : consultation seule de toutes les donnees (tableaux de bord)
GRANT SELECT ON africa_business.* TO 'role_dg';

-- Service commercial : gere clients, ventes, lignes de vente ; consulte produits et factures ;
-- genere la facture via la procedure (qui s'execute avec les droits de son createur)
GRANT SELECT, INSERT, UPDATE ON africa_business.client      TO 'role_commercial';
GRANT SELECT, INSERT, UPDATE ON africa_business.vente       TO 'role_commercial';
GRANT SELECT, INSERT         ON africa_business.ligne_vente TO 'role_commercial';
GRANT SELECT ON africa_business.produit             TO 'role_commercial';
GRANT SELECT ON africa_business.facture             TO 'role_commercial';
GRANT SELECT ON africa_business.v_situation_facture TO 'role_commercial';
GRANT EXECUTE ON PROCEDURE africa_business.sp_generer_facture TO 'role_commercial';

-- Service Achat : fournisseurs et commandes fournisseurs
GRANT SELECT, INSERT, UPDATE ON africa_business.fournisseur          TO 'role_achat';
GRANT SELECT, INSERT, UPDATE ON africa_business.commande_fournisseur TO 'role_achat';
GRANT SELECT, INSERT, UPDATE ON africa_business.ligne_commande       TO 'role_achat';
GRANT SELECT ON africa_business.produit   TO 'role_achat';
GRANT SELECT ON africa_business.categorie TO 'role_achat';

-- Magasin : produits, categories, stock ; confirme la reception des commandes (colonne statut seule)
GRANT SELECT, INSERT, UPDATE ON africa_business.produit   TO 'role_magasin';
GRANT SELECT, INSERT, UPDATE ON africa_business.categorie TO 'role_magasin';
GRANT SELECT ON africa_business.fournisseur    TO 'role_magasin';
GRANT SELECT ON africa_business.ligne_commande TO 'role_magasin';
GRANT SELECT ON africa_business.commande_fournisseur TO 'role_magasin';
GRANT UPDATE (statut) ON africa_business.commande_fournisseur TO 'role_magasin';

-- Comptabilite : enregistre les paiements, consulte factures et ventes
GRANT SELECT, INSERT ON africa_business.paiement TO 'role_compta';
GRANT SELECT ON africa_business.facture             TO 'role_compta';
GRANT SELECT ON africa_business.vente               TO 'role_compta';
GRANT SELECT ON africa_business.ligne_vente         TO 'role_compta';
GRANT SELECT ON africa_business.client              TO 'role_compta';
GRANT SELECT ON africa_business.v_situation_facture TO 'role_compta';

-- Ressources humaines : gestion des employes et des services
GRANT SELECT, INSERT, UPDATE, DELETE ON africa_business.employe TO 'role_rh';
GRANT SELECT, INSERT, UPDATE         ON africa_business.service TO 'role_rh';

-- Administrateur de la BD : tous les droits sur la base du projet uniquement
GRANT ALL PRIVILEGES ON africa_business.* TO 'role_admin_bd' WITH GRANT OPTION;

-- ---------- 2) Comptes utilisateurs securises ----------
-- Securisation : acces limite a localhost, mot de passe fort, expiration tous les 90 jours,
-- verrouillage 1 jour apres 5 echecs de connexion. A CHANGER avant mise en production !
CREATE USER IF NOT EXISTS 'u_dg'@'localhost'         IDENTIFIED BY 'Dg#2026-Kx9!aZ'
  PASSWORD EXPIRE INTERVAL 90 DAY FAILED_LOGIN_ATTEMPTS 5 PASSWORD_LOCK_TIME 1;
CREATE USER IF NOT EXISTS 'u_commercial'@'localhost' IDENTIFIED BY 'Com#2026-Qw7!bY'
  PASSWORD EXPIRE INTERVAL 90 DAY FAILED_LOGIN_ATTEMPTS 5 PASSWORD_LOCK_TIME 1;
CREATE USER IF NOT EXISTS 'u_achat'@'localhost'      IDENTIFIED BY 'Ach#2026-Lm4!cX'
  PASSWORD EXPIRE INTERVAL 90 DAY FAILED_LOGIN_ATTEMPTS 5 PASSWORD_LOCK_TIME 1;
CREATE USER IF NOT EXISTS 'u_magasin'@'localhost'    IDENTIFIED BY 'Mag#2026-Rt5!dW'
  PASSWORD EXPIRE INTERVAL 90 DAY FAILED_LOGIN_ATTEMPTS 5 PASSWORD_LOCK_TIME 1;
CREATE USER IF NOT EXISTS 'u_compta'@'localhost'     IDENTIFIED BY 'Cpt#2026-Vn8!eU'
  PASSWORD EXPIRE INTERVAL 90 DAY FAILED_LOGIN_ATTEMPTS 5 PASSWORD_LOCK_TIME 1;
CREATE USER IF NOT EXISTS 'u_rh'@'localhost'         IDENTIFIED BY 'Rh#2026-Bj3!fT'
  PASSWORD EXPIRE INTERVAL 90 DAY FAILED_LOGIN_ATTEMPTS 5 PASSWORD_LOCK_TIME 1;
CREATE USER IF NOT EXISTS 'u_admin_bd'@'localhost'   IDENTIFIED BY 'Adm#2026-Zp6!gS'
  PASSWORD EXPIRE INTERVAL 90 DAY FAILED_LOGIN_ATTEMPTS 5 PASSWORD_LOCK_TIME 1;

-- ---------- 3) Attribution des roles aux comptes ----------
GRANT 'role_dg'         TO 'u_dg'@'localhost';
GRANT 'role_commercial' TO 'u_commercial'@'localhost';
GRANT 'role_achat'      TO 'u_achat'@'localhost';
GRANT 'role_magasin'    TO 'u_magasin'@'localhost';
GRANT 'role_compta'     TO 'u_compta'@'localhost';
GRANT 'role_rh'         TO 'u_rh'@'localhost';
GRANT 'role_admin_bd'   TO 'u_admin_bd'@'localhost';

-- Le role est active automatiquement a la connexion
SET DEFAULT ROLE ALL TO 'u_dg'@'localhost', 'u_commercial'@'localhost', 'u_achat'@'localhost',
                        'u_magasin'@'localhost', 'u_compta'@'localhost', 'u_rh'@'localhost',
                        'u_admin_bd'@'localhost';
FLUSH PRIVILEGES;

-- ---------- 4) Verification des privileges ----------
SHOW GRANTS FOR 'u_commercial'@'localhost' USING 'role_commercial';
SHOW GRANTS FOR 'u_compta'@'localhost'     USING 'role_compta';

-- Exemple de retrait d'un privilege (principe de revision des droits)
-- REVOKE INSERT ON africa_business.paiement FROM 'role_compta';

-- ---------- 5) Bonnes pratiques complementaires (a faire dans la configuration MySQL) ----------
-- * Supprimer les comptes anonymes et interdire root a distance (mysql_secure_installation)
-- * Activer validate_password (politique MEDIUM ou STRONG)
-- * Activer le journal d'erreurs / journal general pour auditer les acces
-- * Chiffrer les connexions (SSL/TLS) et sauvegarder regulierement

-- ============================================================================
-- PARTIE 5 : SAUVEGARDE COMPLETE ET RESTAURATION DANS LA BASE "test"
-- ============================================================================
-- METHODE RECOMMANDEE (a lancer dans un terminal, pas dans le client mysql) :
--
--   1) Sauvegarde complete (donnees + structure + triggers + procedures) :
--      mysqldump -u root -p --routines --triggers --events --single-transaction \
--                africa_business > sauvegarde_africa_business.sql
--
--   2) Creation de la deuxieme base :
--      mysql -u root -p -e "CREATE DATABASE IF NOT EXISTS test CHARACTER SET utf8mb4;"
--
--   3) Restauration dans la base test :
--      mysql -u root -p test < sauvegarde_africa_business.sql
--
--   4) Verification :
--      mysql -u root -p -e "USE test; SHOW TABLES; SELECT COUNT(*) FROM vente;"
--
-- ALTERNATIVE 100 % SQL (equivalente pour les tables et les donnees) :
-- ============================================================================
CREATE DATABASE IF NOT EXISTS test CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- Copie de la structure (CREATE TABLE ... LIKE) puis des donnees (INSERT ... SELECT)
CREATE TABLE IF NOT EXISTS test.service              LIKE africa_business.service;
CREATE TABLE IF NOT EXISTS test.employe              LIKE africa_business.employe;
CREATE TABLE IF NOT EXISTS test.client               LIKE africa_business.client;
CREATE TABLE IF NOT EXISTS test.fournisseur          LIKE africa_business.fournisseur;
CREATE TABLE IF NOT EXISTS test.categorie            LIKE africa_business.categorie;
CREATE TABLE IF NOT EXISTS test.produit              LIKE africa_business.produit;
CREATE TABLE IF NOT EXISTS test.commande_fournisseur LIKE africa_business.commande_fournisseur;
CREATE TABLE IF NOT EXISTS test.ligne_commande       LIKE africa_business.ligne_commande;
CREATE TABLE IF NOT EXISTS test.vente                LIKE africa_business.vente;
CREATE TABLE IF NOT EXISTS test.ligne_vente          LIKE africa_business.ligne_vente;
CREATE TABLE IF NOT EXISTS test.facture              LIKE africa_business.facture;
CREATE TABLE IF NOT EXISTS test.paiement             LIKE africa_business.paiement;

INSERT INTO test.service              SELECT * FROM africa_business.service;
INSERT INTO test.employe              SELECT * FROM africa_business.employe;
INSERT INTO test.client               SELECT * FROM africa_business.client;
INSERT INTO test.fournisseur          SELECT * FROM africa_business.fournisseur;
INSERT INTO test.categorie            SELECT * FROM africa_business.categorie;
INSERT INTO test.produit              SELECT * FROM africa_business.produit;
INSERT INTO test.commande_fournisseur SELECT * FROM africa_business.commande_fournisseur;
INSERT INTO test.ligne_commande       SELECT * FROM africa_business.ligne_commande;
INSERT INTO test.vente                SELECT * FROM africa_business.vente;
INSERT INTO test.ligne_vente          SELECT * FROM africa_business.ligne_vente;
INSERT INTO test.facture              SELECT * FROM africa_business.facture;
INSERT INTO test.paiement             SELECT * FROM africa_business.paiement;

-- Verification : les nombres de lignes doivent etre identiques dans les deux bases
SELECT 'vente' AS table_nom,
       (SELECT COUNT(*) FROM africa_business.vente) AS original,
       (SELECT COUNT(*) FROM test.vente)            AS restauree
UNION ALL
SELECT 'produit',
       (SELECT COUNT(*) FROM africa_business.produit), (SELECT COUNT(*) FROM test.produit)
UNION ALL
SELECT 'paiement',
       (SELECT COUNT(*) FROM africa_business.paiement), (SELECT COUNT(*) FROM test.paiement);
