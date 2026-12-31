CREATE TABLE IF NOT EXISTS `foodtruck_owners` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `identifier` varchar(60) NOT NULL,
  `plate` varchar(60) NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `identifier` (`identifier`),
  UNIQUE KEY `plate` (`plate`)
) ENGINE=InnoDB AUTO_INCREMENT=1 DEFAULT CHARSET=latin1;


INSERT IGNORE INTO `items` (`name`, `label`, `weight`) VALUES
	('rhotdog', 'Hotdog', 1),
	('rburger', 'Burger', 1),
	('rsandwich', 'Sandwich', 1),
	('rchips', 'Chips', 1),
	('rchocolate', 'chocolate', 1),
	('rcupcake', 'Cupcake', 1),
	('rcoffe', 'Coffe', 1),
	('ricetea', 'Icetea', 1),
	('rbeer', 'Beer', 1),
	('rtaco', 'Taco', 1),
	('rcola', 'Cola', 1)
;

INSERT IGNORE INTO `items` (`name`, `label`, `weight`) VALUES
	('rbread', 'Bread', 1),
	('rmeat', 'Meat', 1),
	('rsausage', 'Sausage', 1),
	('rvegetables', 'Vegetables', 1),
	('rpotato', 'Potato', 1),
	('rcocoa', 'Cocoa', 1),
	('rflour', 'Flour', 1),
	('rwatersupply', 'Water supply', 1),
	('rsyrup', 'Cola syrup', 1),
	('rcoffeebeans', 'Coffee beans', 1),
	('rtealeaves', 'Tea leaves', 1),
	('rhops', 'Hops', 1);
