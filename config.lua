Config              = {}
Keys = {
  ["ESC"] = 322, ["F1"] = 288, ["F2"] = 289, ["F3"] = 170, ["F5"] = 166, ["F6"] = 167, ["F7"] = 168, ["F8"] = 169, ["F9"] = 56, ["F10"] = 57,
  ["~"] = 243, ["1"] = 157, ["2"] = 158, ["3"] = 160, ["4"] = 164, ["5"] = 165, ["6"] = 159, ["7"] = 161, ["8"] = 162, ["9"] = 163, ["-"] = 84, ["="] = 83, ["BACKSPACE"] = 177,
  ["TAB"] = 37, ["Q"] = 44, ["W"] = 32, ["E"] = 38, ["R"] = 45, ["T"] = 245, ["Y"] = 246, ["U"] = 303, ["P"] = 199, ["["] = 39, ["]"] = 40, ["ENTER"] = 18,
  ["CAPS"] = 137, ["A"] = 34, ["S"] = 8, ["D"] = 9, ["F"] = 23, ["G"] = 47, ["H"] = 74, ["K"] = 311, ["L"] = 182,
  ["LEFTSHIFT"] = 21, ["Z"] = 20, ["X"] = 73, ["C"] = 26, ["V"] = 0, ["B"] = 29, ["N"] = 249, ["M"] = 244, [","] = 82, ["."] = 81,["-"] = 84,
  ["LEFTCTRL"] = 36, ["LEFTALT"] = 19, ["SPACE"] = 22, ["RIGHTCTRL"] = 70,
  ["HOME"] = 213, ["PAGEUP"] = 10, ["PAGEDOWN"] = 11, ["DELETE"] = 178, ["INSERT"] = 121,
  ["LEFT"] = 174, ["RIGHT"] = 175, ["TOP"] = 27, ["DOWN"] = 173,
  ["NENTER"] = 201, ["N4"] = 108, ["N5"] = 60, ["N6"] = 107, ["N+"] = 96, ["N-"] = 97, ["N7"] = 117, ["N8"] = 61, ["N9"] = 118
}
Config.DrawDistance = 10.0
Config.ZoneSize     = {x = 1.0, y = 1.0, z = 0.8}
Config.MarkerColor  = {r = 0, g = 200, b = 0}
Config.MarkerType   = 22
BuyFoodtruckPos = vector3(445.93, -1242.31, 30.5)
Spawnpos = { x = 452.38, y = -1250.9, z = 29.8 }
SpawnHeading = 86.0
ParkCoords = vector3(436.05, -1250.86, 31.0)
AllowBlip = true
BlipName = 'FoodTruck'
BlipSprite = 635
BlipScale = 1.0
BlipColour = 46
BlipCoords = vector3(445.93, -1242.31, 30.5)
Config.FoodtruckBuyPrice = 125000
MaxCamZoomDistance = 20.0
MaxCamHeight = 15.0
MinNPCWaitTime = 2000
MAxNPCWaitTime = 5000
NPCSearchDistance = 50
PlateLetters  = 3
PlateNumbers  = 4
PlateUseSpace = true
StartNpcJob = 'Starting NPC job...'
WaitingForNpc = 'Waiting for NPC customer...'
NpcJobCancel = 'NPC job cancelled'
CustomerFound = 'Customer found!'
NpcStuckOrDeadMessage = 'NPC customer dead or stuck. Searching new NPC customer...'
WrongDrink = 'Wrong drink.'
WrongFood = 'Wrong food.'
WrongDrinkAndFood = 'Wrong drink and food.'
NoDrinkOrFood = 'No drink or food selected.'
LoadCamMode = 'Loading camera mode...'
CamLoaded = 'Done!'
FoodTruckMenuKey = '[E] Get out of the Foodtruck'
Config.EnterExitKey = Keys['E']
BuyFoodtruckMarkerText = 'FoodTruck menu'
ParkText = '[E] Park or modify your foodtruck'
Config.UseKey = Keys['E']
Config.OptionsHelpText = '[L] Foodtruck menu  \n[C] Camera mode  \n[INSERT] Start/stop NPC job  \n[E] Get out'
Config.CamMenuKey = Keys['C']
Config.NpcJobKey = Keys['INSERT']
Config.FoodTruckMenuKey = Keys['L']
CamControlsHelpMessage = '[LEFT/RIGHT] Rotate  \n[TOP/DOWN] Height  \n[Mouse wheel] Zoom  \n[C] Close camera'
-- CamControlsHelpMessage = '[NUM4/NUM6] Rotate  \n[NUM8/NUM5] Height  \n[NUM+/NUM-] Zoom  \n[C] Close camera'
CamUP = Keys['TOP']
CamDOWN = Keys['DOWN']
CamLEFT = Keys['LEFT']
CamRIGHT = Keys['RIGHT']
Foods = {
      {label = "Hotdog", item = 'rhotdog', prop = 'prop_cs_hotdog_01'},
      {label = "Burger", item = 'rburger', prop = 'prop_cs_burger_01'},
      {label = "Taco", item = 'rtaco', prop = 'prop_taco_02'},
      {label = "Sandwich", item = 'rsandwich', prop = 'prop_sandwich_01'},
      {label = "Chips", item = 'rchips', prop = 'v_ret_ml_chips4'},
      {label = "Chocolate", item = 'rchocolate', prop = 'prop_choc_ego'},
      {label = "Cupcake", item = 'rcupcake', prop = 'ng_proc_food_ornge1a'}
    }
