CREATE TABLE IF NOT EXISTS `foodtruck_owners` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `identifier` varchar(60) NOT NULL,
  `plate` varchar(60) NOT NULL,
  PRIMARY KEY (`id`),
  KEY `idx_foodtruck_identifier` (`identifier`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

INSERT INTO `items` (`name`, `label`, `weight`) VALUES
    ('rhotdog', 'Hotdog', 1),
    ('rburger', 'Burger', 1),
    ('rsandwich', 'Sandwich', 1),
    ('rchips', 'Chips', 1),
    ('rchocolate', 'Chocolate', 1),
    ('rcupcake', 'Cupcake', 1),
    ('rcoffe', 'Coffee', 1),
    ('ricetea', 'Ice Tea', 1),
    ('rbeer', 'Beer', 1),
    ('rtaco', 'Taco', 1),
    ('rcola', 'Cola', 1)
ON DUPLICATE KEY UPDATE `label` = VALUES(`label`), `weight` = VALUES(`weight`);
