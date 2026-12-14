"""Out of town: chapter two, "alone". West to east, one long night and a day
you sleep through:

  (a) the checkpoint, at dawn: the end of Hazel Road where chapter one
      stopped. The floods dead, the barriers left behind, the truck gone.
      Jamie where he fell. The truck's tracks lead off east.
  (b) the edge of town, at dawn: the last terraces, the line's stencils, an
      alley behind them (one back lane from the gardens' end, over fences).
  (c) the petrol station: the shop and its back office (the safe spot) are
      the inside lane. The line's barrier shuts the slip road beyond it, and
      the store's back door won't open until you've slept (the flag `dusk`,
      set by the sleep scene in phase 3.5): then it's night, and the way on
      is out of the back, into the field behind.
  (d) the bypass, at night: the field runs along the foot of the embankment
      (the back lane). Two worn paths go up it to the carriageway: the jam,
      a horde of seven, a burning car, the radio car, the looted van and a
      dead raider. Three ways past: along the road (behind and inside the
      cars), the hard shoulder under the bridge (two piers to press into),
      or stay down in the field and come up past the jam.
  (e) the countryside: the lane between hedgerows, the truck's tracks turning
      up the farm track, the farm (farmhouse and barn, both cut open on the
      inside lane, front doors to the yard, back doors to the field), a
      turned soldier of the line in the yard. Field gates either side give
      a way round through the field.
  (f) the hill: the hedges end, the track climbs, the far hills sink and the
      valley opens with the line's camp in it, lit.

Hidden retry checkpoints: after (a) (both lanes), before the jam (outside
the back door, where the ways split), before the farm, before the hill.
The chapter's autosave is the chapter start (Main).

Lanes: street floor y=0, back lane y=-1000, inside y=-2000. Town pieces use
the town tables (as Hazel Road); everything else the generic ones."""

NAME = "out_of_town"
ROOT = "OutOfTown"
TITLE = "out of town"
DIALOGUE = "ch02_alone"

CHUNKS = 13
STREET_Y, GARDEN_Y, INSIDE_Y = 0, -1000, -2000
S, G = STREET_Y, GARDEN_Y
STREET_END = (-200, 9260)
STREET_GROUND = None                  # grounds are SCENERY, stretch by stretch
DISTANT = 2                           # Moonlight.DISTANT: lit by the moon only

# The time of day: dawn until you've slept, then night.
TIME = {"flag": "dusk", "before": "dawn", "after": "night"}

# ---------------------------------------------------------------- (a), (b): town
JAMIE = 884                           # where he fell: his hand is 10 px ahead of him
# Hazel Road's east end (its x - 2028), then the last terraces of town.
TERRACE = [(26, "facade_m", -320), (28, "facade_n", -32), (30, "facade_o", 192), (32, "facade_p", 416),
           (1, "facade_d", 1300), (3, "facade_e", 1524), (5, "facade_h", 1748), (7, "facade_i", 2036)]
GINNELS = [("ginnel_b", -96, -32, "gate"), ("ginnel_c", 1972, 2036, "gate")]
DOORWAYS = [28, 30, 3, 5]
STREET_LIGHTS = [(122, False, False), (452, False, False), (1640, False, False), (2200, False, False)]
CARS = [("car_hatch", 272), ("car_saloon", 1660)]
CLUTTER = [
    ("Wardrobe", "clutter/wardrobe", 12, 32, 62, ("wardrobe", 16, "crouch", "creak", 10)),
    ("BinBags28", "clutter/bin_bags", 48, 26, 12, None),
    ("BusStop", "clutter/bus_stop", 492, 84, 70, ("shelter", 70, "crouch", "", 10)),
    ("PoliceSign", "clutter/police_sign", 662, 18, 26, None),
    ("Bins3", "street/bins", 1580, 32, 24, ("bins", 16, "huddle", "", 13)),
    ("BinBags5", "clutter/bin_bags", 1800, 26, 12, None),
    ("Mattress", "clutter/mattress", 2110, 30, 56, ("mattress", 16, "crouch", "", 10)),
]
LITTER = (56, 2027, -200, 2280)
# The line's barrier sections, left where they were pushed aside.
BARRIERS = [("BarrierE", 1212), ("BarrierPushed", 1352)]