Drinks = {
      {label = "Water", item = 'water', prop = 'ba_prop_club_water_bottle' },
      {label = "Cola", item = 'rcola', prop = 'prop_ecola_can'},
	  {label = "Coffe", item = 'rcoffe', prop = 'prop_fib_coffee'},
	  {label = "Icetea", item = 'ricetea', prop = 'prop_ld_can_01'},
	  {label = "Beer", item = 'rbeer', prop = 'prop_amb_beer_bottle'}
    }
NPCFood = {
	  {label = "Hotdog", price = 3, prop = 'prop_cs_hotdog_01'},
      {label = "Burger", price = 5, prop = 'prop_cs_burger_01'},
      {label = "Taco", price = 4, prop = 'prop_taco_02'},
      {label = "Sandwich", price = 2, prop = 'prop_sandwich_01'},
      {label = "Chips", price = 1, prop = 'v_ret_ml_chips4'},
      {label = "Chocolate", price = 1, prop = 'prop_choc_ego'},
      {label = "Cupcake", price = 2, prop = 'ng_proc_food_ornge1a'}
}
NPCDrink = {
	  {label = "Water", price = 1, prop = 'ba_prop_club_water_bottle' },
      {label = "Cola", price = 2, prop = 'prop_ecola_can'},
	  {label = "Coffe", price = 2, prop = 'prop_fib_coffee'},
	  {label = "Icetea", price = 2, prop = 'prop_ld_can_01'},
	  {label = "Beer", price = 3, prop = 'prop_amb_beer_bottle'}
}
Config.BillDistance = 5.0
Config.MaxBillAmount = 10000
Config.TruckDistance = 8.0
Config.NpcMinServeTime = 8000

Config.Announce = {
    Enabled = true,
    Cooldown = 300,
    Duration = 120,
    Sprite = 635,
    Colour = 5,
    Label = 'FoodTruck open',
    Message = 'A FoodTruck is open! Check your map.'
}

Config.Zones = {
    Enabled = true,
    ShowBlips = true,
    Outside = { price = 1.0, wait = 1.0 },
    List = {
        { name = 'Legion Square', coords = vector3(195.2, -933.8, 30.7), radius = 80.0, price = 1.5, wait = 0.6 },
        { name = 'Vespucci Beach', coords = vector3(-1223.0, -1502.0, 4.4), radius = 80.0, price = 1.3, wait = 0.8 },
        { name = 'Del Perro Pier', coords = vector3(-1650.0, -1000.0, 13.0), radius = 80.0, price = 1.4, wait = 0.8 },
        { name = 'Sandy Shores', coords = vector3(1850.0, 3700.0, 34.0), radius = 100.0, price = 0.8, wait = 1.5 }
    }
}

Config.Ingredients = {
    Enabled = true,
    SalePriceMultiplier = 3.0,
    OwnersOnly = true,
    MaxPerPurchase = 50,
    Shop = { coords = vector3(449.9, -1242.3, 30.5), label = 'Ingredient supplier' },
    Items = {
        { item = 'rbread', label = 'Bread', price = 1 },
        { item = 'rmeat', label = 'Meat', price = 1 },
        { item = 'rsausage', label = 'Sausage', price = 1 },
        { item = 'rvegetables', label = 'Vegetables', price = 1 },
        { item = 'rpotato', label = 'Potato', price = 1 },
        { item = 'rcocoa', label = 'Cocoa', price = 1 },
        { item = 'rflour', label = 'Flour', price = 1 },
        { item = 'rwatersupply', label = 'Water supply', price = 1 },
        { item = 'rsyrup', label = 'Cola syrup', price = 1 },
        { item = 'rcoffeebeans', label = 'Coffee beans', price = 1 },
        { item = 'rtealeaves', label = 'Tea leaves', price = 1 },
        { item = 'rhops', label = 'Hops', price = 1 }
    },
    Recipes = {
        rhotdog = { rbread = 1, rsausage = 1 },
        rburger = { rbread = 1, rmeat = 1, rvegetables = 1 },
        rtaco = { rbread = 1, rmeat = 1, rvegetables = 1 },
        rsandwich = { rbread = 1, rvegetables = 1 },
        rchips = { rpotato = 1 },
        rchocolate = { rcocoa = 1 },
        rcupcake = { rflour = 1, rcocoa = 1 },
        water = { rwatersupply = 1 },
        rcola = { rsyrup = 1 },
        rcoffe = { rcoffeebeans = 1 },
        ricetea = { rtealeaves = 1 },
        rbeer = { rhops = 1 }
    }
}
Config.Trucks = {
    { Label = 'Foodtruck 1', model = 'taco' },
    { Label = 'Foodtruck 2', model = 'taco2' },
    { Label = 'Foodtruck Buns', model = 'hvbuns' },
    { Label = 'Foodtruck Bean', model = 'hvbean' },
    { Label = 'Foodtruck Burger', model = 'hvburger' },
    { Label = 'Foodtruck Cluckin', model = 'hvcluckin' },
    { Label = 'Foodtruck Pizza', model = 'hvpizza' },
    { Label = 'Foodtruck Uwu', model = 'hvuwu' },
    { Label = 'Foodtruck Wigwam', model = 'hvwigwam' },
    { Label = 'Foodtruck', model = 'foodtruck' },
    { Label = 'Foodtruck Mcd', model = 'taco_mcd' },
    { Label = 'Foodtruck Kfc', model = 'taco_kfc' }
}
Config.SellRadius = 2.0
Config.Editor = {
    Enabled = true,
    Command = 'foodtruckeditor',
    VehiclePropsEnabled = true,
    MaxVehicleProps = 10,
    MaxStockProps = 2,
    Groups = { admin = true, superadmin = true }
}

Config.Order = { MinItems = 1, MaxItems = 4 }
Config.Cook = {
    PropTime = 4000,
    WalkSpeed = 0.9,
    WalkAnim = { dict = 'move_m@generic', clip = 'walk' }
}