# The back lane behind the terraces: the gardens' end, waste ground behind
# the checkpoint, the alley behind the last terraces. Fences to vault.
GARDEN_X0, GARDEN_X1 = -200, 2280
GARDEN_HOUSES = [26, 28, 30, 32, 1, 3, 5, 7]
FENCES = [192, 640, 1300, 1748]
GARDEN_PROPS = [("WashingLine", "garden/washing_line", 300, -56), ("Bike", "garden/bike", 1560, -16)]

# ---------------------------------------------------------------- (c) the petrol station
SHOP = 2576                           # petrol/shop's left edge; its door is x 152..182
SHOP_DOOR = SHOP + 167
PETROL = SHOP_DOOR - 74               # the cross-section, its front door under the shop's
PETROL_BACK = PETROL + 228            # the store's back door, out to the field
# The line's barrier across the slip road: you can't get past it.
BLOCKS = [("SlipRoad", 2964, "slip_road")]

# ---------------------------------------------------------------- (d) the bypass
BANK_W, BANK_E = 3200, 5400           # the two worn paths up the embankment (bank_path)
BANK_DOOR = 165                       # the gap at the top of a bank_path
BRIDGE = 4500                         # the overpass (224 wide): piers at +6..32 and +192..218
FIELDS = (2544, 5640)                 # the field behind the hedge, between its walls

# ---------------------------------------------------------------- (e) the countryside
GAP_W, GAP_E = 6272, 7700             # hedgerow_gap pieces: the gateway is x 100..156
FARMHOUSE = 6880                      # farm/house: the porch door's middle is x 128
FARMHOUSE_IN = FARMHOUSE + 128 - 223  # its cross-section: front door 223, back 62
BARN = 7260                           # farm/barn: the big door's middle is x 216
BARN_IN = 7400                        # its cross-section: front door 259, back 24
FARM_FIELDS = (6184, 8000)

# ---------------------------------------------------------------- (f) the hill
CREST = 8640                          # hill_crest (640 wide): to the camera's last screen

# ---------------------------------------------------------------- scenery
# Depth bands, back to front (chunks are added in load order, so a piece
# that runs on into the next chunk would be painted over by that chunk's
# pieces at the same z): -8 distance, -7 trees, -6 grounds banks hedges,
# -5 buildings gates the crest, -4 the bridge and tyre tracks, -3 props,
# -2 paint and litter. People are z 0, the jam's cars z 1.
SCENERY = [
    # -- the street lane: town and station grounds
    ("GroundTown", "street/ground", -400, 2280, S + 88, {"z": -6}),
    ("TracksTown", "jam/tracks", 700, 2280, S + 40, {"z": -4}),
    # the open ground at the checkpoint, between the terraces: a field beyond
    ("FieldBackTown", "country/field_back", 620, 1320, S - 12, {"z": -8, "mask": DISTANT}),
    # the line's paint on the last terraces, between the floors (in front of
    # the fronts, which are z 0; high over anyone's head)
    ("StencilT1", "jam/stencils", 1300 + 64, None, S - 78, {"z": 1, "frames": 6, "frame": 1}),
    ("StencilT3", "jam/stencils", 1524 + 16, None, S - 78, {"z": 1, "frames": 6, "frame": 4}),
    ("StencilT7", "jam/stencils", 2036 + 64, None, S - 78, {"z": 1, "frames": 6, "frame": 3}),
    # the petrol station
    ("FieldBackPetrol", "country/field_back", 2256, 2990, S - 12, {"z": -8, "mask": DISTANT}),
    ("HedgePetrol", "country/hedgerow", 2816, 2990, S - 8, {"z": -6}),
    ("Canopy", "petrol/canopy", 2270, None, S + 4, {"z": -3}),
    ("Pumps", "petrol/pumps", 2378, None, S + 2, {"z": -3}),
    ("Shop", "petrol/shop", SHOP, None, S - 8, {"z": -5}),
    ("StencilShop", "jam/stencils", SHOP + 8, None, S - 102, {"z": -2, "frames": 6, "frame": 1}),
    ("Totem", "petrol/totem", 2860, None, S - 8, {"z": -3}),
    ("GroundForecourt", "petrol/forecourt", 2280, 2960, S + 88, {"z": -6}),
    ("TracksForecourt", "jam/tracks", 2280, 2960, S + 40, {"z": -4}),
    # the bypass: the embankment behind the carriageway, the bridge over it
    ("BankRoad1", "country/bank", 2940, BANK_W, S - 8, {"z": -6}),
    ("BankPathRoadW", "country/bank_path", BANK_W, None, S - 8, {"z": -6}),
    ("BankRoad2", "country/bank", BANK_W + 256, BRIDGE, S - 8, {"z": -6}),
    ("Overpass", "country/overpass", BRIDGE, None, S - 4, {"z": -4}),
    ("StencilBridge", "jam/stencils", BRIDGE + 64, None, S - 109, {"z": -2, "frames": 6, "frame": 2}),
    ("BankRoad3", "country/bank", BRIDGE + 224, BANK_E, S - 8, {"z": -6}),
    ("BankPathRoadE", "country/bank_path", BANK_E, None, S - 8, {"z": -6}),
    ("BankRoad4", "country/bank", BANK_E + 256, 5780, S - 8, {"z": -6}),
    ("StencilSlip", "jam/stencils", 3100, None, S - 52, {"z": -2, "frames": 6, "frame": 5}),
    ("Armco", "country/armco", 2990, 5780, S - 4, {"z": -3}),
    ("SignJunction", "country/road_sign", 5560, None, S - 8, {"z": -3}),
    ("GroundBypass", "country/bypass_ground", 2960, 5780, S + 88, {"z": -6}),
    ("TracksBypass", "jam/tracks", 2990, 6900, S + 6, {"z": -4}),
    # what fell out of the cars, and who came for it first
    ("Strewn1", "jam/strewn", 3586, None, S + 4, {"z": -2, "frames": 8, "frame": 0}),
    ("Strewn2", "jam/strewn", 3712, None, S + 4, {"z": -2, "frames": 8, "frame": 3}),
    ("Strewn3", "jam/strewn", 4060, None, S + 4, {"z": -2, "frames": 8, "frame": 5}),
    ("Strewn4", "jam/strewn", 4420, None, S + 4, {"z": -2, "frames": 8, "frame": 1}),
    ("Strewn5", "jam/strewn", 5060, None, S + 4, {"z": -2, "frames": 8, "frame": 6}),
    ("Strewn6", "jam/strewn", 5210, None, S + 4, {"z": -2, "frames": 8, "frame": 2}),
    # -- the countryside: the field beyond the hedges, trees, hedges, the farm
    ("FieldBackLane", "country/field_back", 5700, 8520, S - 12, {"z": -8, "mask": DISTANT}),
    ("TreeA", "country/hedge_tree_a", 5900 - 84, None, S - 12, {"z": -7}),
    ("TreeB", "country/hedge_tree_b", 6620 - 84, None, S - 12, {"z": -7}),
    ("TreeC", "country/hedge_tree_a", 8080 - 84, None, S - 12, {"z": -7}),
    ("Hedge1", "country/hedgerow", 5780, GAP_W, S - 8, {"z": -6}),
    ("HedgeGapW", "country/hedgerow_gap", GAP_W, None, S - 8, {"z": -6}),
    ("GateW", "country/gate", GAP_W + 96, None, S - 8, {"z": -5}),
    ("Hedge2", "country/hedgerow", GAP_W + 256, 6860, S - 8, {"z": -6}),
    ("FarmhouseOutside", "farm/house", FARMHOUSE, None, S - 8, {"z": -5}),
    ("StencilFarm", "jam/stencils", FARMHOUSE + 40, None, S - 30, {"z": -2, "frames": 6, "frame": 4}),
    ("Trough", "farm/trough", FARMHOUSE + 264, None, S, {"z": -3}),
    ("Barn", "farm/barn", BARN, None, S - 8, {"z": -5}),
    ("Bales", "farm/bales", 7570, None, S + 2, {"z": -3}),
    ("HedgeGapE", "country/hedgerow_gap", GAP_E, None, S - 8, {"z": -6}),
    ("GateE", "country/gate", GAP_E + 96, None, S - 8, {"z": -5}),
    ("Hedge3", "country/hedgerow", GAP_E + 256, 8260, S - 8, {"z": -6}),
    ("GroundLane", "country/lane_ground", 5780, 6784, S + 88, {"z": -6}),
    ("GroundTrack1", "country/track_ground", 6784, 6880, S + 88, {"z": -6}),
    ("GroundYard", "country/yard_ground", 6880, 7680, S + 88, {"z": -6}),
    ("GroundTrack2", "country/track_ground", 7680, 9400, S + 88, {"z": -6}),
    ("TracksLane", "jam/tracks", 6900, 9100, S + 6, {"z": -4}),
    # -- the hill: the crest, the valley beyond (a backdrop layer)
    ("HillCrest", "country/hill_crest", CREST, None, S - 6, {"z": -5}),

    # -- the back lane: the waste ground behind the checkpoint, a field beyond
    ("FieldBackWaste", "country/field_back", 620, 1320, G - 12, {"z": -8, "mask": DISTANT}),
    # -- the back lane, the field along the embankment (the bypass)
    ("BankField1", "country/bank", 2480, BANK_W, G - 8, {"z": -6}),
    ("BankPathFieldW", "country/bank_path", BANK_W, None, G - 8, {"z": -6}),
    ("BankField2", "country/bank", BANK_W + 256, BANK_E, G - 8, {"z": -6}),
    ("BankPathFieldE", "country/bank_path", BANK_E, None, G - 8, {"z": -6}),
    ("BankField3", "country/bank", BANK_E + 256, 5720, G - 8, {"z": -6}),
    ("PetrolRear", "petrol/rear", PETROL_BACK - 211, None, G - 4, {"z": -5}),
    ("BalesBypassField", "farm/bales", 4560, None, G + 2, {"z": -3}),
    ("GroundField", "country/field_ground", 2480, 5720, G + 44, {"z": -6}),
    ("TrackField", "country/track_ground", 2480, 5720, G + 140, {"z": -7}),
    # -- the back lane at the farm: the hedge's far side, the buildings' backs
    ("FieldBackFarm", "country/field_back", 6100, 8100, G - 12, {"z": -8, "mask": DISTANT}),
    ("HedgeFarm1", "country/hedgerow", 6120, GAP_W, G - 8, {"z": -6}),
    ("HedgeGapFarmW", "country/hedgerow_gap", GAP_W, None, G - 8, {"z": -6}),
    ("GateFarmW", "country/gate", GAP_W + 96, None, G - 8, {"z": -5}),
    ("HedgeFarm2", "country/hedgerow", GAP_W + 256, 6719, G - 8, {"z": -6}),
    ("FarmhouseBack", "farm/house", FARMHOUSE_IN + 62 - 128, None, G - 8, {"z": -5}),
    ("HedgeFarm3", "country/hedgerow", FARMHOUSE_IN + 62 + 128, BARN_IN + 24 - 72, G - 8, {"z": -6}),
    ("BarnRear", "farm/barn", BARN_IN + 24 - 72, None, G - 8, {"z": -5, "flip": True}),
    ("HedgeFarm4", "country/hedgerow", BARN_IN + 24 - 72 + 288, GAP_E, G - 8, {"z": -6}),
    ("HedgeGapFarmE", "country/hedgerow_gap", GAP_E, None, G - 8, {"z": -6}),
    ("GateFarmE", "country/gate", GAP_E + 96, None, G - 8, {"z": -5}),
    ("HedgeFarm5", "country/hedgerow", GAP_E + 256, 8080, G - 8, {"z": -6}),
    ("BalesFarmField", "farm/bales", 7160, None, G + 2, {"z": -3}),
    ("GroundFarmField", "country/field_ground", 6100, 8100, G + 44, {"z": -6}),
    ("TrackFarmField", "country/track_ground", 6100, 8100, G + 140, {"z": -7}),
]

# The street's floor is the chunks' own from x 0 on: west of that, ginnel B's
# bit of road.
FLOORS = [(S, STREET_END[0] - 16, 0), (G, FIELDS[0], FIELDS[1] + 16), (G, FARM_FIELDS[0], FARM_FIELDS[1] + 16)]
WALLS = [("FieldsEndW", FIELDS[0] - 16, G), ("FieldsEndE", FIELDS[1], G),
         ("FarmFieldsEndW", FARM_FIELDS[0] - 16, G), ("FarmFieldsEndE", FARM_FIELDS[1], G)]

DOORS = [
    ("PetrolFront", "petrol_front", SHOP_DOOR, S, {}),
    ("PetrolBack", "petrol_back", PETROL_BACK, G, {}),
    # Up and down the embankment: scrambling, not a door.
    ("BankRoadW", "bank_w", BANK_W + BANK_DOOR, S, {"sound": "step", "reach": (24, 40)}),
    ("BankFieldW", "bank_w", BANK_W + BANK_DOOR, G, {"sound": "step", "reach": (24, 40)}),
    ("BankRoadE", "bank_e", BANK_E + BANK_DOOR, S, {"sound": "step", "reach": (24, 40)}),
    ("BankFieldE", "bank_e", BANK_E + BANK_DOOR, G, {"sound": "step", "reach": (24, 40)}),
    # The field gates, from the lane into the field and back.
    ("GateLaneW", "field_w", GAP_W + 128, S, {"sound": "creak", "reach": (30, 40)}),
    ("GateFieldW", "field_w", GAP_W + 128, G, {"sound": "creak", "reach": (30, 40)}),
    ("GateLaneE", "field_e", GAP_E + 128, S, {"sound": "creak", "reach": (30, 40)}),
    ("GateFieldE", "field_e", GAP_E + 128, G, {"sound": "creak", "reach": (30, 40)}),
    # The farm's doors (their insides are the cross-sections').
    ("FarmFront", "farm_front", FARMHOUSE + 128, S, {}),
    ("FarmBack", "farm_back", FARMHOUSE_IN + 62, G, {}),
    ("BarnFront", "barn_front", BARN + 216, S, {"sound": "creak", "reach": (36, 40)}),
    ("BarnBack", "barn_back", BARN_IN + 24, G, {"sound": "creak", "reach": (36, 40)}),
]
# Inside, the camera comes in to 2x: the inside fills the screen.
SECTIONS = [
    ("Petrol", "petrol", PETROL, {"front_pair": "petrol_front", "back_pair": "petrol_back",
                                  "back_flag": "dusk", "back_locked_line": "too_tired", "zoom": 2}),
    ("Farmhouse", "farmhouse", FARMHOUSE_IN, {"front_pair": "farm_front", "back_pair": "farm_back", "zoom": 2}),
    ("BarnInside", "barn", BARN_IN, {"front_pair": "barn_front", "back_pair": "barn_back", "zoom": 2}),
]
HIDES = [
    # In the black under the bridge, flat to a pier (drawn behind the bridge, z -4,
    # and in front of the bank, -6).
    ("PierW", "pier", BRIDGE + 19, S, {"hide_offset": (0, -2), "hidden_z": -5, "reach": (18, 36)}),
    ("PierE", "pier", BRIDGE + 205, S, {"hide_offset": (0, -2), "hidden_z": -5, "reach": (18, 36)}),
    ("BalesYard", "bales", 7614, S, {"pose": "huddle", "hide_offset": (0, -2), "hidden_z": 0, "reach": (30, 36)}),
    ("BalesBypass", "bales", 4604, G, {"pose": "huddle", "hide_offset": (0, -2), "hidden_z": 0, "reach": (30, 36)}),
    ("BalesFarm", "bales", 7204, G, {"pose": "huddle", "hide_offset": (0, -2), "hidden_z": 0, "reach": (30, 36)}),
]
YARD_LAMPS = [("YardLamp", FARMHOUSE + 310, S - 6)]

# The jam: (name, kind, x, facing, lights, opts) on the road line. Dying
# headlights come on at dusk (a battery doesn't run down while you sleep).
DYING = {"lights_flag": "dusk"}
JAM = [
    ("Car1", "estate", 3500, 1, "off", {"hide": "behind"}),
    ("Car2", "hatch", 3644, 1, "dying", dict(DYING, life=90.0, hide="in")),
    ("RadioCar", "saloon", 3800, 1, "on", {"lights_flag": "dusk", "hide": "behind"}),
    ("Car4", "mpv", 3962, -1, "off", {"hide": "in"}),
    ("Burning", "burnt", 4140, 1, "off", {}),
    ("Car6", "estate", 4320, 1, "dying", dict(DYING, life=120.0, hide="behind")),
    ("Car7", "hatch", 4660, 1, "off", {"hide": "in"}),
    ("Van", "van", 4930, -1, "off", {"hide": "in"}),
    ("Car9", "saloon", 5110, 1, "dying", dict(DYING, life=150.0, hide="behind")),
    ("Car10", "mpv", 5280, 1, "off", {"hide": "in"}),
]
# The first horde, down the carriageway as one: (id, x, y, from, to, skins, spread).
HORDES = [("bypass", 4300, S, 3500, 5300,
           ["zombie_hivis", "zombie_a", "zombie_a", "zombie_hivis", "zombie_a", "zombie_farm", "zombie_a"], 70.0)]
# Loners: (id, x, y, patrol, skin).
ZOMBIES = [
    ("field_a", 4200, G, 90.0, "zombie_a"),
    ("field_b", 5100, G, 60.0, "zombie_farm"),
    ("lane", 6100, S, 80.0, "zombie_farm"),
    ("soldier", 7300, S, 120.0, "zombie_line"),         # one of the line, turned
    ("farm_field", 7000, G, 100.0, "zombie_farm"),
]
PICKUPS = [("bottle", 400, G), ("brick", 1000, G), ("bottle", 1880, S), ("bottle", 3800, G),
           ("brick", 6500, S), ("bottle", 7900, G)]

# Standing there from the start: Jamie where he fell, the dead floods, the
# raider by the van they looted.
ACTORS = [
    ("jamie_body", "jamie_body", JAMIE, None, {"facing": 1}),
    ("FloodWest", "floodlight", 782, None, {"aim": 1, "on": False}),
    ("FloodEast", "floodlight", 1208, None, {"aim": -1, "on": False}),
    ("raider_body", "raider_body", 5056, None, {"facing": -1}),
]

# ---------------------------------------------------------------- the script (3.5)
# (a) His hand, one last time (you kneel at his side, facing him), and his
# drawing on the road by his head (picked up: the close-up, `has_drawing`).
HANDS = [("LastHand", JAMIE + 10, S, {"side": 1})]
USES = [
    ("Drawing", "ch02/drawing", JAMIE - 30, S, {"take": True, "art": "props/drawing", "art_z": -2, "art_dy": 3,
                                                 "reach": (18, 30), "prompt_offset": (0, -14)}),
    # (c) The office floor, by the safe spot: you sleep through the day.
    ("Sleep", "ch02/sleep", PETROL + 182, INSIDE_Y, {"blocked_by_flag": "dusk", "reach": (22, 34)}),
]
# (d) The radio car's broadcast, on a loop.
RADIOS = [("Radio", 3800, S, {})]
# (b) Leaving him: the phone, once (both ways out of the checkpoint). (f) The
# top of the hill.
TRIGGERS = [
    ("PlayFirstCall", 1160, S, {"plays": "ch02/first_call", "reach": (20, 80)}),
    ("PlayFirstCallBack", 1000, G, {"plays": "ch02/first_call", "reach": (20, 80)}),
    ("PlayHill", 8820, S, {"plays": "ch02/hill", "reach": (20, 80)}),
]

CHECKPOINTS = [("a", 1300, S, (30, 80)), ("a_back", 1100, G, (30, 80)),
               ("jam", PETROL_BACK + 90, G, (30, 80)),
               ("farm", 6700, S, (30, 80)), ("hill", 8300, S, (30, 80))]

SPAWNS = {"start": (940, S), "station": (SHOP_DOOR - 40, S), "fields": (PETROL_BACK + 40, G),
          "bypass": (BANK_W + BANK_DOOR + 30, S), "bridge": (BRIDGE + 112, S), "farm": (6700, S),
          "hill": (8300, S), "top": (8900, S)}

CAMERAS = [("CameraStreet", S, -204, 9280), ("CameraGardens", G, -224, 2304),
           ("CameraFields", G, FIELDS[0] - 24, FIELDS[1] + 40), ("CameraFarmFields", G, FARM_FIELDS[0] - 24,
                                                                  FARM_FIELDS[1] + 40)]

# ---------------------------------------------------------------- distance
# Every lane gets these (y from the lane's floor). The camera's centre runs
# from 116 to 8960 on the street.
FAR_Y = -232
NIGHT_BACK, DAWN_BACK = (0.02, 0.024, 0.035), (0.14, 0.15, 0.18)


def _sky(phase, back):
    return [
        {"name": "Back" + phase.capitalize(), "phase": phase, "z": -12, "repeat": 640,
         "items": [("rect", back, 0, -900, 640, 1020)]},
        {"name": "Sky" + phase.capitalize(), "phase": phase, "z": -11, "repeat": 640,
         "items": [("sprite", "country/sky_" + phase, 0, FAR_Y - 160), ("sprite", "country/sky_" + phase, 320, FAR_Y - 160)]},
        {"name": "Far" + phase.capitalize(), "phase": phase, "z": -10, "repeat": 640, "x": (-100000, 8360), "fade": 320,
         "items": [("sprite", "country/far_" + phase, 0, FAR_Y)]},
    ]


BACKDROP = _sky("dawn", DAWN_BACK) + _sky("night", NIGHT_BACK) + [
    # The moon, fixed in the sky (scroll 0: it doesn't move as you walk).
    {"name": "Moon", "phase": "night", "z": -11, "scroll": 0.0, "items": [("sprite", "country/moon", 120, -262)]},
    # The town's roofs, until you're out of it: in front of the far hills, the
    # foot behind the roofs and the field.
    {"name": "Skyline", "z": -10, "repeat": 640, "x": (-100000, 2200), "fade": 320,
     "items": [("sprite", "street/skyline", 0, FAR_Y)]},
    # The line's camp miles off over a ridge, seen from the bypass (night).
    {"name": "Camp", "phase": "night", "z": -10, "scroll": 0.12, "x": (3200, 5800), "fade": 500,
     "items": [("sprite", "country/far_camp", 0.12 * (4300 - 320) + 320 - 160, FAR_Y - 4)]},
    # From the hill: the valley with the camp in it (night: it's lit).
    {"name": "Valley", "phase": "night", "z": -9, "scroll": 0.0, "x": (8800, 100000), "fade": 360,
     "items": [("sprite", "country/valley", 0, -262)]},
]

# The dark strip sliding past in front: (name, floor, [(strip, from camera x,
# posts)], last camera x).
FOREGROUND = [
    ("ForegroundStreet", S, [("fg/street_strip", 116, [("fg/lamppost", 380), ("fg/pole", 860)]),
                             ("fg/country_strip", 2240, []),
                             ("fg/hedge_strip", 5900, []),
                             ("fg/country_strip", 6860, [])], 8960),
    ("ForegroundBack", G, [("fg/garden_strip", 96, [("fg/pole", 640)]),
                           ("fg/hedge_strip", 2400, [])], 7720),
]
